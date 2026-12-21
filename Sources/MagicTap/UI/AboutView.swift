import SwiftUI

struct AboutView: View {
    private let repoURL = URL(string: "https://github.com/yuhan/MagicTap")!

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
                .frame(maxWidth: 340)

            Divider().frame(width: 300)

            Button(L("about.github", "View on GitHub")) {
                NSWorkspace.shared.open(repoURL)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

            Text("MIT License · © 2026 yuhan")
                .font(.system(size: 11))
                .foregroundColor(.secondary)
        }
        .padding(30)
        .frame(width: 440, height: 420)
    }
}
