import Cocoa
import MagicTapCore
import SwiftUI

struct RulesEditorView: View {
    @ObservedObject var state: AppState
    @State private var capturingTrigger: GestureTrigger?
    @State private var keyMonitor: Any?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(L("rules.bindings", "Gesture → Action Bindings"))
                        .font(.system(size: 16, weight: .semibold))
                    Spacer()
                    Button(L("rules.reset", "Reset Defaults")) {
                        state.resetDefaultBindings()
                    }
                    .controlSize(.small)
                }

                ForEach(GestureTrigger.allCases) { trigger in
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(triggerTitle(trigger))
                                .font(.system(size: 13, weight: .medium))
                            Text(triggerSubtitle(trigger))
                                .font(.system(size: 10.5))
                                .foregroundColor(.secondary)
                        }
                        .frame(width: 220, alignment: .leading)

                        Spacer()

                        if trigger == .leftTapHoldDrag {
                            Picker("", selection: Binding(
                                get: { state.profile.action(for: trigger) == .dragHold ? 1 : 0 },
                                set: { state.setBinding($0 == 1 ? .dragHold : .none, for: trigger) }
                            )) {
                                Text(L("action.none", "Disabled")).tag(0)
                                Text(L("action.drag", "Drag Hold")).tag(1)
                            }
                            .labelsHidden()
                            .frame(width: 180)
                        } else if trigger == .twoFingerPinch {
                            Picker("", selection: Binding(
                                get: { state.profile.action(for: trigger) == .pinchZoom ? 1 : 0 },
                                set: { state.setBinding($0 == 1 ? .pinchZoom : .none, for: trigger) }
                            )) {
                                Text(L("action.none", "Disabled")).tag(0)
                                Text(L("action.pinchZoom", "Pinch to Zoom")).tag(1)
                            }
                            .labelsHidden()
                            .frame(width: 180)
                        } else {
                            actionPicker(for: trigger)
                        }
                    }
                    .padding(.vertical, 6)
                    .padding(.horizontal, 12)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color(nsColor: .controlBackgroundColor)))
                }
            }
            .padding(18)
        }
        .onDisappear { stopKeyCapture() }
    }

    private func actionPicker(for trigger: GestureTrigger) -> some View {
        let current = state.profile.action(for: trigger)
        return HStack(spacing: 8) {
            Menu(actionLabel(current)) {
                Button(L("action.none", "Disabled")) { state.setBinding(.none, for: trigger) }
                Button(L("action.left", "Left Click")) { state.setBinding(.leftClick, for: trigger) }
                Button(L("action.right", "Right Click")) { state.setBinding(.rightClick, for: trigger) }
                Button(L("action.middle", "Middle Click")) { state.setBinding(.middleClick, for: trigger) }
                Button(L("action.double", "Double Click")) { state.setBinding(.doubleClick, for: trigger) }
                Button(L("action.dragToggle", "Toggle Drag (Lock)")) { state.setBinding(.dragToggle, for: trigger) }
                if trigger == .twoFingerTap {
                    Button(L("action.dragHoldTwoFinger", "Hold to Drag (Release to Drop)")) {
                        state.setBinding(.dragHold, for: trigger)
                    }
                }
                Divider()
                Menu(L("action.shortcuts", "Shortcuts")) {
                    ForEach(ShortcutBinding.presets, id: \.self) { preset in
                        Button(preset.display) {
                            state.setBinding(.shortcut(preset), for: trigger)
                        }
                    }
                }
            }
            .frame(width: 140)

            Button(capturingTrigger == trigger ? L("rules.pressKey", "Press keys…") : L("rules.record", "Record")) {
                if capturingTrigger == trigger {
                    stopKeyCapture()
                } else {
                    startKeyCapture(for: trigger)
                }
            }
            .controlSize(.small)
        }
    }

    private func startKeyCapture(for trigger: GestureTrigger) {
        stopKeyCapture()
        capturingTrigger = trigger
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.keyCode == 53 { // Esc cancels
                stopKeyCapture()
                return nil
            }
            var mods: UInt64 = 0
            var display = ""
            if event.modifierFlags.contains(.control) { mods |= ShortcutBinding.flagControl; display += "⌃" }
            if event.modifierFlags.contains(.option) { mods |= ShortcutBinding.flagOption; display += "⌥" }
            if event.modifierFlags.contains(.shift) { mods |= ShortcutBinding.flagShift; display += "⇧" }
            if event.modifierFlags.contains(.command) { mods |= ShortcutBinding.flagCommand; display += "⌘" }
            let key = event.charactersIgnoringModifiers?.uppercased() ?? "K\(event.keyCode)"
            display += key
            let binding = ShortcutBinding(keyCode: event.keyCode, modifiers: mods, display: display)
            state.setBinding(.shortcut(binding), for: trigger)
            stopKeyCapture()
            return nil
        }
    }

    private func stopKeyCapture() {
        if let mon = keyMonitor {
            NSEvent.removeMonitor(mon)
            keyMonitor = nil
        }
        capturingTrigger = nil
    }

    private func triggerTitle(_ trigger: GestureTrigger) -> String {
        switch trigger {
        case .leftTap: return L("trigger.left", "Left Zone Tap")
        case .rightTap: return L("trigger.right", "Right Zone Tap")
        case .middleTap: return L("trigger.middle", "Middle Zone Tap")
        case .leftTapHoldDrag: return L("trigger.drag", "Left Double-Tap & Hold")
        case .twoFingerTap: return L("trigger.two", "Two-Finger Gesture")
        case .threeFingerTap: return L("trigger.three", "Three-Finger Tap")
        case .twoFingerPinch: return L("trigger.pinch", "Two-Finger Pinch")
        }
    }

    private func triggerSubtitle(_ trigger: GestureTrigger) -> String {
        switch trigger {
        case .leftTap: return L("trigger.left.sub", "0 ms latency on lift")
        case .rightTap: return L("trigger.right.sub", "Right side of split line")
        case .middleTap: return L("trigger.middle.sub", "Requires Middle Zone enabled")
        case .leftTapHoldDrag: return L("trigger.drag.sub", "Move ≥4 px after 2nd touch to drag")
        case .twoFingerTap: return L("trigger.two.sub", "Tap to toggle, or hold & move (≤100 ms apart)")
        case .threeFingerTap: return L("trigger.three.sub", "Three fingers land within 80 ms")
        case .twoFingerPinch: return L("trigger.pinch.sub", "Spread or pinch two fingers to zoom smoothly")
        }
    }

    private func actionLabel(_ action: GestureAction) -> String {
        switch action {
        case .none: return L("action.none", "Disabled")
        case .leftClick: return L("action.left", "Left Click")
        case .rightClick: return L("action.right", "Right Click")
        case .middleClick: return L("action.middle", "Middle Click")
        case .doubleClick: return L("action.double", "Double Click")
        case .dragHold: return L("action.dragHoldTwoFinger", "Hold to Drag (Release to Drop)")
        case .dragToggle: return L("action.dragToggle", "Toggle Drag (Lock)")
        case .pinchZoom: return L("action.pinchZoom", "Pinch to Zoom")
        case .shortcut(let s): return s.display
        }
    }
}
