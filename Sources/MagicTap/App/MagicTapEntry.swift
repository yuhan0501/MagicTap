import Cocoa
import Darwin

@main
@MainActor
enum MagicTapEntry {
    static let reopenNotificationName = NSNotification.Name("vip.himenu.magictap.reopen")

    static func main() {
        if let bundleID = Bundle.main.bundleIdentifier {
            let myPID = ProcessInfo.processInfo.processIdentifier
            let others = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
                .filter { $0.processIdentifier != myPID }
            if !others.isEmpty {
                DistributedNotificationCenter.default().postNotificationName(
                    reopenNotificationName,
                    object: nil,
                    userInfo: nil,
                    deliverImmediately: true
                )
                Darwin.exit(0)
            }
        }

        AppLog.redirectStderr()
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }
}
