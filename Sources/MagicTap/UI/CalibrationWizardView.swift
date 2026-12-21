import MagicTapCore
import SwiftUI

struct CalibrationWizardView: View {
    @ObservedObject var state: AppState

    var body: some View {
        VStack(spacing: 22) {
            Image(systemName: "scope")
                .font(.system(size: 40))
                .foregroundColor(.accentColor)

            Text(L("cal.wizard.title", "30-Second Guided Calibration"))
                .font(.system(size: 20, weight: .semibold))

            if !state.calibrationRunning && state.calibrationRecommendation == nil {
                Text(L("cal.wizard.intro", "MagicTap will mute clicks while measuring your natural Left taps, Right taps, and rear back-of-hand touches to compute optimal thresholds for your grip."))
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 460)

                Button(L("cal.wizard.start", "Start Calibration")) {
                    state.startCalibration()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            } else if state.calibrationRunning {
                stepIndicator

                Text(stageInstruction(state.calibrationStage))
                    .font(.system(size: 15, weight: .medium))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 460)

                let needed = max(1, state.calibrationStage.requiredSamples)
                ProgressView(value: Double(state.calibrationCount), total: Double(needed))
                    .frame(width: 300)

                Text("\(state.calibrationCount) / \(needed)")
                    .font(.system(size: 14, weight: .semibold, design: .monospaced))
                    .foregroundColor(.accentColor)

                Button(L("common.cancel", "Cancel")) {
                    state.cancelCalibration()
                }
            } else if let rec = state.calibrationRecommendation {
                Text(L("cal.wizard.done", "Calibration Complete — Review Recommendations"))
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.green)

                VStack(spacing: 8) {
                    diffRow(L("param.minY", "Rear Deadzone (minY)"),
                            before: String(format: "%.2f", state.activeProfile.zones.minY),
                            after: String(format: "%.2f", rec.minY))
                    diffRow(L("param.splitX", "Zone Split (splitX)"),
                            before: String(format: "%.2f", state.activeProfile.zones.splitX),
                            after: String(format: "%.2f", rec.splitX))
                    diffRow(L("param.seam", "Center Seam Width"),
                            before: String(format: "%.2f", state.activeProfile.zones.seamWidth),
                            after: String(format: "%.2f", rec.seamWidth))
                    diffRow(L("param.maxSize", "Max Contact Size"),
                            before: String(format: "%.2f", state.activeProfile.rejection.maxTouchSize),
                            after: String(format: "%.2f", rec.maxTouchSize))
                    diffRow(L("param.maxMajor", "Max Ellipse Major Axis"),
                            before: String(format: "%.1f mm", state.activeProfile.rejection.maxMajorAxis),
                            after: String(format: "%.1f mm", rec.maxMajorAxis))
                }
                .padding(16)
                .frame(width: 420)
                .background(RoundedRectangle(cornerRadius: 10).fill(Color(nsColor: .controlBackgroundColor)))

                HStack(spacing: 12) {
                    Button(L("cal.wizard.retry", "Retry")) {
                        state.startCalibration()
                    }
                    Button(L("cal.wizard.apply", "Apply to Current Profile")) {
                        state.applyCalibrationRecommendation()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var stepIndicator: some View {
        HStack(spacing: 12) {
            pill(L("cal.step1", "1. Left Taps"), active: state.calibrationStage == .leftTaps, done: state.calibrationStage.rawValue > 0)
            pill(L("cal.step2", "2. Right Taps"), active: state.calibrationStage == .rightTaps, done: state.calibrationStage.rawValue > 1)
            pill(L("cal.step3", "3. Palm Brushes"), active: state.calibrationStage == .palmBrushes, done: state.calibrationStage.rawValue > 2)
        }
    }

    private func pill(_ title: String, active: Bool, done: Bool) -> some View {
        HStack(spacing: 5) {
            Image(systemName: done ? "checkmark.circle.fill" : (active ? "record.circle" : "circle"))
                .foregroundColor(done ? .green : (active ? .accentColor : .secondary))
            Text(title)
                .font(.system(size: 11.5, weight: active ? .semibold : .regular))
                .foregroundColor(active ? .primary : .secondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Capsule().fill(active ? Color.accentColor.opacity(0.14) : Color(nsColor: .controlBackgroundColor)))
    }

    private func diffRow(_ label: String, before: String, after: String) -> some View {
        HStack {
            Text(label).font(.system(size: 12.5))
            Spacer()
            Text(before).font(.system(size: 12, design: .monospaced)).foregroundColor(.secondary)
            Image(systemName: "arrow.right").font(.system(size: 10)).foregroundColor(.secondary)
            Text(after).font(.system(size: 12, weight: .semibold, design: .monospaced)).foregroundColor(.accentColor)
        }
    }

    private func stageInstruction(_ stage: CalibrationStage) -> String {
        switch stage {
        case .leftTaps:
            return L("cal.inst.left", "Tap naturally in your preferred LEFT-click spot 5 times.")
        case .rightTaps:
            return L("cal.inst.right", "Now tap naturally in your preferred RIGHT-click spot 5 times.")
        case .palmBrushes:
            return L("cal.inst.palm", "Brush or rest the back of your hand / palm on the rear panel 4 times.")
        case .summary:
            return ""
        }
    }
}
