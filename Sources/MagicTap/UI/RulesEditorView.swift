import Cocoa
import MagicTapCore
import SwiftUI

struct RulesEditorView: View {
    @ObservedObject var state: AppState
    @State private var showNewProfileSheet = false
    @State private var newProfileName = ""
    @State private var renameText = ""
    @State private var showRenameSheet = false
    @State private var customBundleID = ""
    @State private var capturingTrigger: GestureTrigger?
    @State private var keyMonitor: Any?

    var body: some View {
        VStack(spacing: 0) {
            // Profile toolbar
            HStack(spacing: 8) {
                Text(L("rules.profile", "Profile:"))
                    .font(.system(size: 12, weight: .medium))
                Picker("", selection: Binding(
                    get: { state.selectedProfileID },
                    set: { state.selectProfile($0) }
                )) {
                    ForEach(state.profiles) { p in
                        Text(p.isBuiltIn ? "\(p.name) ★" : p.name).tag(p.id)
                    }
                }
                .labelsHidden()
                .frame(maxWidth: 220)

                Button(L("rules.new", "New")) {
                    newProfileName = ""
                    showNewProfileSheet = true
                }
                Button(L("rules.dup", "Duplicate")) {
                    state.duplicateActiveProfile()
                }
                if !state.activeProfile.isBuiltIn {
                    Button(L("rules.rename", "Rename")) {
                        renameText = state.activeProfile.name
                        showRenameSheet = true
                    }
                    Button(L("rules.delete", "Delete")) {
                        state.deleteActiveProfile()
                    }
                }

                Spacer()

                Button(L("rules.import", "Import…")) { state.importProfile() }
                Button(L("rules.export", "Export…")) { state.exportActiveProfile() }
            }
            .padding(16)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Gesture -> Action table
                    VStack(alignment: .leading, spacing: 10) {
                        Text(L("rules.bindings", "Gesture → Action Bindings"))
                            .font(.system(size: 14, weight: .semibold))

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
                                        get: { state.activeProfile.action(for: trigger) == .dragHold ? 1 : 0 },
                                        set: { state.setBinding($0 == 1 ? .dragHold : .none, for: trigger) }
                                    )) {
                                        Text(L("action.none", "Disabled")).tag(0)
                                        Text(L("action.drag", "Drag Hold")).tag(1)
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

                    Divider()

                    // Per-App auto-switching
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text(L("rules.apps", "Automatic App Switching"))
                                .font(.system(size: 14, weight: .semibold))
                            Spacer()
                            Toggle(L("rules.autoswitch", "Auto-Switch by Frontmost App"), isOn: Binding(
                                get: { state.autoSwitchByApp },
                                set: { state.toggleAutoSwitch($0) }
                            ))
                            .controlSize(.small)
                        }

                        Text(L("rules.apps.hint", "Bind Bundle IDs to automatically activate this profile when switching apps."))
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)

                        if !state.activeProfile.appBundleIDs.isEmpty {
                            VStack(spacing: 6) {
                                ForEach(state.activeProfile.appBundleIDs, id: \.self) { bid in
                                    HStack {
                                        Image(systemName: "app.dashed").foregroundColor(.accentColor)
                                        Text(bid).font(.system(size: 12, design: .monospaced))
                                        Spacer()
                                        Button {
                                            state.removeAppBinding(bundleID: bid)
                                        } label: {
                                            Image(systemName: "minus.circle.fill").foregroundColor(.red.opacity(0.8))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(RoundedRectangle(cornerRadius: 6).fill(Color(nsColor: .controlBackgroundColor)))
                                }
                            }
                        }

                        HStack(spacing: 8) {
                            TextField(L("rules.bundlePlaceholder", "e.g. com.apple.Safari"), text: $customBundleID)
                                .textFieldStyle(.roundedBorder)
                                .frame(maxWidth: 260)
                            Button(L("rules.add", "Add")) {
                                state.addAppBinding(bundleID: customBundleID)
                                customBundleID = ""
                            }

                            Menu(L("rules.pickRunning", "Pick Running App…")) {
                                ForEach(runningApps(), id: \.bundleID) { app in
                                    Button("\(app.name) (\(app.bundleID))") {
                                        state.addAppBinding(bundleID: app.bundleID)
                                    }
                                }
                            }
                            .frame(maxWidth: 180)
                        }
                    }
                }
                .padding(18)
            }
        }
        .onDisappear { stopKeyCapture() }
        .sheet(isPresented: $showNewProfileSheet) {
            nameSheet(title: L("rules.newTitle", "New Profile"), text: $newProfileName) {
                let name = newProfileName.trimmingCharacters(in: .whitespacesAndNewlines)
                if !name.isEmpty { state.createProfile(name: name) }
                showNewProfileSheet = false
            } onCancel: { showNewProfileSheet = false }
        }
        .sheet(isPresented: $showRenameSheet) {
            nameSheet(title: L("rules.renameTitle", "Rename Profile"), text: $renameText) {
                state.renameActiveProfile(renameText)
                showRenameSheet = false
            } onCancel: { showRenameSheet = false }
        }
    }

    private func actionPicker(for trigger: GestureTrigger) -> some View {
        let current = state.activeProfile.action(for: trigger)
        return HStack(spacing: 8) {
            Menu(actionLabel(current)) {
                Button(L("action.none", "Disabled")) { state.setBinding(.none, for: trigger) }
                Button(L("action.left", "Left Click")) { state.setBinding(.leftClick, for: trigger) }
                Button(L("action.right", "Right Click")) { state.setBinding(.rightClick, for: trigger) }
                Button(L("action.middle", "Middle Click")) { state.setBinding(.middleClick, for: trigger) }
                Button(L("action.double", "Double Click")) { state.setBinding(.doubleClick, for: trigger) }
                Button(L("action.dragToggle", "Toggle Drag (Lock)")) { state.setBinding(.dragToggle, for: trigger) }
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

    private func nameSheet(title: String, text: Binding<String>, onSave: @escaping () -> Void, onCancel: @escaping () -> Void) -> some View {
        VStack(spacing: 14) {
            Text(title).font(.headline)
            TextField(L("rules.namePlaceholder", "Profile name"), text: text)
                .textFieldStyle(.roundedBorder)
                .frame(width: 240)
            HStack {
                Button(L("common.cancel", "Cancel"), action: onCancel)
                Button(L("common.save", "Save"), action: onSave)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(22)
    }

    private func runningApps() -> [(name: String, bundleID: String)] {
        NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap { app in
                guard let bid = app.bundleIdentifier, let name = app.localizedName else { return nil }
                return (name, bid)
            }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private func triggerTitle(_ trigger: GestureTrigger) -> String {
        switch trigger {
        case .leftTap: return L("trigger.left", "Left Zone Tap")
        case .rightTap: return L("trigger.right", "Right Zone Tap")
        case .middleTap: return L("trigger.middle", "Middle Zone Tap")
        case .leftTapHoldDrag: return L("trigger.drag", "Left Double-Tap & Hold")
        case .twoFingerTap: return L("trigger.two", "Two-Finger Tap")
        case .threeFingerTap: return L("trigger.three", "Three-Finger Tap")
        }
    }

    private func triggerSubtitle(_ trigger: GestureTrigger) -> String {
        switch trigger {
        case .leftTap: return L("trigger.left.sub", "0 ms latency on lift")
        case .rightTap: return L("trigger.right.sub", "Right side of split line")
        case .middleTap: return L("trigger.middle.sub", "Requires Middle Zone enabled")
        case .leftTapHoldDrag: return L("trigger.drag.sub", "Move ≥4 px after 2nd touch to drag")
        case .twoFingerTap: return L("trigger.two.sub", "Both fingers land within 80 ms")
        case .threeFingerTap: return L("trigger.three.sub", "Three fingers land within 80 ms")
        }
    }

    private func actionLabel(_ action: GestureAction) -> String {
        switch action {
        case .none: return L("action.none", "Disabled")
        case .leftClick: return L("action.left", "Left Click")
        case .rightClick: return L("action.right", "Right Click")
        case .middleClick: return L("action.middle", "Middle Click")
        case .doubleClick: return L("action.double", "Double Click")
        case .dragHold: return L("action.drag", "Drag Hold")
        case .dragToggle: return L("action.dragToggle", "Toggle Drag (Lock)")
        case .shortcut(let s): return s.display
        }
    }
}
