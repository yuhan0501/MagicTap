import ApplicationServices
import Combine
import MagicTapCore
import SwiftUI

struct PermissionGuideView: View {
    @ObservedObject var state: AppState
    let permissionModel: MacOSPermissionModel = .current
    var onOpenSettings: () -> Void
    var onResetPermission: () -> Void
    var onTrustConfirmed: () -> Void
    var onClose: () -> Void

    private let securityPolicyURL = URL(string: "https://github.com/yuhan0501/MagicTap/blob/main/SECURITY.md")!
    private let pollTimer = Timer.publish(every: 0.75, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.horizontal, 24)
                .padding(.top, 22)
                .padding(.bottom, 16)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    stepsCard
                    transparencyCard
                    if permissionModel.showsProtectionOverrideChecklist {
                        liveActivityTip
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
            }

            Divider()

            footer
                .padding(.horizontal, 24)
                .padding(.vertical, 14)
        }
        .frame(width: 540, height: permissionModel.showsProtectionOverrideChecklist ? 600 : 520)
        .background(Color(nsColor: .windowBackgroundColor))
        .onReceive(pollTimer) { _ in
            guard !state.isTrusted else { return }
            if AXIsProcessTrusted() {
                onTrustConfirmed()
            }
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 14) {
            ZStack(alignment: .bottomTrailing) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 52, height: 52)

                if state.isTrusted {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.green)
                        .background(Circle().fill(Color(nsColor: .windowBackgroundColor)))
                        .offset(x: 4, y: 4)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(state.isTrusted ? grantedTitle : pendingTitle)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.primary)

                Text(state.isTrusted ? grantedSubtitle : pendingSubtitle)
                    .font(.system(size: 12.5))
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
    }

    private var stepsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L("perm.steps.heading", "How to enable"))
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundColor(.primary)

            ForEach(Array(stepTexts.enumerated()), id: \.offset) { index, text in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(index + 1)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 20, height: 20)
                        .background(Circle().fill(state.isTrusted ? Color.green : Color.accentColor))
                        .padding(.top, 1)

                    Text(text)
                        .font(.system(size: 12.5))
                        .foregroundColor(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color(nsColor: .controlBackgroundColor))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color(nsColor: .separatorColor).opacity(0.6), lineWidth: 1)
        )
    }

    private var transparencyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "checkmark.shield.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.accentColor)
                    .padding(.top, 1)

                Text(transparencyTitle)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text(transparencyBody)
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 7) {
                transparencyPoint(
                    L("perm.trust.point1", "Reads capacitive touch frames from external Apple Magic Mouse devices only (MultitouchSupport).")
                )
                transparencyPoint(
                    L("perm.trust.point2", "Intercepts mouse movement, clicks, scroll, and gesture events only — never registers keyboard listeners.")
                )
                transparencyPoint(
                    L("perm.trust.point3", "Never accesses Photos, browser history, passwords, files, or screen contents. Open-source, zero telemetry, zero background network requests.")
                )
            }

            Button {
                NSWorkspace.shared.open(securityPolicyURL)
            } label: {
                HStack(spacing: 4) {
                    Text(L("perm.trust.link", "Read Security & Transparency Policy"))
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 10, weight: .semibold))
                }
                .font(.system(size: 12, weight: .medium))
            }
            .buttonStyle(.link)
            .padding(.top, 2)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.accentColor.opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.accentColor.opacity(0.22), lineWidth: 1)
        )
    }

    private func transparencyPoint(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 12))
                .foregroundColor(.green)
                .padding(.top, 2)

            Text(text)
                .font(.system(size: 12))
                .foregroundColor(.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var liveActivityTip: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "info.circle")
                .font(.system(size: 12.5))
                .foregroundColor(.secondary)
                .padding(.top, 1)

            Text(L("perm.liveActivity.tip", "Tip: While active, macOS 27.3+ shows a blue Live Activity badge in the menu bar for apps using this permission. You can hide it via the (i) button next to MagicTap in System Settings → System & App Protection Override."))
                .font(.system(size: 11.5))
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
    }

    private var footer: some View {
        HStack(spacing: 10) {
            if state.isTrusted {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text(L("perm.status.granted", "Authorized & active"))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.green)
                }

                Spacer()

                Button(L("perm.action.done", "Done")) {
                    onClose()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            } else {
                HStack(spacing: 7) {
                    ProgressView()
                        .controlSize(.small)
                    Text(L("perm.status.waiting", "Waiting for authorization…"))
                        .font(.system(size: 11.5))
                        .foregroundColor(.secondary)
                }

                Spacer(minLength: 8)

                Button(L("perm.action.later", "Later")) {
                    onClose()
                }
                .buttonStyle(.bordered)

                Button(L("perm.action.reset", "Reset & Ask Again")) {
                    onResetPermission()
                }
                .buttonStyle(.bordered)
                .help(L("perm.action.reset.help", "Clears a stale trust entry after a local rebuild and requests authorization again."))

                Button(L("perm.action.open", "Open System Settings")) {
                    onOpenSettings()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }
        }
    }

    private var grantedTitle: String {
        L("perm.title.granted", "Permission Active — MagicTap is Ready!")
    }

    private var grantedSubtitle: String {
        L("perm.subtitle.granted", "Global tap-to-click, smooth dragging, and pinch-to-zoom are now enabled.")
    }

    private var pendingTitle: String {
        switch permissionModel {
        case .systemAndAppProtectionOverride:
            return L("perm.title.override", "MagicTap needs System & App Protection Override")
        case .deviceControlAndDataAccess:
            return L("perm.title.deviceControl", "MagicTap needs Device Control permission")
        case .legacyAccessibility:
            return L("perm.title.legacy", "MagicTap needs Accessibility permission")
        }
    }

    private var pendingSubtitle: String {
        switch permissionModel {
        case .systemAndAppProtectionOverride:
            return L("perm.subtitle.override", "On macOS 27.3+, Apple moved mouse & input control utilities under System & App Protection Override.")
        case .deviceControlAndDataAccess:
            return L("perm.subtitle.deviceControl", "macOS requires Device Control and Data Access so MagicTap can send clicks, drags, and pinch-to-zoom events.")
        case .legacyAccessibility:
            return L("perm.subtitle.legacy", "macOS requires Accessibility access so MagicTap can send clicks, drags, and pinch-to-zoom events.")
        }
    }

    private var stepTexts: [String] {
        switch permissionModel {
        case .systemAndAppProtectionOverride:
            return [
                L("perm.step1.override", "Click “Open System Settings” below, then open Privacy & Security → System & App Protection Override."),
                L("perm.step2.override", "Click “+” (or pick MagicTap under Recent Requests), select MagicTap from Applications, and choose Override System Protections (global) so taps and drags work across all apps and the Desktop."),
                L("perm.step3.override", "Confirm macOS’s checklist — MagicTap detects authorization automatically with no restart needed.")
            ]
        case .deviceControlAndDataAccess:
            return [
                L("perm.step1.deviceControl", "Click “Open System Settings” below and go to Privacy & Security → Device Control and Data Access."),
                L("perm.step2.deviceControl", "Enable MagicTap (or click “+” and select MagicTap from Applications)."),
                L("perm.step3.deviceControl", "MagicTap detects authorization automatically — no restart needed.")
            ]
        case .legacyAccessibility:
            return [
                L("perm.step1.legacy", "Click “Open System Settings” below and go to Privacy & Security → Accessibility."),
                L("perm.step2.legacy", "Enable MagicTap (or click “+” and select MagicTap from Applications)."),
                L("perm.step3.legacy", "MagicTap detects authorization automatically — no restart needed.")
            ]
        }
    }

    private var transparencyTitle: String {
        if permissionModel.showsProtectionOverrideChecklist {
            return L("perm.trust.title.override", "Why does macOS mention Photos, Browsing History, or Passwords?")
        }
        return L("perm.trust.title.legacy", "What MagicTap actually accesses")
    }

    private var transparencyBody: String {
        if permissionModel.showsProtectionOverrideChecklist {
            return L("perm.trust.body.override", "Those items are Apple’s standard worst-case warning for any utility that posts global mouse events (CGEvent). MagicTap cannot customize or remove items from macOS’s dialog.")
        }
        return L("perm.trust.body.legacy", "MagicTap requests only the minimum capability required to translate Magic Mouse touch frames into smooth mouse clicks, drags, and pinch-to-zoom gestures.")
    }
}

extension MacOSPermissionModel {
    var localizedMenuGrantTitle: String {
        switch self {
        case .systemAndAppProtectionOverride:
            return L("perm.menu.override", "⚠️ Set up Protection Override…")
        case .deviceControlAndDataAccess:
            return L("perm.menu.deviceControl", "⚠️ Grant Device Control permission…")
        case .legacyAccessibility:
            return L("perm.menu.legacy", "⚠️ Grant Accessibility permission…")
        }
    }

    var localizedTooltipNeedsPermission: String {
        switch self {
        case .systemAndAppProtectionOverride:
            return L("perm.tooltip.override", "MagicTap: needs System & App Protection Override")
        case .deviceControlAndDataAccess:
            return L("perm.tooltip.deviceControl", "MagicTap: needs Device Control permission")
        case .legacyAccessibility:
            return L("perm.tooltip.legacy", "MagicTap: needs Accessibility permission")
        }
    }

    var localizedSidebarNeedsPermission: String {
        switch self {
        case .systemAndAppProtectionOverride:
            return L("perm.sidebar.override", "Needs Permission Setup")
        case .deviceControlAndDataAccess:
            return L("perm.sidebar.deviceControl", "Needs Device Control")
        case .legacyAccessibility:
            return L("perm.sidebar.legacy", "Needs Accessibility")
        }
    }

    var localizedBannerMessage: String {
        switch self {
        case .systemAndAppProtectionOverride:
            return L("perm.banner.override", "Allow MagicTap in System & App Protection Override to enable taps, drags, and pinch-to-zoom.")
        case .deviceControlAndDataAccess:
            return L("perm.banner.deviceControl", "Device Control permission is required to enable tap-to-click and smooth dragging.")
        case .legacyAccessibility:
            return L("perm.banner.legacy", "Accessibility permission is required to enable tap-to-click and smooth dragging.")
        }
    }
}
