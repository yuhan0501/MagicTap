import ApplicationServices
import Cocoa
import MagicTapCore
import os

final class EventSynthesizer {
    /// Custom marker placed on kCGEventSourceUserData so InputInterceptor ignores synthetic events.
    static let syntheticEventTag: Int64 = 0x4D54_4150 // 'MTAP'
    private static let gestureEventType = CGEventType(rawValue: 29)!
    private static let fieldGestureHIDType = CGEventField(rawValue: 110)!
    private static let fieldGestureZoomValue = CGEventField(rawValue: 113)!
    private static let fieldGesturePhase = CGEventField(rawValue: 132)!
    private static let hidTypeBeginGesture: Int64 = 61
    private static let hidTypeEndGesture: Int64 = 62
    private static let hidTypeZoom: Int64 = 8
    private static let phaseNone: Int64 = 0
    private static let phaseBegan: Int64 = 1
    private static let phaseChanged: Int64 = 2
    private static let phaseEnded: Int64 = 4

    private struct ClickChainState {
        var lastLeftTapTime: Double = 0
        var lastLeftTapPosition: CGPoint = .zero
        var clickCount: Int = 0
    }

    private let chainLock = OSAllocatedUnfairLock(initialState: ClickChainState())
    private let doubleClickInterval: Double

    init() {
        self.doubleClickInterval = NSEvent.doubleClickInterval
    }

    static func currentCursorLocation() -> CGPoint {
        guard let event = CGEvent(source: nil) else { return .zero }
        return event.location
    }

    func execute(_ action: GestureAction, at point: CGPoint, doubleTapEnabled: Bool) {
        switch action {
        case .none, .dragHold, .dragToggle, .pinchZoom:
            break
        case .leftClick:
            postClick(button: .left, at: point, count: nextLeftClickCount(at: point, enabled: doubleTapEnabled))
        case .rightClick:
            resetClickChain()
            postClick(button: .right, at: point, count: 1, holdMicroseconds: 40_000)
        case .middleClick:
            resetClickChain()
            postClick(button: .center, at: point, count: 1)
        case .doubleClick:
            resetClickChain()
            postClick(button: .left, at: point, count: 1)
            postClick(button: .left, at: point, count: 2)
        case .shortcut(let binding):
            postShortcut(binding)
        }
    }

    func postDragStart(origin: CGPoint, current: CGPoint) {
        resetClickChain()
        guard let down = CGEvent(
            mouseEventSource: nil,
            mouseType: .leftMouseDown,
            mouseCursorPosition: origin,
            mouseButton: .left
        ) else { return }
        tag(down)
        down.setIntegerValueField(.mouseEventClickState, value: 1)
        down.setDoubleValueField(.mouseEventPressure, value: 1.0)
        down.post(tap: .cghidEventTap)

        guard let drag = CGEvent(
            mouseEventSource: nil,
            mouseType: .leftMouseDragged,
            mouseCursorPosition: current,
            mouseButton: .left
        ) else { return }
        tag(drag)
        drag.setIntegerValueField(.mouseEventClickState, value: 1)
        drag.setDoubleValueField(.mouseEventPressure, value: 1.0)
        drag.post(tap: .cghidEventTap)
    }

    func postDragEnd(at point: CGPoint) {
        guard let up = CGEvent(
            mouseEventSource: nil,
            mouseType: .leftMouseUp,
            mouseCursorPosition: point,
            mouseButton: .left
        ) else { return }
        tag(up)
        up.setIntegerValueField(.mouseEventClickState, value: 1)
        up.post(tap: .cghidEventTap)
    }

    func postPinchBegin(at point: CGPoint) {
        postGestureEvent(hidType: Self.hidTypeBeginGesture, phase: Self.phaseNone, zoomValue: nil, at: point)
        postGestureEvent(hidType: Self.hidTypeZoom, phase: Self.phaseBegan, zoomValue: 0.0, at: point)
    }

    func postPinchChange(magnification: Double, at point: CGPoint) {
        postGestureEvent(hidType: Self.hidTypeZoom, phase: Self.phaseChanged, zoomValue: magnification, at: point)
    }

    func postPinchEnd(at point: CGPoint) {
        postGestureEvent(hidType: Self.hidTypeZoom, phase: Self.phaseEnded, zoomValue: 0.0, at: point)
        postGestureEvent(hidType: Self.hidTypeEndGesture, phase: Self.phaseNone, zoomValue: nil, at: point)
    }

    private func postGestureEvent(hidType: Int64, phase: Int64, zoomValue: Double?, at point: CGPoint) {
        guard let event = CGEvent(source: nil) else { return }
        event.type = Self.gestureEventType
        event.location = point
        tag(event)
        event.setIntegerValueField(Self.fieldGestureHIDType, value: hidType)
        event.setIntegerValueField(Self.fieldGesturePhase, value: phase)
        if let zoomValue {
            event.setDoubleValueField(Self.fieldGestureZoomValue, value: zoomValue)
        }
        event.post(tap: .cghidEventTap)
    }

    private func postClick(
        button: CGMouseButton,
        at point: CGPoint,
        count: Int,
        holdMicroseconds: UInt32 = 0
    ) {
        let downType: CGEventType
        let upType: CGEventType
        switch button {
        case .left:
            downType = .leftMouseDown
            upType = .leftMouseUp
        case .right:
            downType = .rightMouseDown
            upType = .rightMouseUp
        default:
            downType = .otherMouseDown
            upType = .otherMouseUp
        }

        guard let down = CGEvent(mouseEventSource: nil, mouseType: downType, mouseCursorPosition: point, mouseButton: button),
              let up = CGEvent(mouseEventSource: nil, mouseType: upType, mouseCursorPosition: point, mouseButton: button) else {
            return
        }
        tag(down)
        tag(up)
        down.setIntegerValueField(.mouseEventClickState, value: Int64(count))
        up.setIntegerValueField(.mouseEventClickState, value: Int64(count))
        down.post(tap: .cghidEventTap)
        if holdMicroseconds > 0 {
            usleep(holdMicroseconds)
        }
        up.post(tap: .cghidEventTap)
    }

    private func postShortcut(_ binding: ShortcutBinding) {
        guard let keyDown = CGEvent(keyboardEventSource: nil, virtualKey: binding.keyCode, keyDown: true),
              let keyUp = CGEvent(keyboardEventSource: nil, virtualKey: binding.keyCode, keyDown: false) else {
            return
        }
        let flags = CGEventFlags(rawValue: binding.modifiers)
        keyDown.flags = flags
        keyUp.flags = flags
        tag(keyDown)
        tag(keyUp)
        keyDown.post(tap: .cghidEventTap)
        usleep(12_000)
        keyUp.post(tap: .cghidEventTap)
    }

    private func nextLeftClickCount(at point: CGPoint, enabled: Bool) -> Int {
        let now = MonotonicClock.now()
        return chainLock.withLock { state in
            let near = abs(point.x - state.lastLeftTapPosition.x) < 6 && abs(point.y - state.lastLeftTapPosition.y) < 6
            let next: Int
            if enabled && near && (now - state.lastLeftTapTime) < doubleClickInterval {
                next = state.clickCount >= 3 ? 1 : state.clickCount + 1
            } else {
                next = 1
            }
            state.clickCount = next
            state.lastLeftTapTime = now
            state.lastLeftTapPosition = point
            return next
        }
    }

    private func resetClickChain() {
        chainLock.withLock { state in
            state.lastLeftTapTime = 0
            state.clickCount = 0
        }
    }

    private func tag(_ event: CGEvent) {
        event.setIntegerValueField(.eventSourceUserData, value: Self.syntheticEventTag)
    }
}

enum MonotonicClock {
    private static let scale: Double = {
        var info = mach_timebase_info_data_t()
        mach_timebase_info(&info)
        return Double(info.numer) / Double(info.denom) / 1_000_000_000.0
    }()

    static func now() -> Double {
        Double(mach_absolute_time()) * scale
    }
}
