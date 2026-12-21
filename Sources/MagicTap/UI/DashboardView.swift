import MagicTapCore
import SwiftUI

struct DashboardView: View {
    @ObservedObject var state: AppState

    var body: some View {
        HStack(spacing: 0) {
            sidebar
                .frame(width: 210)
                .background(.ultraThinMaterial)

            Divider()

            Group {
                switch state.selectedTab {
                case .surface:
                    InteractiveSurfaceView(state: state)
                case .rules:
                    RulesEditorView(state: state)
                case .analytics:
                    AnalyticsChartsView(state: state)
                case .calibration:
                    CalibrationWizardView(state: state)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(nsColor: .windowBackgroundColor))
        }
        .frame(minWidth: 860, minHeight: 580)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 34, height: 34)
                VStack(alignment: .leading, spacing: 1) {
                    Text("MagicTap")
                        .font(.system(size: 15, weight: .semibold))
                    Text(state.connectedMice > 0
                         ? L("status.connected", "Magic Mouse Ready")
                         : L("status.disconnected", "No Mouse Connected"))
                        .font(.system(size: 10.5))
                        .foregroundColor(state.connectedMice > 0 ? .green : .secondary)
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 16)
            .padding(.bottom, 6)

            Divider().padding(.horizontal, 12)

            VStack(spacing: 4) {
                ForEach(DashboardTab.allCases) { tab in
                    Button {
                        state.selectedTab = tab
                    } label: {
                        HStack(spacing: 9) {
                            Image(systemName: tab.symbol)
                                .frame(width: 18)
                                .foregroundColor(state.selectedTab == tab ? .accentColor : .secondary)
                            Text(tab.title)
                                .font(.system(size: 13, weight: state.selectedTab == tab ? .semibold : .regular))
                                .foregroundColor(state.selectedTab == tab ? .primary : .secondary)
                            Spacer()
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(
                            RoundedRectangle(cornerRadius: 7)
                                .fill(state.selectedTab == tab ? Color.accentColor.opacity(0.14) : Color.clear)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)

            Spacer()

            Divider().padding(.horizontal, 12)

            VStack(alignment: .leading, spacing: 8) {
                Toggle(isOn: Binding(
                    get: { state.enabled },
                    set: { if $0 != state.enabled { state.toggleEnabled() } }
                )) {
                    Text(L("sidebar.enabled", "Tap to Click"))
                        .font(.system(size: 12, weight: .medium))
                }
                .toggleStyle(.switch)
                .controlSize(.small)

                Toggle(isOn: Binding(
                    get: { state.showDragCursorIndicator },
                    set: { state.toggleDragCursorIndicator($0) }
                )) {
                    Text(L("sidebar.dragIndicator", "Drag Cursor Indicator"))
                        .font(.system(size: 11.5, weight: .medium))
                }
                .toggleStyle(.switch)
                .controlSize(.small)

                VStack(alignment: .leading, spacing: 2) {
                    Text(L("sidebar.profile", "ACTIVE PROFILE"))
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundColor(.secondary)
                    Text(state.activeProfile.name)
                        .font(.system(size: 12, weight: .medium))
                        .lineLimit(1)
                    if let appName = state.autoSwitchedAppName {
                        Text(String(format: L("sidebar.autoswitched", "Auto: %@"), appName))
                            .font(.system(size: 10))
                            .foregroundColor(.accentColor)
                    }
                }

                if state.isDragging {
                    Label(
                        state.isDragLocked
                            ? L("sidebar.dragLocked", "Drag Locked")
                            : L("sidebar.dragging", "Dragging Active"),
                        systemImage: state.isDragLocked ? "lock.fill" : "hand.point.up.left.fill"
                    )
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(state.isDragLocked ? .purple : .blue)
                }
                if !state.isTrusted {
                    Label(L("sidebar.noperm", "Needs Accessibility"), systemImage: "exclamationmark.triangle.fill")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.orange)
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 14)
        }
    }
}
