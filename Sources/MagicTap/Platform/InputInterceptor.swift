import ApplicationServices
import Cocoa
import os

final class InputInterceptor {
    struct State {
        var isTapActive = false
        var isDragging = false
        var physicalLeftDown = false
        var physicalRightDown = false
    }

    let state = OSAllocatedUnfairLock(initialState: State())
    var onPhysicalLeftDownDuringDrag: (() -> Void)?
    var onPhysicalRightDownDuringDrag: (() -> Void)?

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?

    var isTapActive: Bool {
        state.withLock { $0.isTapActive }
    }

    var physicalLeftDown: Bool {
        state.withLock { $0.physicalLeftDown }
    }

    var physicalButtonDown: Bool {
        state.withLock { $0.physicalLeftDown || $0.physicalRightDown }
    }

    func setDragging(_ dragging: Bool) {
        state.withLock { $0.isDragging = dragging }
    }

    @discardableResult
    func ensureInstalled() -> Bool {
        if let tap = eventTap {
            if !CGEvent.tapIsEnabled(tap: tap) {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
            return true
        }
        guard AXIsProcessTrusted() else { return false }

        let mask: CGEventMask =
            (1 << CGEventType.mouseMoved.rawValue) |
            (1 << CGEventType.scrollWheel.rawValue) |
            (1 << CGEventType.leftMouseDown.rawValue) |
            (1 << CGEventType.leftMouseUp.rawValue) |
            (1 << CGEventType.rightMouseDown.rawValue) |
            (1 << CGEventType.rightMouseUp.rawValue)

        let refcon = Unmanaged.passUnretained(self).toOpaque()
        guard let tap = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: { _, type, event, refcon in
                guard let refcon else { return Unmanaged.passUnretained(event) }
                let interceptor = Unmanaged<InputInterceptor>.fromOpaque(refcon).takeUnretainedValue()
                return interceptor.handle(type: type, event: event)
            },
            userInfo: refcon
        ) else {
            AppLog.write("failed to create CGEventTap")
            return false
        }

        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        eventTap = tap
        runLoopSource = source
        state.withLock { $0.isTapActive = true }
        AppLog.write("installed CGEventTap")
        return true
    }

    private func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap = eventTap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
            return Unmanaged.passUnretained(event)
        }

        if type == .leftMouseDown || type == .leftMouseUp || type == .rightMouseDown || type == .rightMouseUp {
            let isSynthetic = event.getIntegerValueField(.eventSourceUserData) == EventSynthesizer.syntheticEventTag
            if !isSynthetic {
                let (fireLeftCancel, fireRightCancel) = state.withLock { s -> (Bool, Bool) in
                    var leftCancel = false
                    var rightCancel = false
                    switch type {
                    case .leftMouseDown:
                        s.physicalLeftDown = true
                        if s.isDragging {
                            s.isDragging = false
                            leftCancel = true
                        }
                    case .leftMouseUp:
                        s.physicalLeftDown = false
                    case .rightMouseDown:
                        s.physicalRightDown = true
                        if s.isDragging {
                            rightCancel = true
                        }
                    case .rightMouseUp:
                        s.physicalRightDown = false
                    default:
                        break
                    }
                    return (leftCancel, rightCancel)
                }
                if fireLeftCancel {
                    onPhysicalLeftDownDuringDrag?()
                } else if fireRightCancel {
                    DispatchQueue.main.async { [weak self] in
                        self?.onPhysicalRightDownDuringDrag?()
                    }
                }
            }
            return Unmanaged.passUnretained(event)
        }

        let dragging = state.withLock { $0.isDragging }
        guard dragging else {
            return Unmanaged.passUnretained(event)
        }

        if type == .scrollWheel {
            // Suppress accidental inertial glass scroll while dragging.
            return nil
        }

        if type == .mouseMoved {
            event.type = .leftMouseDragged
            event.setIntegerValueField(.mouseEventButtonNumber, value: Int64(CGMouseButton.left.rawValue))
            event.setIntegerValueField(.mouseEventClickState, value: 1)
            event.setDoubleValueField(.mouseEventPressure, value: 1.0)
            return Unmanaged.passUnretained(event)
        }

        return Unmanaged.passUnretained(event)
    }
}

enum AppLog {
    static let logPath = NSString(string: "~/Library/Logs/magictap.log").expandingTildeInPath
    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return f
    }()

    static func redirectStderr() {
        logPath.withCString { path in
            _ = freopen(path, "a", stderr)
        }
    }

    static func write(_ message: String) {
        let stamp = formatter.string(from: Date())
        let line = "\(stamp) magictap: \(message)\n"
        fputs(line, stderr)
        fflush(stderr)
    }
}
