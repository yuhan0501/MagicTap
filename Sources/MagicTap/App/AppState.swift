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
        case .rules: return L("tab.rules", "Profiles & Rules")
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
    @Published var profiles: [TapProfile]
    @Published var selectedProfileID: UUID
    @Published var fallbackProfileID: UUID
    @Published var autoSwitchByApp: Bool
    @Published var enabled: Bool
    @Published var showDragCursorIndicator: Bool
    @Published var isDragging: Bool = false
    @Published var isDragLocked: Bool = false
    @Published var isTrusted: Bool = AXIsProcessTrusted()
    @Published var connectedMice: Int = 0
    @Published var autoSwitchedAppName: String?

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
        self.profiles = cfg.profiles
        self.selectedProfileID = cfg.profiles.contains(where: { $0.id == cfg.selectedProfileID })
            ? cfg.selectedProfileID : cfg.profiles[0].id
        self.fallbackProfileID = cfg.profiles.contains(where: { $0.id == cfg.fallbackProfileID })
            ? cfg.fallbackProfileID : cfg.profiles[0].id
        self.autoSwitchByApp = cfg.autoSwitchByApp
        self.enabled = cfg.enabled
        self.showDragCursorIndicator = cfg.showDragCursorIndicator
    }

    var activeProfile: TapProfile {
        get {
            profiles.first(where: { $0.id == selectedProfileID }) ?? profiles[0]
        }
        set {
            guard let idx = profiles.firstIndex(where: { $0.id == newValue.id }) else { return }
            profiles[idx] = newValue
            if newValue.id == selectedProfileID {
                controller?.updateProfile(newValue)
            }
            persist()
        }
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

    func selectProfile(_ id: UUID, isAutoSwitch: Bool = false, appName: String? = nil) {
        guard let target = profiles.first(where: { $0.id == id }) else { return }
        selectedProfileID = target.id
        if !isAutoSwitch {
            fallbackProfileID = target.id
            autoSwitchedAppName = nil
        } else {
            autoSwitchedAppName = appName
        }
        controller?.updateProfile(target)
        persist()
        onStatusChange?()
    }

    func handleFrontmostAppChange(bundleID: String?, appName: String?) {
        guard autoSwitchByApp else { return }
        if let bid = bundleID,
           let matched = profiles.first(where: { $0.appBundleIDs.contains(bid) }) {
            if selectedProfileID != matched.id || autoSwitchedAppName != appName {
                selectProfile(matched.id, isAutoSwitch: true, appName: appName)
            }
        } else if autoSwitchedAppName != nil {
            selectProfile(fallbackProfileID, isAutoSwitch: false, appName: nil)
        }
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

    func toggleAutoSwitch(_ value: Bool) {
        autoSwitchByApp = value
        if !value {
            autoSwitchedAppName = nil
        }
        persist()
        onStatusChange?()
    }

    func updateActiveZones(_ mutate: (inout ZoneGeometry) -> Void) {
        var copy = activeProfile
        mutate(&copy.zones)
        activeProfile = copy
    }

    func updateActiveRejection(_ mutate: (inout RejectionConfig) -> Void) {
        var copy = activeProfile
        mutate(&copy.rejection)
        activeProfile = copy
    }

    func setBinding(_ action: GestureAction, for trigger: GestureTrigger) {
        var copy = activeProfile
        copy.bindings[trigger] = action
        activeProfile = copy
    }

    func resetActiveProfileToDefaultGeometry() {
        var copy = activeProfile
        copy.zones = .default
        copy.rejection = .default
        activeProfile = copy
    }

    func createProfile(name: String) {
        let newProfile = TapProfile(name: name, isBuiltIn: false)
        profiles.append(newProfile)
        selectProfile(newProfile.id)
    }

    func duplicateActiveProfile() {
        var dup = activeProfile
        dup.id = UUID()
        dup.isBuiltIn = false
        dup.name = "\(activeProfile.name) Copy"
        profiles.append(dup)
        selectProfile(dup.id)
    }

    func renameActiveProfile(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var copy = activeProfile
        copy.name = trimmed
        activeProfile = copy
        onStatusChange?()
    }

    func deleteActiveProfile() {
        guard profiles.count > 1, !activeProfile.isBuiltIn else { return }
        let removeID = selectedProfileID
        profiles.removeAll { $0.id == removeID }
        if fallbackProfileID == removeID {
            fallbackProfileID = profiles[0].id
        }
        selectProfile(profiles[0].id)
    }

    func addAppBinding(bundleID: String) {
        let trimmed = bundleID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !activeProfile.appBundleIDs.contains(trimmed) else { return }
        var copy = activeProfile
        copy.appBundleIDs.append(trimmed)
        activeProfile = copy
    }

    func removeAppBinding(bundleID: String) {
        var copy = activeProfile
        copy.appBundleIDs.removeAll { $0 == bundleID }
        activeProfile = copy
    }

    func exportActiveProfile() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        let safeName = activeProfile.name.replacingOccurrences(of: " ", with: "-")
        panel.nameFieldStringValue = "MagicTap-\(safeName).json"
        if panel.runModal() == .OK, let url = panel.url,
           let data = try? store.exportProfileData(activeProfile) {
            try? data.write(to: url, options: .atomic)
        }
    }

    func importProfile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url,
           let data = try? Data(contentsOf: url),
           let imported = try? store.importProfileData(data) {
            profiles.append(imported)
            selectProfile(imported.id)
        }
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
        var copy = activeProfile
        copy.zones.minY = rec.minY
        copy.zones.splitX = rec.splitX
        copy.zones.seamWidth = rec.seamWidth
        copy.rejection.maxTouchSize = rec.maxTouchSize
        copy.rejection.maxMajorAxis = rec.maxMajorAxis
        activeProfile = copy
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
            profiles: profiles,
            selectedProfileID: fallbackProfileID,
            fallbackProfileID: fallbackProfileID,
            autoSwitchByApp: autoSwitchByApp,
            enabled: enabled,
            showDragCursorIndicator: showDragCursorIndicator
        ))
    }
}
