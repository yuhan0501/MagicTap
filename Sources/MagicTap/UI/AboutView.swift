import SwiftUI

struct AboutView: View {
    private let websiteURL = URL(string: "https://magictap.himenu.vip")!
    private let repoURL = URL(string: "https://github.com/yuhan0501/MagicTap")!
    private let issuesURL = URL(string: "https://github.com/yuhan0501/MagicTap/issues")!
    var onCheckForUpdates: () -> Void = {}

    var body: some View {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"

        VStack(spacing: 14) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .interpolation(.high)
                .frame(width: 88, height: 88)

            VStack(spacing: 3) {
                Text("MagicTap")
                    .font(.system(size: 22, weight: .bold))
                Text(String(format: L("about.version", "Version %@ (%@)"), version, build))
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }

            Text(L("about.body", "Precision tap-to-click, zone customization, palm rejection, smooth tap-and-a-half drag, heatmaps, and live analytics for the Apple Magic Mouse."))
                .font(.system(size: 13))
                .multilineTextAlignment(.center)
                .frame(maxWidth: 360)

            Divider().frame(width: 320)

            Button(L("about.checkUpdates", "Check for Updates…")) {
                onCheckForUpdates()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

            HStack(spacing: 10) {
                Button(L("about.website", "Website")) {
                    NSWorkspace.shared.open(websiteURL)
                }
                Button(L("about.github", "GitHub")) {
                    NSWorkspace.shared.open(repoURL)
                }
                Button(L("about.issues", "Report Issue")) {
                    NSWorkspace.shared.open(issuesURL)
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.regular)

            Text("MIT License · © 2026 yuhan0501")
                .font(.system(size: 11))
                .foregroundColor(.secondary)
        }
        .padding(30)
        .frame(width: 460, height: 440)
    }
}
