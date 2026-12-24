import ApplicationServices
import Cocoa
import os

final class InputInterceptor {
    struct State {
        var tapStarted = false
        var isTapActive = false
        var isDragging = false
        var isPinching = false
        var pinchSuppressUntil: Double = 0
        var physicalLeftDown = false
        var physicalRightDown = false
        var latestCursor: CGPoint?
        var circuitBroken = false
        var recentTimeoutTimes: [Double] = []
    }

    let state = OSAllocatedUnfairLock(initialState: State())
    var onPhysicalLeftDownDuringDrag: (() -> Void)?
    var onPhysicalRightDownDuringDrag: (() -> Void)?
    var onTapReset: (() -> Void)?

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var tapRunLoop: CFRunLoop?
    private var tapThread: Thread?

    var isTapActive: Bool {
        state.withLock { $0.isTapActive }
    }

    var physicalLeftDown: Bool {
        state.withLock { $0.physicalLeftDown }
    }

    var physicalButtonDown: Bool {
        state.withLock { $0.physicalLeftDown || $0.physicalRightDown }
    }

    var latestCursorLocation: CGPoint? {
        state.withLock { $0.latestCursor }
    }

    func setDragging(_ dragging: Bool) {
        state.withLock { $0.isDragging = dragging }
    }

    func setPinching(_ pinching: Bool, cooldown: Double = 0.20) {
        let suppressUntil = pinching ? 0 : (cooldown > 0 ? MonotonicClock.now() + cooldown : 0)
        state.withLock { s in
            s.isPinching = pinching
            s.pinchSuppressUntil = suppressUntil
        }
    }

    func resetPhysicalButtons() {
        state.withLock { s in
            s.physicalLeftDown = false
            s.physicalRightDown = false
            s.isDragging = false
            s.isPinching = false
            s.pinchSuppressUntil = 0
        }
    }

    @discardableResult
    func ensureInstalled() -> Bool {
        let alreadyHandled = state.withLock { s -> Bool in
            if s.circuitBroken { return true }
            return s.tapStarted
        }
        if alreadyHandled {
            if let tap = eventTap, state.withLock({ $0.isTapActive && !$0.circuitBroken }) {
                if !CGEvent.tapIsEnabled(tap: tap) {
                    CGEvent.tapEnable(tap: tap, enable: true)
                }
            }
            return isTapActive
        }

        guard AXIsProcessTrusted() else { return false }

        state.withLock { $0.tapStarted = true }

        // Run CGEventTap on its own high-priority background thread so UI/menu/IOKit never block system input.
        let thread = Thread { [weak self] in
            self?.runEventTapLoop()
        }
        thread.name = "vip.himenu.magictap.eventtap"
        thread.qualityOfService = .userInteractive
        tapThread = thread
        thread.start()
        return true
    }

    func stop() {
        let rl = tapRunLoop
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
            if let source = runLoopSource, let rl {
                CFRunLoopRemoveSource(rl, source, .commonModes)
            }
        }
        if let rl {
            CFRunLoopStop(rl)
        }
        tapRunLoop = nil
        runLoopSource = nil
        eventTap = nil
        tapThread = nil
        state.withLock { s in
            s.tapStarted = false
            s.isTapActive = false
            s.isDragging = false
            s.isPinching = false
            s.pinchSuppressUntil = 0
            s.physicalLeftDown = false
            s.physicalRightDown = false
        }
    }

    private func runEventTapLoop() {
        let eventTypes: [UInt32] = [
            CGEventType.mouseMoved.rawValue,
            CGEventType.leftMouseDragged.rawValue,
            CGEventType.rightMouseDragged.rawValue,
            CGEventType.scrollWheel.rawValue,
            CGEventType.leftMouseDown.rawValue,
            CGEventType.leftMouseUp.rawValue,
            CGEventType.rightMouseDown.rawValue,
            CGEventType.rightMouseUp.rawValue,
            29,
        ]
        let mask: CGEventMask = eventTypes.reduce(0) { $0 | (CGEventMask(1) << $1) }

        let refcon = Unmanaged.passUnretained(self).toOpaque()
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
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
            state.withLock { s in
                s.tapStarted = false
                s.isTapActive = false
            }
            AppLog.write("failed to create CGEventTap")
            return
        }

        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        let currentRL = CFRunLoopGetCurrent()
        eventTap = tap
        runLoopSource = source
        tapRunLoop = currentRL

        CFRunLoopAddSource(currentRL, source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        state.withLock { $0.isTapActive = true }
        AppLog.write("installed CGEventTap (session, background thread)")

        CFRunLoopRun()

        CFRunLoopRemoveSource(currentRL, source, .commonModes)
        state.withLock { $0.isTapActive = false }
    }

    private func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            let now = MonotonicClock.now()
            let shouldTripCircuitBreaker = state.withLock { s -> Bool in
                s.physicalLeftDown = false
                s.physicalRightDown = false
                s.isDragging = false
                s.isPinching = false
                s.pinchSuppressUntil = 0
                guard type == .tapDisabledByTimeout else { return false }
                s.recentTimeoutTimes.removeAll { (now - $0) > 10.0 }
                s.recentTimeoutTimes.append(now)
                if s.recentTimeoutTimes.count >= 3 {
                    s.circuitBroken = true
                    s.isTapActive = false
                    return true
                }
                return false
            }

            if shouldTripCircuitBreaker {
                if let tap = eventTap {
                    CGEvent.tapEnable(tap: tap, enable: false)
                }
                AppLog.write("CGEventTap circuit breaker tripped after repeated timeouts")
            } else if let tap = eventTap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }

            DispatchQueue.main.async { [weak self] in
                self?.onTapReset?()
            }
            return Unmanaged.passUnretained(event)
        }

        let loc = event.location
        if type == .mouseMoved || type == .leftMouseDragged || type == .rightMouseDragged
            || type == .leftMouseDown || type == .leftMouseUp || type == .rightMouseDown || type == .rightMouseUp {
            state.withLock { $0.latestCursor = loc }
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
                    DispatchQueue.main.async { [weak self] in
                        self?.onPhysicalLeftDownDuringDrag?()
                    }
                } else if fireRightCancel {
                    DispatchQueue.main.async { [weak self] in
                        self?.onPhysicalRightDownDuringDrag?()
                    }
                }
            }
            return Unmanaged.passUnretained(event)
        }

        let (dragging, pinching, suppressUntil) = state.withLock { ($0.isDragging, $0.isPinching, $0.pinchSuppressUntil) }
        if type.rawValue == 29 {
            if event.getIntegerValueField(.eventSourceUserData) == EventSynthesizer.syntheticEventTag {
                return Unmanaged.passUnretained(event)
            }
            if pinching || MonotonicClock.now() < suppressUntil {
                // Suppress native two-finger swipe gestures during pinch and post-pinch settle window.
                return nil
            }
            return Unmanaged.passUnretained(event)
        }

        if type == .scrollWheel {
            if dragging || pinching || MonotonicClock.now() < suppressUntil {
                // Suppress accidental inertial glass scroll while dragging or pinching.
                return nil
            }
            return Unmanaged.passUnretained(event)
        }

        guard dragging else {
            return Unmanaged.passUnretained(event)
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

    private static let maxLogBytes = 256 * 1024
    private static let keepLogBytes = 64 * 1024

    static func redirectStderr() {
        let url = URL(fileURLWithPath: logPath)
        let dir = url.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        if let attrs = try? FileManager.default.attributesOfItem(atPath: logPath),
           let size = attrs[.size] as? Int,
           size > maxLogBytes,
           let data = try? Data(contentsOf: url) {
            let start = max(0, data.count - keepLogBytes)
            var tail = data.subdata(in: start..<data.count)
            if let newlineIdx = tail.firstIndex(of: 0x0A) {
                tail = tail.subdata(in: tail.index(after: newlineIdx)..<tail.endIndex)
            }
            try? tail.write(to: url, options: .atomic)
        }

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