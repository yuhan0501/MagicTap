import Cocoa

@main
@MainActor
enum MagicTapEntry {
    static func main() {
        AppLog.redirectStderr()
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }
}
