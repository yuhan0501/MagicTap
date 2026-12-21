import CoreGraphics
import Foundation

public enum EngineCommand: Equatable, Sendable {
    case performAction(GestureAction, at: CGPoint)
    case dragStart(origin: CGPoint, current: CGPoint)
    case dragEnd(at: CGPoint)
    case scheduleDragGraceCheck(generation: Int, afterSeconds: Double)
}

public struct EngineFrameOutput: Sendable {
    public var commands: [EngineCommand]
    public var events: [TouchEventRecord]
    public var liveTouches: [LiveTouchSnapshot]

    public init(
        commands: [EngineCommand] = [],
        events: [TouchEventRecord] = [],
        liveTouches: [LiveTouchSnapshot] = []
    ) {
        self.commands = commands
        self.events = events
        self.liveTouches = liveTouches
    }
}

public final class GestureEngine {
    public var profile: TapProfile
    public var isEnabled: Bool = true
    public var isMutedForCalibration: Bool = false

    private struct ActiveContact {
        let deviceID: UInt64
        let id: Int32
        let startTime: Double
        let startX: Float
        let startY: Float
        let startCursor: CGPoint
        let startZone: TouchZone

        var x: Float
        var y: Float
        var maxSurfaceMove: Float = 0
        var motionAnchorX: Float
        var motionAnchorY: Float
        var motionAnchorTime: Double
        var lastScrollMoveTime: Double = 0
        var maxSize: Float
        var maxMajorAxis: Float
        var lastSize: Float
        var lastMajorAxis: Float
        var lastMinorAxis: Float
        var lastAngle: Float
        var lastState: Int32
        var frames: Int = 0
        var touched: Bool = false
        var sawPhysicalButton: Bool
        var scrolled: Bool = false
        var simultaneousLanding: Bool = false
        var dragArmed: Bool = false
        var chordID: Int?
        var seenInFrame: Bool = true
    }

    private struct ChordGroup {
        let deviceID: UInt64
        let startTime: Double
        var peakCount: Int
        var aliveCount: Int
        var invalidated: Bool = false
        var maxMove: Float = 0
        var maxSize: Float = 0
        var maxMajor: Float = 0
        var avgX: Float = 0
        var avgY: Float = 0
        var sampleCount: Int = 0
    }

    private var contacts: [ActiveContact] = []
    private var chords: [Int: ChordGroup] = [:]
    private var nextChordID: Int = 1

    private var lastScrollTime: Double = 0
    private var lastPhysicalTime: Double = 0
    private var lastPostTime: Double = 0

    // Tap-and-a-half & two-finger drag state
    private var isDragging: Bool = false
    private var isDragLocked: Bool = false
    private var dragDeviceID: UInt64?
    private var dragContactID: Int32?
    private var dragLiftGeneration: Int = 0
    private var lastLeftTapTime: Double = 0
    private var lastLeftTapCursor: CGPoint = .zero
    private var lastDragEndTime: Double = 0
    private var lastDragActivityTime: Double = 0

    public init(profile: TapProfile = TapProfile.builtInPresets[0]) {
        self.profile = profile
    }

    public var dragging: Bool { isDragging }
    public var dragLocked: Bool { isDragging && isDragLocked }

    public func resetContacts(cursor: CGPoint = .zero) -> [EngineCommand] {
        var cmds: [EngineCommand] = []
        if isDragging {
            isDragging = false
            isDragLocked = false
            dragDeviceID = nil
            dragContactID = nil
            dragLiftGeneration += 1
            lastDragActivityTime = 0
            cmds.append(.dragEnd(at: cursor))
        }
        contacts.removeAll(keepingCapacity: true)
        chords.removeAll(keepingCapacity: true)
        lastScrollTime = 0
        lastPhysicalTime = 0
        lastLeftTapTime = 0
        lastDragEndTime = 0
        return cmds
    }

    public func forceEndDrag(at cursor: CGPoint) -> [EngineCommand] {
        guard isDragging else { return [] }
        isDragging = false
        isDragLocked = false
        dragDeviceID = nil
        dragContactID = nil
        dragLiftGeneration += 1
        lastDragActivityTime = 0
        return [.dragEnd(at: cursor)]
    }

    public func cancelDragWithoutMouseUp() {
        isDragging = false
        isDragLocked = false
        dragDeviceID = nil
        dragContactID = nil
        dragLiftGeneration += 1
        lastDragActivityTime = 0
    }

    public func checkDragWatchdog(timestamp: Double, cursor: CGPoint, timeout: Double = 1.5) -> EngineFrameOutput {
        guard isDragging, !isDragLocked, lastDragActivityTime > 0, (timestamp - lastDragActivityTime) > timeout else {
            return EngineFrameOutput()
        }
        isDragging = false
        isDragLocked = false
        dragDeviceID = nil
        dragContactID = nil
        dragLiftGeneration += 1
        lastDragActivityTime = 0
        lastDragEndTime = timestamp

        let event = TouchEventRecord(
            timestamp: timestamp,
            x: 0.25,
            y: 0.65,
            duration: 0,
            surfaceMove: 0,
            cursorMove: 0,
            maxSize: 0,
            maxMajorAxis: 0,
            zone: .left,
            kind: .dragEnd
        )
        return EngineFrameOutput(
            commands: [.dragEnd(at: cursor)],
            events: [event],
            liveTouches: []
        )
    }

    public func handleDragGraceTimeout(generation: Int, timestamp: Double, cursor: CGPoint) -> EngineFrameOutput {
        guard isDragging, !isDragLocked, dragContactID == nil, dragLiftGeneration == generation else {
            return EngineFrameOutput()
        }
        isDragging = false
        isDragLocked = false
        dragDeviceID = nil
        dragContactID = nil
        dragLiftGeneration += 1
        lastDragEndTime = timestamp

        let event = TouchEventRecord(
            timestamp: timestamp,
            x: 0.25,
            y: 0.65,
            duration: 0,
            surfaceMove: 0,
            cursorMove: 0,
            maxSize: 0,
            maxMajorAxis: 0,
            zone: .left,
            kind: .dragEnd
        )
        return EngineFrameOutput(
            commands: [.dragEnd(at: cursor)],
            events: [event],
            liveTouches: []
        )
    }

    public func processFrame(
        deviceID: UInt64,
        touches: [TouchSample],
        timestamp: Double,
        cursor: CGPoint,
        physicalButtonDown: Bool,
        physicalLeftDown: Bool,
        collectLiveSnapshots: Bool
    ) -> EngineFrameOutput {
        var commands: [EngineCommand] = []
        var events: [TouchEventRecord] = []

        let zones = profile.zones
        let rej = profile.rejection
        let hasRightAction = !profile.action(for: .rightTap).isNone
        let chordEnabled = !profile.action(for: .twoFingerTap).isNone || !profile.action(for: .threeFingerTap).isNone
        let dragEnabled = profile.action(for: .leftTapHoldDrag) == .dragHold

        if physicalButtonDown {
            lastPhysicalTime = timestamp
            if isDragging {
                isDragging = false
                isDragLocked = false
                dragDeviceID = nil
                dragContactID = nil
                dragLiftGeneration += 1
                lastDragActivityTime = 0
                lastDragEndTime = timestamp
                if !physicalLeftDown {
                    commands.append(.dragEnd(at: cursor))
                }
                events.append(TouchEventRecord(
                    timestamp: timestamp,
                    x: 0.25,
                    y: 0.65,
                    duration: 0,
                    surfaceMove: 0,
                    cursorMove: 0,
                    maxSize: 0,
                    maxMajorAxis: 0,
                    zone: .left,
                    kind: .dragEnd
                ))
            }
        }

        for idx in contacts.indices where contacts[idx].deviceID == deviceID {
            contacts[idx].seenInFrame = false
        }

        for sample in touches {
            let existingIndex = contacts.firstIndex { $0.deviceID == deviceID && $0.id == sample.identifier }
            let idx: Int
            var isNew = false

            if let found = existingIndex {
                idx = found
            } else {
                isNew = true
                let z0 = ZoneClassifier.classify(
                    x: sample.x,
                    y: sample.y,
                    geometry: zones,
                    hasRightAction: hasRightAction
                )

                // Seamless re-attach during the 70ms capacitive-flicker grace period.
                if isDragging && !isDragLocked && dragContactID == nil && dragDeviceID == deviceID && z0.isActive {
                    dragContactID = sample.identifier
                    dragLiftGeneration += 1
                    lastDragActivityTime = timestamp
                }

                var armed = false
                if isEnabled && !isMutedForCalibration && dragEnabled && !isDragging && !physicalButtonDown && z0 == .left {
                    let elapsed = timestamp - lastLeftTapTime
                    let cursorDist = hypot(cursor.x - lastLeftTapCursor.x, cursor.y - lastLeftTapCursor.y)
                    if lastLeftTapTime > 0 && elapsed < rej.doubleTapWindow && cursorDist < 25.0 {
                        armed = true
                        lastLeftTapTime = 0
                    }
                }

                contacts.append(ActiveContact(
                    deviceID: deviceID,
                    id: sample.identifier,
                    startTime: timestamp,
                    startX: sample.x,
                    startY: sample.y,
                    startCursor: cursor,
                    startZone: z0,
                    x: sample.x,
                    y: sample.y,
                    motionAnchorX: sample.x,
                    motionAnchorY: sample.y,
                    motionAnchorTime: timestamp,
                    maxSize: sample.size,
                    maxMajorAxis: sample.majorAxis,
                    lastSize: sample.size,
                    lastMajorAxis: sample.majorAxis,
                    lastMinorAxis: sample.minorAxis,
                    lastAngle: sample.angle,
                    lastState: sample.state,
                    sawPhysicalButton: physicalButtonDown,
                    dragArmed: armed,
                    seenInFrame: true
                ))
                idx = contacts.count - 1
            }

            contacts[idx].x = sample.x
            contacts[idx].y = sample.y
            contacts[idx].lastSize = sample.size
            contacts[idx].lastMajorAxis = sample.majorAxis
            contacts[idx].lastMinorAxis = sample.minorAxis
            contacts[idx].lastAngle = sample.angle
            contacts[idx].lastState = sample.state
            contacts[idx].frames += 1
            if sample.size > contacts[idx].maxSize { contacts[idx].maxSize = sample.size }
            if sample.majorAxis > contacts[idx].maxMajorAxis { contacts[idx].maxMajorAxis = sample.majorAxis }
            if sample.state == 4 || sample.state == 5 { contacts[idx].touched = true }

            let move = hypot(sample.x - contacts[idx].startX, sample.y - contacts[idx].startY)
            if move > contacts[idx].maxSurfaceMove { contacts[idx].maxSurfaceMove = move }
            if physicalButtonDown { contacts[idx].sawPhysicalButton = true }
            contacts[idx].seenInFrame = true

            let isThisDragging = isDragging && contacts[idx].deviceID == dragDeviceID && contacts[idx].id == dragContactID
            if isThisDragging {
                lastDragActivityTime = timestamp
            }

            // Strict zone isolation: blocked rear/edge/seam contacts never participate in chords, simul-landing, or scroll suppression.
            if contacts[idx].startZone.isActive {
                if isNew {
                    let matchWindow = chordEnabled ? 0.08 : 0.06
                    for otherIdx in contacts.indices where otherIdx != idx {
                        guard contacts[otherIdx].deviceID == deviceID,
                              contacts[otherIdx].startZone.isActive else { continue }
                        if abs(timestamp - contacts[otherIdx].startTime) < matchWindow {
                            if chordEnabled {
                                let cid: Int
                                if let existingCID = contacts[otherIdx].chordID {
                                    cid = existingCID
                                } else {
                                    cid = nextChordID
                                    nextChordID += 1
                                    contacts[otherIdx].chordID = cid
                                    chords[cid] = ChordGroup(
                                        deviceID: deviceID,
                                        startTime: min(contacts[otherIdx].startTime, timestamp),
                                        peakCount: 1,
                                        aliveCount: 1,
                                        maxMove: contacts[otherIdx].maxSurfaceMove,
                                        maxSize: contacts[otherIdx].maxSize,
                                        maxMajor: contacts[otherIdx].maxMajorAxis,
                                        avgX: contacts[otherIdx].startX,
                                        avgY: contacts[otherIdx].startY,
                                        sampleCount: 1
                                    )
                                }
                                contacts[idx].chordID = cid
                                contacts[idx].dragArmed = false
                                contacts[otherIdx].dragArmed = false
                                if var grp = chords[cid] {
                                    grp.peakCount += 1
                                    grp.aliveCount += 1
                                    grp.avgX += contacts[idx].startX
                                    grp.avgY += contacts[idx].startY
                                    grp.sampleCount += 1
                                    chords[cid] = grp
                                }
                                break
                            } else {
                                contacts[idx].simultaneousLanding = true
                                contacts[otherIdx].simultaneousLanding = true
                            }
                        }
                    }
                }

                if !isThisDragging {
                    if !contacts[idx].scrolled {
                        if Double(contacts[idx].maxSurfaceMove) >= rej.scrollTriggerMove {
                            contacts[idx].scrolled = true
                            contacts[idx].lastScrollMoveTime = timestamp
                            contacts[idx].motionAnchorX = sample.x
                            contacts[idx].motionAnchorY = sample.y
                            contacts[idx].motionAnchorTime = timestamp
                            lastScrollTime = timestamp
                        }
                    } else {
                        let recentMove = hypot(sample.x - contacts[idx].motionAnchorX, sample.y - contacts[idx].motionAnchorY)
                        if Double(recentMove) >= 0.015 {
                            contacts[idx].lastScrollMoveTime = timestamp
                            contacts[idx].motionAnchorX = sample.x
                            contacts[idx].motionAnchorY = sample.y
                            contacts[idx].motionAnchorTime = timestamp
                            lastScrollTime = timestamp
                        } else if (timestamp - contacts[idx].motionAnchorTime) >= 0.12 {
                            contacts[idx].motionAnchorX = sample.x
                            contacts[idx].motionAnchorY = sample.y
                            contacts[idx].motionAnchorTime = timestamp
                        }
                    }
                }

                if let cid = contacts[idx].chordID, var grp = chords[cid] {
                    if contacts[idx].maxSurfaceMove > grp.maxMove { grp.maxMove = contacts[idx].maxSurfaceMove }
                    if contacts[idx].maxSize > grp.maxSize { grp.maxSize = contacts[idx].maxSize }
                    if contacts[idx].maxMajorAxis > grp.maxMajor { grp.maxMajor = contacts[idx].maxMajorAxis }
                    if contacts[idx].sawPhysicalButton { grp.invalidated = true }
                    chords[cid] = grp
                }
            }

            if contacts[idx].dragArmed {
                let palmBlocked = isPalmOversized(
                    maxSize: contacts[idx].maxSize,
                    maxMajor: contacts[idx].maxMajorAxis,
                    config: rej
                )
                if !isEnabled || isMutedForCalibration || !dragEnabled || isDragging
                    || contacts[idx].sawPhysicalButton || contacts[idx].simultaneousLanding
                    || Double(contacts[idx].maxSurfaceMove) >= rej.scrollTriggerMove
                    || (timestamp - contacts[idx].startTime) > 0.60
                    || palmBlocked {
                    contacts[idx].dragArmed = false
                } else if contacts[idx].touched {
                    let cdev = hypot(cursor.x - contacts[idx].startCursor.x, cursor.y - contacts[idx].startCursor.y)
                    if cdev >= rej.dragStartCursorThreshold {
                        contacts[idx].dragArmed = false
                        isDragging = true
                        dragDeviceID = deviceID
                        dragContactID = contacts[idx].id
                        lastDragActivityTime = timestamp
                        commands.append(.dragStart(origin: contacts[idx].startCursor, current: cursor))
                        events.append(TouchEventRecord(
                            timestamp: timestamp,
                            x: contacts[idx].startX,
                            y: contacts[idx].startY,
                            duration: timestamp - contacts[idx].startTime,
                            surfaceMove: contacts[idx].maxSurfaceMove,
                            cursorMove: cdev,
                            maxSize: contacts[idx].maxSize,
                            maxMajorAxis: contacts[idx].maxMajorAxis,
                            zone: contacts[idx].startZone,
                            kind: .dragStart
                        ))
                    }
                }
            }
        }

        // Process lifted contacts for this device.
        var i = 0
        while i < contacts.count {
            let c = contacts[i]
            if c.deviceID != deviceID || c.seenInFrame {
                i += 1
                continue
            }

            let dur = timestamp - c.startTime
            let cursorDev = hypot(cursor.x - c.startCursor.x, cursor.y - c.startCursor.y)

            // Active dragging finger lifted: hold drag across brief capacitive flicker.
            if isDragging && c.deviceID == dragDeviceID && c.id == dragContactID {
                dragContactID = nil
                dragLiftGeneration += 1
                commands.append(.scheduleDragGraceCheck(generation: dragLiftGeneration, afterSeconds: rej.dragFlickerGrace))
                contacts.remove(at: i)
                continue
            }

            // Chord member lifted.
            if let cid = c.chordID, var grp = chords[cid] {
                if !c.touched || dur >= rej.maxTapDuration || Double(c.maxSurfaceMove) >= rej.maxSurfaceMove * 2.4
                    || c.sawPhysicalButton || cursorDev > rej.maxCursorMove * 1.8
                    || isPalmOversized(maxSize: c.maxSize, maxMajor: c.maxMajorAxis, config: rej) {
                    grp.invalidated = true
                }
                grp.aliveCount -= 1
                if grp.aliveCount <= 0 {
                    chords.removeValue(forKey: cid)
                    let centerX = grp.sampleCount > 0 ? grp.avgX / Float(grp.sampleCount) : c.startX
                    let centerY = grp.sampleCount > 0 ? grp.avgY / Float(grp.sampleCount) : c.startY
                    let totalDur = timestamp - grp.startTime
                    let trigger: GestureTrigger = grp.peakCount >= 3 ? .threeFingerTap : .twoFingerTap
                    let action = profile.action(for: trigger)
                    let debounceHit = lastPostTime > 0 && (timestamp - lastPostTime) < 0.08 && timestamp >= lastPostTime

                    if !isEnabled {
                        events.append(makeEvent(timestamp, centerX, centerY, totalDur, grp.maxMove, cursorDev, grp.maxSize, grp.maxMajor, c.startZone, .rejected(.disabled)))
                    } else if grp.invalidated || totalDur >= rej.maxTapDuration {
                        let reason: RejectionReason = totalDur >= rej.maxTapDuration ? .longPress : .moved
                        events.append(makeEvent(timestamp, centerX, centerY, totalDur, grp.maxMove, cursorDev, grp.maxSize, grp.maxMajor, c.startZone, .rejected(reason)))
                    } else if action.isNone {
                        events.append(makeEvent(timestamp, centerX, centerY, totalDur, grp.maxMove, cursorDev, grp.maxSize, grp.maxMajor, c.startZone, .rejected(.unbound)))
                    } else if debounceHit {
                        events.append(makeEvent(timestamp, centerX, centerY, totalDur, grp.maxMove, cursorDev, grp.maxSize, grp.maxMajor, c.startZone, .rejected(.debounce)))
                    } else if action == .dragToggle {
                        lastLeftTapTime = 0
                        lastPostTime = timestamp
                        if isDragging {
                            isDragging = false
                            isDragLocked = false
                            dragDeviceID = nil
                            dragContactID = nil
                            dragLiftGeneration += 1
                            lastDragActivityTime = 0
                            lastDragEndTime = timestamp
                            if !isMutedForCalibration {
                                commands.append(.dragEnd(at: cursor))
                            }
                            events.append(makeEvent(timestamp, centerX, centerY, totalDur, grp.maxMove, cursorDev, grp.maxSize, grp.maxMajor, c.startZone, .dragEnd))
                        } else {
                            isDragging = true
                            isDragLocked = true
                            dragDeviceID = deviceID
                            dragContactID = nil
                            lastDragActivityTime = timestamp
                            if !isMutedForCalibration {
                                commands.append(.dragStart(origin: cursor, current: cursor))
                            }
                            events.append(makeEvent(timestamp, centerX, centerY, totalDur, grp.maxMove, cursorDev, grp.maxSize, grp.maxMajor, c.startZone, .dragStart))
                        }
                    } else {
                        lastLeftTapTime = 0
                        lastPostTime = timestamp
                        if !isMutedForCalibration {
                            commands.append(.performAction(action, at: cursor))
                        }
                        events.append(makeEvent(timestamp, centerX, centerY, totalDur, grp.maxMove, cursorDev, grp.maxSize, grp.maxMajor, c.startZone, .action(trigger, action)))
                    }
                } else {
                    chords[cid] = grp
                }
                contacts.remove(at: i)
                continue
            }

            // In two-finger drag lock mode, only a clean single-finger active-zone tap releases the drag (without clicking).
            if isDragging && isDragLocked {
                let palmBlocked = isPalmOversized(maxSize: c.maxSize, maxMajor: c.maxMajorAxis, config: rej)
                let cleanReleaseTap = c.startZone.isActive
                    && c.touched
                    && dur >= rej.minTapDuration
                    && c.frames >= 2
                    && dur < rej.maxTapDuration
                    && Double(c.maxSurfaceMove) < rej.maxSurfaceMove
                    && !c.sawPhysicalButton
                    && cursorDev <= rej.maxCursorMove
                    && !palmBlocked
                if cleanReleaseTap {
                    isDragging = false
                    isDragLocked = false
                    dragDeviceID = nil
                    dragContactID = nil
                    dragLiftGeneration += 1
                    lastDragActivityTime = 0
                    lastDragEndTime = timestamp
                    lastLeftTapTime = 0
                    lastPostTime = timestamp
                    if !isMutedForCalibration {
                        commands.append(.dragEnd(at: cursor))
                    }
                    events.append(makeEvent(timestamp, c.startX, c.startY, dur, c.maxSurfaceMove, cursorDev, c.maxSize, c.maxMajorAxis, c.startZone, .dragEnd))
                } else {
                    events.append(makeEvent(timestamp, c.startX, c.startY, dur, c.maxSurfaceMove, cursorDev, c.maxSize, c.maxMajorAxis, c.startZone, .rejected(.dragging)))
                }
                contacts.remove(at: i)
                continue
            }

            let otherScrolling = contacts.contains { other in
                other.id != c.id
                    && other.deviceID == deviceID
                    && other.seenInFrame
                    && other.startZone.isActive
                    && other.scrolled
                    && (timestamp - other.lastScrollMoveTime) < rej.scrollCooldown
            }
            let palmBlocked = isPalmOversized(maxSize: c.maxSize, maxMajor: c.maxMajorAxis, config: rej)

            let reason: RejectionReason?
            if !isEnabled {
                reason = .disabled
            } else if isDragging {
                reason = .dragging
            } else if lastDragEndTime > 0 && (timestamp - lastDragEndTime) < 0.10 {
                reason = .postDrag
            } else if c.startZone == .rear {
                reason = .rear
            } else if c.startZone == .edge {
                reason = .edge
            } else if c.startZone == .seam {
                reason = .seam
            } else if c.sawPhysicalButton || (lastPhysicalTime > 0 && (timestamp - lastPhysicalTime) < 0.15) {
                reason = .physicalButton
            } else if !c.touched {
                reason = .hover
            } else if dur < rej.minTapDuration || c.frames < 2 {
                reason = .tooShort
            } else if dur >= rej.maxTapDuration {
                reason = .longPress
            } else if Double(c.maxSurfaceMove) >= rej.maxSurfaceMove {
                reason = .moved
            } else if palmBlocked {
                reason = .palmSize
            } else if Double(c.maxSize) < rej.minTouchSize {
                reason = .tooLight
            } else if cursorDev > rej.maxCursorMove {
                reason = .cursorMoved
            } else if rej.blockScrollCooldown && (otherScrolling || (lastScrollTime > 0 && (timestamp - lastScrollTime) < rej.scrollCooldown)) {
                reason = .scrolling
            } else if rej.blockSimultaneousLanding && c.simultaneousLanding {
                reason = .simultaneousLanding
            } else if lastPostTime > 0 && (timestamp - lastPostTime) < 0.08 && timestamp >= lastPostTime {
                reason = .debounce
            } else {
                reason = nil
            }

            if let rejectReason = reason {
                events.append(makeEvent(timestamp, c.startX, c.startY, dur, c.maxSurfaceMove, cursorDev, c.maxSize, c.maxMajorAxis, c.startZone, .rejected(rejectReason)))
            } else {
                let trigger: GestureTrigger
                switch c.startZone {
                case .left: trigger = .leftTap
                case .middle: trigger = .middleTap
                case .right: trigger = .rightTap
                default: trigger = .leftTap
                }
                let action = profile.action(for: trigger)
                if action.isNone {
                    events.append(makeEvent(timestamp, c.startX, c.startY, dur, c.maxSurfaceMove, cursorDev, c.maxSize, c.maxMajorAxis, c.startZone, .rejected(.unbound)))
                } else {
                    if trigger == .leftTap && action == .leftClick {
                        lastLeftTapTime = timestamp
                        lastLeftTapCursor = cursor
                    } else {
                        lastLeftTapTime = 0
                    }
                    lastPostTime = timestamp
                    if !isMutedForCalibration {
                        commands.append(.performAction(action, at: cursor))
                    }
                    events.append(makeEvent(timestamp, c.startX, c.startY, dur, c.maxSurfaceMove, cursorDev, c.maxSize, c.maxMajorAxis, c.startZone, .action(trigger, action)))
                }
            }

            contacts.remove(at: i)
        }

        var snapshots: [LiveTouchSnapshot] = []
        if collectLiveSnapshots && !contacts.isEmpty {
            snapshots.reserveCapacity(contacts.count)
            for c in contacts {
                let dur = timestamp - c.startTime
                let palmBlocked = isPalmOversized(maxSize: c.maxSize, maxMajor: c.maxMajorAxis, config: rej)
                snapshots.append(LiveTouchSnapshot(
                    id: c.id,
                    x: c.x,
                    y: c.y,
                    size: c.lastSize,
                    majorAxis: c.lastMajorAxis,
                    minorAxis: c.lastMinorAxis,
                    angle: c.lastAngle,
                    state: c.lastState,
                    duration: dur,
                    zone: c.startZone,
                    isPalmBlocked: palmBlocked,
                    isResting: dur >= rej.maxTapDuration,
                    isDragging: isDragging && c.deviceID == dragDeviceID && c.id == dragContactID
                ))
            }
        }

        return EngineFrameOutput(commands: commands, events: events, liveTouches: snapshots)
    }

    private func isPalmOversized(maxSize: Float, maxMajor: Float, config: RejectionConfig) -> Bool {
        let tooBigSize = config.isMaxSizeLimited && Double(maxSize) > config.maxTouchSize
        let tooBigMajor = config.isMaxMajorLimited && Double(maxMajor) > config.maxMajorAxis
        return tooBigSize || tooBigMajor
    }

    private func makeEvent(
        _ ts: Double,
        _ x: Float,
        _ y: Float,
        _ dur: Double,
        _ move: Float,
        _ cdev: Double,
        _ size: Float,
        _ major: Float,
        _ zone: TouchZone,
        _ kind: TouchEventKind
    ) -> TouchEventRecord {
        TouchEventRecord(
            timestamp: ts,
            x: x,
            y: y,
            duration: dur,
            surfaceMove: move,
            cursorMove: cdev,
            maxSize: size,
            maxMajorAxis: major,
            zone: zone,
            kind: kind
        )
    }
}
