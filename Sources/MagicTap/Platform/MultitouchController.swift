import CMultitouchBridge
import Cocoa
import IOKit
import MagicTapCore
import os

private func bridgeCallbackTrampoline(
    deviceID: UInt64,
    touches: UnsafePointer<MTBridgeTouch>?,
    count: Int32,
    context: UnsafeMutableRawPointer?
) {
    guard let context else { return }
    let controller = Unmanaged<MultitouchController>.fromOpaque(context).takeUnretainedValue()
    var samples: [TouchSample] = []
    if let touches, count > 0 {
        samples.reserveCapacity(Int(count))
        for i in 0..<Int(count) {
            let t = touches[i]
            samples.append(TouchSample(
                identifier: t.identifier,
                state: t.state,
                x: t.x,
                y: t.y,
                size: t.size,
                majorAxis: t.majorAxis,
                minorAxis: t.minorAxis,
                angle: t.angle
            ))
        }
    }
    controller.handleFrame(deviceID: deviceID, touches: samples)
}

private func ioServiceCallback(refcon: UnsafeMutableRawPointer?, iterator: io_iterator_t) {
    while case let obj = IOIteratorNext(iterator), obj != 0 {
        IOObjectRelease(obj)
    }
    guard let refcon else { return }
    let controller = Unmanaged<MultitouchController>.fromOpaque(refcon).takeUnretainedValue()
    controller.scheduleRestart(reason: "device topology changed", delay: 1.5)
}

final class MultitouchController {
    private let engineLock = OSAllocatedUnfairLock<GestureEngine>(initialState: GestureEngine())
    private let synthesizer = EventSynthesizer()
    private let eventLogger = EventRingLogger()
    private let deviceQueue = DispatchQueue(label: "vip.himenu.magictap.devices")
    let interceptor = InputInterceptor()

    private let uiPublishFlag = OSAllocatedUnfairLock(initialState: false)
    private let lastLivePushTime = OSAllocatedUnfairLock(initialState: 0.0)
    private var restartGeneration = 0
    private var notificationPort: IONotificationPortRef?
    private var addedIterator: io_iterator_t = 0
    private var removedIterator: io_iterator_t = 0
    private var monitorTimer: Timer?
    private var watchdogTimer: Timer?

    var onLiveTouches: (([LiveTouchSnapshot]) -> Void)?
    var onEvents: (([TouchEventRecord]) -> Void)?
    var onDraggingChanged: ((Bool, Bool) -> Void)?
    var onDeviceStatusChanged: ((Int) -> Void)?

    init(initialProfile: TapProfile, enabled: Bool) {
        engineLock.withLock { engine in
            engine.profile = initialProfile
            engine.isEnabled = enabled
        }

        interceptor.onPhysicalLeftDownDuringDrag = { [weak self] in
            guard let self else { return }
            self.engineLock.withLock { $0.cancelDragWithoutMouseUp() }
            self.onDraggingChanged?(false, false)
        }
        interceptor.onPhysicalRightDownDuringDrag = { [weak self] in
            self?.forceEndDragIfActive()
        }
        interceptor.onTapReset = { [weak self] in
            self?.forceEndDragIfActive()
            self?.forceEndPinchIfActive()
        }
    }

    func start() {
        _ = interceptor.ensureInstalled()
        deviceQueue.async { [weak self] in
            guard let self else { return }
            let attached = self.attachDevices()
            let count = self.externalMouseCount()
            AppLog.write("attached \(attached) device(s), trusted=\(AXIsProcessTrusted() ? 1 : 0)")
            DispatchQueue.main.async { [weak self] in
                self?.onDeviceStatusChanged?(count)
            }
        }
        watchIOKitDevices()
        watchWorkspaceWake()

        monitorTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            guard let self else { return }
            _ = self.interceptor.ensureInstalled()
            self.deviceQueue.async { [weak self] in
                guard let self else { return }
                if MTBridgeAreAttachedDevicesStale() {
                    self.performRestartOnDeviceQueue(reason: "stale device")
                } else {
                    let added = self.attachDevices()
                    if added > 0 {
                        AppLog.write("attached \(added) new device(s)")
                    }
                    let count = self.externalMouseCount()
                    DispatchQueue.main.async { [weak self] in
                        self?.onDeviceStatusChanged?(count)
                    }
                }
            }
        }

        watchdogTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self else { return }
            let (isDragging, isPinching) = self.engineLock.withLock { ($0.dragging, $0.pinching) }
            guard isDragging || isPinching else { return }
            let now = MonotonicClock.now()
            let cursor = self.interceptor.latestCursorLocation ?? EventSynthesizer.currentCursorLocation()
        let (cmds, evs) = self.engineLock.withLock { engine -> ([EngineCommand], [TouchEventRecord]) in
                var cmds: [EngineCommand] = []
                var evs: [TouchEventRecord] = []
                if isDragging {
                    let dragOut = engine.checkDragWatchdog(timestamp: now, cursor: cursor, timeout: 1.5)
                    cmds.append(contentsOf: dragOut.commands)
                    evs.append(contentsOf: dragOut.events)
                }
                if isPinching {
                    let pinchOut = engine.checkPinchWatchdog(timestamp: now, cursor: cursor, timeout: 1.5)
                    cmds.append(contentsOf: pinchOut.commands)
                    evs.append(contentsOf: pinchOut.events)
                }
                return (cmds, evs)
            }
            self.execute(cmds)
            if !evs.isEmpty {
                self.eventLogger.record(evs)
                self.onEvents?(evs)
            }
        }
    }

    func stop() {
        monitorTimer?.invalidate()
        monitorTimer = nil
        watchdogTimer?.invalidate()
        watchdogTimer = nil
        forceEndDragIfActive()
        forceEndPinchIfActive()
        interceptor.stop()
        deviceQueue.sync {
            MTBridgeDetachAll()
        }
        eventLogger.flushSync()
    }

    func updateProfile(_ profile: TapProfile) {
        engineLock.withLock { $0.profile = profile }
    }

    func updateEnabled(_ enabled: Bool) {
        let cursor = EventSynthesizer.currentCursorLocation()
        let cmds = engineLock.withLock { engine -> [EngineCommand] in
            engine.isEnabled = enabled
            if enabled { return [] }
            return engine.forceEndDrag(at: cursor) + engine.forceEndPinch(at: cursor)
        }
        if !enabled {
            interceptor.setPinching(false, cooldown: 0)
        }
        execute(cmds)
    }

    func setCalibrationMuted(_ muted: Bool) {
        let cursor = EventSynthesizer.currentCursorLocation()
        let cmds = engineLock.withLock { engine -> [EngineCommand] in
            engine.isMutedForCalibration = muted
            if !muted { return [] }
            return engine.forceEndDrag(at: cursor) + engine.forceEndPinch(at: cursor)
        }
        if muted {
            interceptor.setPinching(false, cooldown: 0)
        }
        execute(cmds)
    }

    func setDashboardVisible(_ visible: Bool) {
        uiPublishFlag.withLock { $0 = visible }
        if !visible {
            onLiveTouches?([])
        }
    }

    func externalMouseCount() -> Int {
        Int(MTBridgeExternalMouseCount())
    }

    func forceEndDragIfActive() {
        interceptor.setDragging(false)
        let cmds = engineLock.withLock {
            $0.forceEndDrag(at: EventSynthesizer.currentCursorLocation())
        }
        execute(cmds)
    }

    func forceEndPinchIfActive() {
        interceptor.setPinching(false, cooldown: 0)
        let cmds = engineLock.withLock {
            $0.forceEndPinch(at: EventSynthesizer.currentCursorLocation())
        }
        execute(cmds)
    }

    func handleFrame(deviceID: UInt64, touches: [TouchSample]) {
        let now = MonotonicClock.now()
        let cursor = interceptor.latestCursorLocation ?? EventSynthesizer.currentCursorLocation()
        let collectLive = uiPublishFlag.withLock { $0 }

        let physButtonDown: Bool
        let physLeftDown: Bool
        if interceptor.isTapActive {
            physButtonDown = interceptor.physicalButtonDown
            physLeftDown = interceptor.physicalLeftDown
        } else {
            let leftDown = CGEventSource.buttonState(.combinedSessionState, button: .left)
            let rightDown = CGEventSource.buttonState(.combinedSessionState, button: .right)
            let engineDragging = engineLock.withLock { $0.dragging }
            physButtonDown = (!engineDragging && leftDown) || rightDown
            physLeftDown = false
        }

        let output = engineLock.withLock { engine in
            engine.processFrame(
                deviceID: deviceID,
                touches: touches,
                timestamp: now,
                cursor: cursor,
                physicalButtonDown: physButtonDown,
                physicalLeftDown: physLeftDown,
                collectLiveSnapshots: collectLive
            )
        }

        execute(output.commands)

        if !output.events.isEmpty {
            eventLogger.record(output.events)
            DispatchQueue.main.async { [weak self] in
                self?.onEvents?(output.events)
            }
        }

        if collectLive {
            let shouldPush = lastLivePushTime.withLock { last -> Bool in
                if output.liveTouches.isEmpty || (now - last) >= 0.030 {
                    last = now
                    return true
                }
                return false
            }
            if shouldPush {
                let snaps = output.liveTouches
                DispatchQueue.main.async { [weak self] in
                    self?.onLiveTouches?(snaps)
                }
            }
        }
    }

    private func execute(_ commands: [EngineCommand]) {
        guard !commands.isEmpty else { return }
        for cmd in commands {
            switch cmd {
            case .performAction(let action, let point):
                synthesizer.execute(action, at: point, doubleTapEnabled: true)
            case .dragStart(let origin, let current):
                let (stillDragging, isLocked) = engineLock.withLock { ($0.dragging, $0.dragLocked) }
                guard stillDragging else { continue }
                interceptor.setDragging(true)
                synthesizer.postDragStart(origin: origin, current: current)
                onDraggingChanged?(true, isLocked)
            case .dragEnd(let point):
                interceptor.setDragging(false)
                synthesizer.postDragEnd(at: point)
                onDraggingChanged?(false, false)
            case .pinchBegin(let point):
                interceptor.setPinching(true)
                synthesizer.postPinchBegin(at: point)
            case .pinchChange(let magnification, let point):
                synthesizer.postPinchChange(magnification: magnification, at: point)
            case .pinchEnd(let point):
                interceptor.setPinching(false, cooldown: 0.20)
                synthesizer.postPinchEnd(at: point)
            case .scheduleDragGraceCheck(let generation, let delay):
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                    guard let self else { return }
                    let out = self.engineLock.withLock {
                        $0.handleDragGraceTimeout(
                            generation: generation,
                            timestamp: MonotonicClock.now(),
                            cursor: EventSynthesizer.currentCursorLocation()
                        )
                    }
                    self.execute(out.commands)
                    if !out.events.isEmpty {
                        self.eventLogger.record(out.events)
                        self.onEvents?(out.events)
                    }
                }
            }
        }
    }

    private func attachDevices() -> Int {
        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        return Int(MTBridgeAttachExternalMice(bridgeCallbackTrampoline, selfPtr))
    }

    fileprivate func scheduleRestart(reason: String, delay: Double) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.restartGeneration += 1
            let gen = self.restartGeneration
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self, gen == self.restartGeneration else { return }
                self.restartDevices(reason: reason)
            }
        }
    }

    private func restartDevices(reason: String) {
        deviceQueue.async { [weak self] in
            self?.performRestartOnDeviceQueue(reason: reason)
        }
    }

    private func performRestartOnDeviceQueue(reason: String) {
        MTBridgeDetachAll()
        interceptor.resetPhysicalButtons()
        let cursor = interceptor.latestCursorLocation ?? EventSynthesizer.currentCursorLocation()
        let cmds = engineLock.withLock { $0.resetContacts(cursor: cursor) }
        execute(cmds)
        let added = attachDevices()
        let count = externalMouseCount()
        AppLog.write("restart (\(reason)): attached \(added) device(s)")
        DispatchQueue.main.async { [weak self] in
            self?.onDeviceStatusChanged?(count)
        }
    }

    private func watchIOKitDevices() {
        let port = IONotificationPortCreate(kIOMainPortDefault)
        notificationPort = port
        CFRunLoopAddSource(CFRunLoopGetMain(), IONotificationPortGetRunLoopSource(port).takeUnretainedValue(), .defaultMode)
        let selfPtr = Unmanaged.passUnretained(self).toOpaque()

        if IOServiceAddMatchingNotification(
            port,
            kIOFirstMatchNotification,
            IOServiceMatching("AppleMultitouchDevice"),
            ioServiceCallback,
            selfPtr,
            &addedIterator
        ) == KERN_SUCCESS {
            while case let obj = IOIteratorNext(addedIterator), obj != 0 { IOObjectRelease(obj) }
        }

        if IOServiceAddMatchingNotification(
            port,
            kIOTerminatedNotification,
            IOServiceMatching("AppleMultitouchDevice"),
            ioServiceCallback,
            selfPtr,
            &removedIterator
        ) == KERN_SUCCESS {
            while case let obj = IOIteratorNext(removedIterator), obj != 0 { IOObjectRelease(obj) }
        }
    }

    private func watchWorkspaceWake() {
        let names: [Notification.Name] = [
            NSWorkspace.didWakeNotification,
            NSWorkspace.screensDidWakeNotification,
            NSWorkspace.sessionDidBecomeActiveNotification
        ]
        let wsCenter = NSWorkspace.shared.notificationCenter
        for name in names {
            wsCenter.addObserver(forName: name, object: nil, queue: .main) { [weak self] note in
                self?.scheduleRestart(reason: note.name.rawValue, delay: 2.0)
            }
        }
        DistributedNotificationCenter.default().addObserver(
            forName: NSNotification.Name("com.apple.screenIsUnlocked"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.scheduleRestart(reason: "screenUnlocked", delay: 2.0)
        }
    }
}
