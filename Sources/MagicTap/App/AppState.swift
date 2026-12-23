import Cocoa
import Combine
import MagicTapCore
import ServiceManagement

enum DashboardTab: String, CaseIterable, Identifiable {
    case surface
    case rules
    case analytics
    case calibration

    var id: String { rawValue }

    var title: String {
        switch self {
        case .surface: return L("tab.surface", "Surface & Heatmap")
        case .rules: return L("tab.rules", "Gesture Rules")
        case .analytics: return L("tab.analytics", "Analytics & Charts")
        case .calibration: return L("tab.calibration", "Calibration Wizard")
        }
    }

    var symbol: String {
        switch self {
        case .surface: return "hand.tap"
        case .rules: return "slider.horizontal.3"
        case .analytics: return "chart.bar.xaxis"
        case .calibration: return "scope"
        }
    }
}

func L(_ key: String, _ fallback: String) -> String {
    NSLocalizedString(key, tableName: nil, bundle: .main, value: fallback, comment: "")
}

@MainActor
final class AppState: ObservableObject {
    @Published var profile: TapProfile
    @Published var enabled: Bool
    @Published var showDragCursorIndicator: Bool
    @Published var isDragging: Bool = false
    @Published var isDragLocked: Bool = false
    @Published var isTrusted: Bool = AXIsProcessTrusted()
    @Published var connectedMice: Int = 0

    @Published var selectedTab: DashboardTab = .surface
    @Published var showHeatmap: Bool = true

    // Live telemetry
    @Published var liveTouches: [LiveTouchSnapshot] = []
    @Published var recentEvents: [TouchEventRecord] = []
    @Published var heatmapSamples: [HeatmapSample] = []
    @Published var totalAccepted: Int = 0
    @Published var totalRejected: Int = 0
    @Published var categoryCounts: [String: Int] = [:]
    @Published var categoryAcceptedFlags: [String: Bool] = [:]

    // Guided calibration wizard state
    @Published var calibrationRunning: Bool = false
    @Published var calibrationStage: CalibrationStage = .leftTaps
    @Published var calibrationCount: Int = 0
    @Published var calibrationRecommendation: CalibrationRecommendation?

    private let store: ProfileStore
    private let calibrator = GuidedCalibrator()
    weak var controller: MultitouchController?
    var onStatusChange: (() -> Void)?

    init(store: ProfileStore = ProfileStore()) {
        self.store = store
        let cfg = store.load()
        self.profile = cfg.profile
        self.enabled = cfg.enabled
        self.showDragCursorIndicator = cfg.showDragCursorIndicator
    }

    private func commitProfile(_ updated: TapProfile) {
        profile = updated
        controller?.updateProfile(updated)
        persist()
    }

    var rejectionStats: [RejectionStat] {
        categoryCounts
            .map { key, count in
                RejectionStat(reason: key, count: count, isAccepted: categoryAcceptedFlags[key] ?? false)
            }
            .sorted { $0.count > $1.count }
    }

    var blockRatePercent: Int {
        let total = totalAccepted + totalRejected
        guard total > 0 else { return 0 }
        return Int((Double(totalRejected) / Double(total) * 100.0).rounded())
    }

    func toggleEnabled() {
        enabled.toggle()
        controller?.updateEnabled(enabled)
        persist()
        onStatusChange?()
    }

    func toggleDragCursorIndicator(_ value: Bool) {
        showDragCursorIndicator = value
        persist()
        onStatusChange?()
    }

    func updateZones(_ mutate: (inout ZoneGeometry) -> Void) {
        var copy = profile
        mutate(&copy.zones)
        commitProfile(copy)
    }

    func updateRejection(_ mutate: (inout RejectionConfig) -> Void) {
        var copy = profile
        mutate(&copy.rejection)
        commitProfile(copy)
    }

    func setBinding(_ action: GestureAction, for trigger: GestureTrigger) {
        var copy = profile
        copy.bindings[trigger] = action
        commitProfile(copy)
    }

    func resetDefaultGeometry() {
        var copy = profile
        copy.zones = .default
        copy.rejection = .default
        commitProfile(copy)
    }

    func resetDefaultBindings() {
        var copy = profile
        copy.bindings = TapProfile.defaultBindings
        commitProfile(copy)
    }

    func ingestEvents(_ events: [TouchEventRecord]) {
        for ev in events {
            recentEvents.insert(ev, at: 0)
            if recentEvents.count > 200 {
                recentEvents.removeLast(recentEvents.count - 200)
            }

            let accepted = ev.kind.isAccepted
            if accepted {
                totalAccepted += 1
            } else {
                totalRejected += 1
            }

            let key = ev.kind.categoryKey
            categoryCounts[key, default: 0] += 1
            categoryAcceptedFlags[key] = accepted

            heatmapSamples.append(HeatmapSample(x: ev.x, y: ev.y, accepted: accepted))
            if heatmapSamples.count > 600 {
                heatmapSamples.removeFirst(heatmapSamples.count - 600)
            }

            if calibrationRunning {
                calibrator.ingest(ev)
                calibrationStage = calibrator.stage
                calibrationCount = calibrator.currentCount
                calibrationRecommendation = calibrator.recommendation
                if calibrator.stage == .summary {
                    calibrationRunning = false
                    controller?.setCalibrationMuted(false)
                }
            }
        }
    }

    func clearHeatmap() {
        heatmapSamples.removeAll()
    }

    func resetAnalytics() {
        recentEvents.removeAll()
        heatmapSamples.removeAll()
        totalAccepted = 0
        totalRejected = 0
        categoryCounts.removeAll()
        categoryAcceptedFlags.removeAll()
    }

    func startCalibration() {
        calibrator.reset()
        calibrationStage = .leftTaps
        calibrationCount = 0
        calibrationRecommendation = nil
        calibrationRunning = true
        controller?.setCalibrationMuted(true)
    }

    func cancelCalibration() {
        calibrationRunning = false
        calibrator.reset()
        calibrationStage = .leftTaps
        calibrationCount = 0
        calibrationRecommendation = nil
        controller?.setCalibrationMuted(false)
    }

    func applyCalibrationRecommendation() {
        guard let rec = calibrationRecommendation else { return }
        var copy = profile
        copy.zones.minY = rec.minY
        copy.zones.splitX = rec.splitX
        copy.zones.seamWidth = rec.seamWidth
        copy.rejection.maxTouchSize = rec.maxTouchSize
        copy.rejection.maxMajorAxis = rec.maxMajorAxis
        commitProfile(copy)
        cancelCalibration()
    }

    func refreshTrustAndLogin() {
        isTrusted = AXIsProcessTrusted()
        onStatusChange?()
    }

    var launchAtLoginEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    func toggleLaunchAtLogin() {
        do {
            if launchAtLoginEnabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            AppLog.write("login item error: \(error.localizedDescription)")
        }
        onStatusChange?()
    }

    private func persist() {
        store.save(StoredConfig(
            profile: profile,
            enabled: enabled,
            showDragCursorIndicator: showDragCursorIndicator
        ))
    }
}
