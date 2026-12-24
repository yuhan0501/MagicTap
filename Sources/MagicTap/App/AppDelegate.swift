import ApplicationServices
import Cocoa
import MagicTapCore
import SwiftUI

final class ClosableWindow: NSWindow {
    override func cancelOperation(_ sender: Any?) {
        close()
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.modifierFlags.contains(.command), event.charactersIgnoringModifiers == "w" {
            close()
            return true
        }
        return super.performKeyEquivalent(with: event)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let appState = AppState()
    private let dragOverlay = DragCursorOverlay()
    private let updateChecker = UpdateChecker()
    private var controller: MultitouchController!
    private var statusItem: NSStatusItem!
    private let menu = NSMenu()
    private var dashboardWindow: ClosableWindow?
    private var aboutWindow: ClosableWindow?
    private var permissionWindow: ClosableWindow?
    private let permissionModel = MacOSPermissionModel.current

    private var miHeader: NSMenuItem!
    private var miAccess: NSMenuItem!
    private var miEnabled: NSMenuItem!
    private var miLogin: NSMenuItem!
    private var isMenuOpen = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        controller = MultitouchController(initialProfile: appState.profile, enabled: appState.enabled)
        appState.controller = controller
        appState.onStatusChange = { [weak self] in
            self?.syncDragOverlay()
            self?.updateStatusIconOnly()
        }

        controller.onLiveTouches = { [weak self] touches in
            self?.appState.liveTouches = touches
        }
        controller.onEvents = { [weak self] events in
            self?.appState.ingestEvents(events)
        }
        controller.onDraggingChanged = { [weak self] dragging, locked in
            DispatchQueue.main.async {
                guard let self else { return }
                self.appState.isDragging = dragging
                self.appState.isDragLocked = locked
                self.syncDragOverlay()
                self.updateStatusIconOnly()
            }
        }
        controller.onDeviceStatusChanged = { [weak self] count in
            DispatchQueue.main.async {
                self?.appState.connectedMice = count
                self?.appState.isTrusted = AXIsProcessTrusted()
                self?.updateStatusIconOnly()
            }
        }

        buildStatusBarMenu()
        controller.start()
        appState.connectedMice = controller.externalMouseCount()
        updateStatusIconOnly()
        rebuildMenuItems()

        // Open dashboard when a second launch forwards a reopen signal.
        DistributedNotificationCenter.default().addObserver(
            forName: MagicTapEntry.reopenNotificationName,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.openDashboard()
            }
        }

        NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.syncTrustState()
            }
        }

        if UserDefaults.standard.bool(forKey: "showDashboard") {
            openDashboard()
        }

        if !AXIsProcessTrusted() {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
                guard let self, !AXIsProcessTrusted() else { return }
                self.promptAccessibility()
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        dragOverlay.hide()
        controller.stop()
    }

    private func syncDragOverlay() {
        if appState.isDragging && appState.showDragCursorIndicator {
            dragOverlay.show(locked: appState.isDragLocked)
        } else {
            dragOverlay.hide()
        }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        guard menu === self.menu, !isMenuOpen else { return }
        appState.isTrusted = AXIsProcessTrusted()
        updateStatusIconOnly()
        rebuildMenuItems()
    }

    func menuWillOpen(_ menu: NSMenu) {
        if menu === self.menu {
            isMenuOpen = true
        }
    }

    func menuDidClose(_ menu: NSMenu) {
        if menu === self.menu {
            isMenuOpen = false
            updateStatusIconOnly()
        }
    }

    private func buildStatusBarMenu() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        menu.delegate = self

        miHeader = menu.addItem(withTitle: "MagicTap", action: nil, keyEquivalent: "")
        miHeader.isEnabled = false

        miAccess = menu.addItem(withTitle: permissionModel.localizedMenuGrantTitle, action: #selector(promptAccessibility), keyEquivalent: "")
        miEnabled = menu.addItem(withTitle: L("menu.enabled.on", "Tap to Click: On"), action: #selector(toggleEnabled), keyEquivalent: "")
        menu.addItem(.separator())

        menu.addItem(withTitle: L("menu.dashboard", "Open Dashboard…"), action: #selector(openDashboard), keyEquivalent: ",")
        menu.addItem(.separator())

        miLogin = menu.addItem(withTitle: L("menu.login", "Launch at Login"), action: #selector(toggleLogin), keyEquivalent: "")
        menu.addItem(.separator())

        menu.addItem(withTitle: L("menu.checkUpdates", "Check for Updates…"), action: #selector(checkForUpdates), keyEquivalent: "")
        menu.addItem(withTitle: L("menu.about", "About MagicTap"), action: #selector(openAbout), keyEquivalent: "")
        menu.addItem(withTitle: L("menu.quit", "Quit MagicTap"), action: #selector(quitApp), keyEquivalent: "q")

        for item in menu.items where item.action != nil {
            item.target = self
        }
        statusItem.menu = menu
    }

    private func updateStatusIconOnly() {
        let trusted = appState.isTrusted
        let enabled = appState.enabled
        let dragging = appState.isDragging

        let iconState: StatusBarIconState
        if !trusted {
            iconState = .needsPermission
        } else if dragging {
            iconState = .dragging(locked: appState.isDragLocked)
        } else if !enabled {
            iconState = .disabled
        } else if appState.connectedMice > 0 {
            iconState = .active
        } else {
            iconState = .disconnected
        }

        statusItem.button?.image = StatusBarIcon.image(for: iconState)
        statusItem.button?.imageScaling = .scaleNone
        statusItem.button?.appearsDisabled = trusted && !enabled
        statusItem.button?.toolTip = trusted
            ? (enabled ? L("tooltip.on", "MagicTap: on") : L("tooltip.off", "MagicTap: off"))
            : permissionModel.localizedTooltipNeedsPermission
    }

    private func rebuildMenuItems() {
        guard !isMenuOpen else { return }
        let trusted = appState.isTrusted
        let enabled = appState.enabled
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
        let devs = appState.connectedMice
        let statusText: String
        if devs == 0 {
            statusText = L("header.none", "no Magic Mouse found")
        } else if devs == 1 {
            statusText = L("header.one", "Magic Mouse connected")
        } else {
            statusText = String(format: L("header.many", "%d devices connected"), devs)
        }
        miHeader.title = "MagicTap \(version) · \(statusText)"

        miAccess.isHidden = trusted
        miAccess.title = permissionModel.localizedMenuGrantTitle
        miEnabled.state = enabled ? .on : .off
        miEnabled.title = enabled ? L("menu.enabled.on", "Tap to Click: On") : L("menu.enabled.off", "Tap to Click: Off")
        miLogin.state = appState.launchAtLoginEnabled ? .on : .off
    }

    @objc private func toggleEnabled() {
        appState.toggleEnabled()
    }

    @objc private func toggleLogin() {
        appState.toggleLaunchAtLogin()
    }

    private func syncTrustState() {
        let trusted = AXIsProcessTrusted()
        if trusted {
            _ = controller.interceptor.ensureInstalled()
        }
        if trusted != appState.isTrusted {
            appState.refreshTrustAndLogin()
        }
        updateStatusIconOnly()
        rebuildMenuItems()
    }

    @objc private func promptAccessibility() {
        NSApp.activate(ignoringOtherApps: true)
        if let existing = permissionWindow {
            existing.makeKeyAndOrderFront(nil)
            return
        }

        let guideView = PermissionGuideView(
            state: appState,
            onOpenSettings: { [weak self] in
                self?.requestTrustAndOpenSettings()
            },
            onResetPermission: { [weak self] in
                self?.resetAccessibilityPermission()
            },
            onTrustConfirmed: { [weak self] in
                self?.syncTrustState()
            },
            onClose: { [weak self] in
                self?.permissionWindow?.close()
            }
        )

        let host = NSHostingController(rootView: guideView)
        let height: CGFloat = permissionModel.showsProtectionOverrideChecklist ? 600 : 520
        let win = ClosableWindow(
            contentRect: NSRect(x: 0, y: 0, width: 540, height: height),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        win.title = "MagicTap"
        win.contentViewController = host
        win.isReleasedWhenClosed = false
        win.center()

        NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification,
            object: win,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.permissionWindow = nil
            }
        }

        permissionWindow = win
        win.makeKeyAndOrderFront(nil)
    }

    private func requestTrustAndOpenSettings() {
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(opts)
        openPermissionSettingsPane()
    }

    private func openPermissionSettingsPane() {
        for candidate in permissionModel.systemSettingsURLCandidates {
            if let url = URL(string: candidate), NSWorkspace.shared.open(url) {
                return
            }
        }
    }

    private func resetAccessibilityPermission() {
        if let bid = Bundle.main.bundleIdentifier {
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
            task.arguments = ["reset", "Accessibility", bid]
            try? task.run()
            task.waitUntilExit()
        }
        requestTrustAndOpenSettings()
    }

    @objc func openDashboard() {
        NSApp.activate(ignoringOtherApps: true)
        if let existing = dashboardWindow {
            existing.makeKeyAndOrderFront(nil)
            return
        }

        let host = NSHostingController(rootView: DashboardView(state: appState, onOpenPermissionGuide: { [weak self] in
            self?.promptAccessibility()
        }))
        let win = ClosableWindow(
            contentRect: NSRect(x: 0, y: 0, width: 940, height: 640),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        win.title = "MagicTap"
        win.minSize = NSSize(width: 820, height: 560)
        win.contentViewController = host
        win.isReleasedWhenClosed = false
        win.center()

        NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification,
            object: win,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.appState.cancelCalibration()
                self?.controller.setDashboardVisible(false)
                self?.dashboardWindow = nil
            }
        }

        dashboardWindow = win
        controller.setDashboardVisible(true)
        win.makeKeyAndOrderFront(nil)
    }

    @objc private func checkForUpdates() {
        updateChecker.checkForUpdates()
    }

    @objc private func openAbout() {
        NSApp.activate(ignoringOtherApps: true)
        if let existing = aboutWindow {
            existing.makeKeyAndOrderFront(nil)
            return
        }

        let host = NSHostingController(rootView: AboutView(onCheckForUpdates: { [weak self] in
            self?.checkForUpdates()
        }))
        let win = ClosableWindow(
            contentRect: NSRect(x: 0, y: 0, width: 460, height: 440),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        win.titlebarAppearsTransparent = true
        win.titleVisibility = .hidden
        win.isMovableByWindowBackground = true
        win.contentViewController = host
        win.isReleasedWhenClosed = false
        win.center()

        NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification,
            object: win,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.aboutWindow = nil
            }
        }

        aboutWindow = win
        win.makeKeyAndOrderFront(nil)
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }
}
