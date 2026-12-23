import Cocoa
import MagicTapCore

@MainActor
final class UpdateChecker {
    private static let latestReleaseAPI = URL(string: "https://api.github.com/repos/yuhan0501/MagicTap/releases/latest")!
    private static let releasesPageURL = URL(string: "https://github.com/yuhan0501/MagicTap/releases/latest")!

    private struct GitHubRelease: Decodable {
        let tagName: String
        let htmlURL: URL
        let name: String?
        let body: String?

        enum CodingKeys: String, CodingKey {
            case tagName = "tag_name"
            case htmlURL = "html_url"
            case name
            case body
        }
    }

    private var isChecking = false

    func checkForUpdates() {
        guard !isChecking else { return }
        isChecking = true

        let currentRaw = (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "1.0.0"
        let currentVersion = AppVersion(currentRaw) ?? AppVersion(major: 1, minor: 0, patch: 0)

        var request = URLRequest(url: Self.latestReleaseAPI, timeoutInterval: 10)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("MagicTap/\(currentVersion.displayString)", forHTTPHeaderField: "User-Agent")

        Task { @MainActor in
            defer { self.isChecking = false }
            do {
                let (data, response) = try await URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse else {
                    self.presentErrorAlert(detail: L("update.error.body", "Could not check GitHub Releases right now. Please try again later or open the releases page."))
                    return
                }
                if http.statusCode == 404 {
                    self.presentErrorAlert(detail: L("update.error.body", "Could not check GitHub Releases right now. Please try again later or open the releases page."))
                    return
                }
                guard (200...299).contains(http.statusCode) else {
                    self.presentErrorAlert(detail: L("update.error.body", "Could not check GitHub Releases right now. Please try again later or open the releases page."))
                    return
                }

                let release = try JSONDecoder().decode(GitHubRelease.self, from: data)
                guard let latestVersion = AppVersion(release.tagName) else {
                    self.presentErrorAlert(detail: L("update.error.body", "Could not check GitHub Releases right now. Please try again later or open the releases page."))
                    return
                }

                if latestVersion > currentVersion {
                    self.presentUpdateAvailableAlert(
                        latest: latestVersion.displayString,
                        current: currentVersion.displayString,
                        notes: release.body,
                        url: release.htmlURL
                    )
                } else {
                    self.presentUpToDateAlert(current: currentVersion.displayString)
                }
            } catch {
                self.presentErrorAlert(detail: L("update.error.body", "Could not check GitHub Releases right now. Please try again later or open the releases page."))
            }
        }
    }

    private func presentUpdateAvailableAlert(latest: String, current: String, notes: String?, url: URL) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.icon = NSApp.applicationIconImage
        alert.messageText = String(format: L("update.available.title", "MagicTap %@ is available"), latest)

        var info = String(format: L("update.available.body", "You are currently using version %@. Would you like to open the release page to download the update?"), current)
        if let rawNotes = notes?.trimmingCharacters(in: .whitespacesAndNewlines), !rawNotes.isEmpty {
            let preview = String(rawNotes.prefix(360))
            let suffix = rawNotes.count > 360 ? "…" : ""
            info += "\n\n\(preview)\(suffix)"
        }
        alert.informativeText = info
        alert.addButton(withTitle: L("update.download", "Download Update"))
        alert.addButton(withTitle: L("ax.later", "Later"))

        if alert.runModal() == .alertFirstButtonReturn {
            NSWorkspace.shared.open(url)
        }
    }

    private func presentUpToDateAlert(current: String) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.icon = NSApp.applicationIconImage
        alert.messageText = L("update.upToDate.title", "You’re up to date")
        alert.informativeText = String(format: L("update.upToDate.body", "MagicTap %@ is the latest version available."), current)
        alert.addButton(withTitle: L("common.ok", "OK"))
        alert.runModal()
    }

    private func presentErrorAlert(detail: String) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.icon = NSApp.applicationIconImage
        alert.messageText = L("update.error.title", "Unable to check for updates")
        alert.informativeText = detail
        alert.addButton(withTitle: L("common.ok", "OK"))
        alert.addButton(withTitle: L("update.openReleases", "Open Releases Page"))
        if alert.runModal() == .alertSecondButtonReturn {
            NSWorkspace.shared.open(Self.releasesPageURL)
        }
    }
}
