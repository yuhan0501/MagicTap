import Foundation
import MagicTapCore

/// Strictly bounded ring-buffer event logger writing at most 150 lines / 32 KB with no backup files.
final class EventRingLogger: @unchecked Sendable {
    private static let maxLines = 150
    private static let maxBytes = 32 * 1024
    private static let flushDelay: TimeInterval = 0.5

    private let url: URL
    private let queue = DispatchQueue(label: "vip.himenu.magictap.eventlog", qos: .utility)
    private let formatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
        return f
    }()

    private var lines: [String] = []
    private var pendingFlush: DispatchWorkItem?

    init(path: String = NSString(string: "~/Library/Logs/magictap-events.log").expandingTildeInPath) {
        self.url = URL(fileURLWithPath: path)
        queue.async { [weak self] in
            self?.loadAndTrimExisting()
        }
    }

    func record(_ events: [TouchEventRecord]) {
        guard !events.isEmpty else { return }
        let now = Date()
        queue.async { [weak self] in
            guard let self else { return }
            let stamp = self.formatter.string(from: now)
            for ev in events {
                self.lines.append(self.format(ev, stamp: stamp))
            }
            self.trimLinesLocked()
            self.scheduleFlushLocked()
        }
    }

    func flushSync() {
        queue.sync {
            pendingFlush?.cancel()
            pendingFlush = nil
            writeLocked()
        }
    }

    private func loadAndTrimExisting() {
        guard let data = try? Data(contentsOf: url) else { return }
        let raw = String(decoding: data, as: UTF8.self)
        let existing = raw.split(whereSeparator: \.isNewline).map(String.init)
        lines = existing
        let oversized = data.count > Self.maxBytes || existing.count > Self.maxLines
        trimLinesLocked()
        if oversized {
            writeLocked()
        }
    }

    private func format(_ ev: TouchEventRecord, stamp: String) -> String {
        let tag: String
        switch ev.kind {
        case .action(let trigger, let action):
            tag = "OK \(trigger.rawValue)->\(action.shortLabel)"
        case .dragStart:
            tag = "OK drag-start"
        case .dragEnd:
            tag = "OK drag-end"
        case .pinchZoom:
            tag = "OK pinch-zoom"
        case .rejected(let reason):
            tag = "REJECT \(reason.rawValue)"
        }

        let pos = String(format: "%.2f,%.2f", ev.x, ev.y)
        let durMs = Int((ev.duration * 1000).rounded())
        let move = String(format: "%.3f", ev.surfaceMove)
        let cur = String(format: "%.1f", ev.cursorMove)
        let size = String(format: "%.2f", ev.maxSize)
        let major = String(format: "%.1f", ev.maxMajorAxis)
        return "\(stamp) [\(tag)] zone=\(ev.zone.rawValue) pos=(\(pos)) dur=\(durMs)ms move=\(move) cur=\(cur)px size=\(size) major=\(major)mm"
    }

    private func trimLinesLocked() {
        if lines.count > Self.maxLines {
            lines.removeFirst(lines.count - Self.maxLines)
        }
        var totalBytes = lines.reduce(0) { $0 + $1.utf8.count + 1 }
        while totalBytes > Self.maxBytes && !lines.isEmpty {
            let removed = lines.removeFirst()
            totalBytes -= removed.utf8.count + 1
        }
    }

    private func scheduleFlushLocked() {
        guard pendingFlush == nil else { return }
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.pendingFlush = nil
            self.writeLocked()
        }
        pendingFlush = work
        queue.asyncAfter(deadline: .now() + Self.flushDelay, execute: work)
    }

    private func writeLocked() {
        trimLinesLocked()
        let dir = url.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let payload = lines.isEmpty ? "" : (lines.joined(separator: "\n") + "\n")
        guard let data = payload.data(using: .utf8) else { return }
        try? data.write(to: url, options: .atomic)
    }
}
