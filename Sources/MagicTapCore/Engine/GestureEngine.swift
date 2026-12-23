import CoreGraphics
import Foundation

public enum EngineCommand: Equatable, Sendable {
    case performAction(GestureAction, at: CGPoint)
    case dragStart(origin: CGPoint, current: CGPoint)
    case dragEnd(at: CGPoint)
    case scheduleDragGraceCheck(generation: Int, afterSeconds: Double)
    case pinchBegin(at: CGPoint)
    case pinchChange(magnification: Double, at: CGPoint)
    case pinchEnd(at: CGPoint)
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
        var participatedInDrag: Bool = false
        var participatedInPinch: Bool = false
        var chordID: Int?
        var seenInFrame: Bool = true
    }

    private struct ChordGroup {
        let deviceID: UInt64
        let startTime: Double
        var peakCount: Int
        var aliveCount: Int
        var invalidated: Bool = false
        var dragged: Bool = false
        var pinched: Bool = false
        var maxMove: Float = 0
        var maxSize: Float = 0
        var maxMajor: Float = 0
        var avgX: Float = 0
        var avgY: Float = 0
        var sampleCount: Int = 0
    }

    private struct PinchCandidate {
        let deviceID: UInt64
        let idA: Int32
        let idB: Int32
        let anchorAX: Double
        let anchorAY: Double
        let anchorBX: Double
        let anchorBY: Double
        let anchorDistMM: Double
        let anchorMidX: Double
        let anchorMidY: Double
        var disqualified: Bool = false
    }

    private struct TwoFingerDragCandidate {
        let deviceID: UInt64
        let idA: Int32
        let idB: Int32
        let startTime: Double
        let startCursor: CGPoint
        var disqualified: Bool = false
    }

    private static let surfaceWidthMM: Double = 51.5
    private static let surfaceHeightMM: Double = 90.5
    private static let pinchStartDistanceMM: Double = 4.0
    private static let pinchMinSingleFingerMoveMM: Double = 1.2
    private static let pinchMaxPreActivationMidMoveMM: Double = 10.0
    private static let pinchBaseScaleMM: Double = 25.0
    private static let pinchMinDeltaStep: Double = 0.001
    private static let pinchMaxDeltaStep: Double = 0.25
    private static let postPinchCooldown: Double = 0.12
    private static let twoFingerHoldMatchWindow: Double = 0.10
    private static let twoFingerHoldArmTimeout: Double = 0.60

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
    private var dragContactIDs: Set<Int32> = []
    private var dragRequiredCount: Int = 1
    private var twoFingerDragCandidate: TwoFingerDragCandidate?
    private var dragLiftGeneration: Int = 0
    private var lastLeftTapTime: Double = 0
    private var lastLeftTapCursor: CGPoint = .zero
    private var lastDragEndTime: Double = 0
    private var lastDragActivityTime: Double = 0

    private var isDragAwaitingReattach: Bool {
        isDragging && !isDragLocked && dragContactIDs.count < dragRequiredCount
    }

    // Two-finger pinch-to-zoom state
    private var pinchCandidate: PinchCandidate?
    private var isPinching: Bool = false
    private var pinchDeviceID: UInt64?
    private var pinchContactIDs: (Int32, Int32)?
    private var pinchStartTime: Double = 0
    private var pinchLastDistMM: Double = 0
    private var pinchLastActivityTime: Double = 0
    private var lastPinchEndTime: Double = 0
    private var pinchMidNormX: Float = 0.5
    private var pinchMidNormY: Float = 0.5
    private var pinchMaxDeltaMM: Double = 0

    public init(profile: TapProfile = .default) {
        self.profile = profile
    }

    public var dragging: Bool { isDragging }
    public var dragLocked: Bool { isDragging && isDragLocked }
    public var pinching: Bool { isPinching }

    public func resetContacts(cursor: CGPoint = .zero) -> [EngineCommand] {
        var cmds: [EngineCommand] = []
        if isDragging {
            isDragging = false
            isDragLocked = false
            dragDeviceID = nil
            dragContactIDs.removeAll()
            dragRequiredCount = 1
            dragLiftGeneration += 1
            lastDragActivityTime = 0
            cmds.append(.dragEnd(at: cursor))
        }
        twoFingerDragCandidate = nil
        if isPinching {
            isPinching = false
            pinchDeviceID = nil
            pinchContactIDs = nil
            pinchStartTime = 0
            pinchLastDistMM = 0
            pinchLastActivityTime = 0
            pinchMaxDeltaMM = 0
            cmds.append(.pinchEnd(at: cursor))
        }
        pinchCandidate = nil
        contacts.removeAll(keepingCapacity: true)
        chords.removeAll(keepingCapacity: true)
        lastScrollTime = 0
        lastPhysicalTime = 0
        lastLeftTapTime = 0
        lastDragEndTime = 0
        lastPinchEndTime = 0
        return cmds
    }

    public func forceEndPinch(at cursor: CGPoint) -> [EngineCommand] {
        guard isPinching else {
            pinchCandidate = nil
            return []
        }
        isPinching = false
        pinchDeviceID = nil
        pinchContactIDs = nil
        pinchCandidate = nil
        pinchStartTime = 0
        pinchLastDistMM = 0
        pinchLastActivityTime = 0
        pinchMaxDeltaMM = 0
        return [.pinchEnd(at: cursor)]
    }

    public func checkPinchWatchdog(timestamp: Double, cursor: CGPoint, timeout: Double = 1.5) -> EngineFrameOutput {
        guard isPinching, pinchLastActivityTime > 0, (timestamp - pinchLastActivityTime) > timeout else {
            return EngineFrameOutput()
        }
        var commands: [EngineCommand] = []
        var events: [TouchEventRecord] = []
        endActivePinch(timestamp: timestamp, cursor: cursor, commands: &commands, events: &events)
        return EngineFrameOutput(commands: commands, events: events, liveTouches: [])
    }

    public func forceEndDrag(at cursor: CGPoint) -> [EngineCommand] {
        twoFingerDragCandidate = nil
        guard isDragging else { return [] }
        isDragging = false
        isDragLocked = false
        dragDeviceID = nil
        dragContactIDs.removeAll()
        dragRequiredCount = 1
        dragLiftGeneration += 1
        lastDragActivityTime = 0
        return [.dragEnd(at: cursor)]
    }

    public func cancelDragWithoutMouseUp() {
        isDragging = false
        isDragLocked = false
        dragDeviceID = nil
        dragContactIDs.removeAll()
        dragRequiredCount = 1
        twoFingerDragCandidate = nil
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
        dragContactIDs.removeAll()
        dragRequiredCount = 1
        twoFingerDragCandidate = nil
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
        guard isDragging, !isDragLocked, dragContactIDs.count < dragRequiredCount, dragLiftGeneration == generation else {
            return EngineFrameOutput()
        }
        isDragging = false
        isDragLocked = false
        dragDeviceID = nil
        dragContactIDs.removeAll()
        dragRequiredCount = 1
        twoFingerDragCandidate = nil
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
        let twoFingerHoldDragEnabled = profile.action(for: .twoFingerTap) == .dragHold
        let pinchEnabled = profile.action(for: .twoFingerPinch) == .pinchZoom

        if physicalButtonDown {
            lastPhysicalTime = timestamp
            pinchCandidate = nil
            twoFingerDragCandidate = nil
            if isPinching {
                endActivePinch(timestamp: timestamp, cursor: cursor, commands: &commands, events: &events)
            }
            if isDragging {
                isDragging = false
                isDragLocked = false
                dragDeviceID = nil
                dragContactIDs.removeAll()
                dragRequiredCount = 1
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
                if isDragAwaitingReattach && dragDeviceID == deviceID && z0.isActive {
                    dragContactIDs.insert(sample.identifier)
                    if dragContactIDs.count >= dragRequiredCount {
                        dragLiftGeneration += 1
                        lastDragActivityTime = timestamp
                    }
                }
                let joinedActiveDrag = isDragging && dragDeviceID == deviceID && dragContactIDs.contains(sample.identifier)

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
                    participatedInDrag: joinedActiveDrag,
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

            let isThisDragging = isDragging && contacts[idx].deviceID == dragDeviceID && dragContactIDs.contains(contacts[idx].id)
            if isThisDragging && dragContactIDs.count >= dragRequiredCount {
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
                if !isEnabled || isMutedForCalibration || !dragEnabled || isDragging || isPinching
                    || contacts[idx].sawPhysicalButton || contacts[idx].simultaneousLanding
                    || Double(contacts[idx].maxSurfaceMove) >= rej.scrollTriggerMove
                    || (timestamp - contacts[idx].startTime) > 0.60
                    || palmBlocked {
                    contacts[idx].dragArmed = false
                } else if contacts[idx].touched {
                    let cdev = hypot(cursor.x - contacts[idx].startCursor.x, cursor.y - contacts[idx].startCursor.y)
                    if cdev >= rej.dragStartCursorThreshold {
                        contacts[idx].dragArmed = false
                        contacts[idx].participatedInDrag = true
                        isDragging = true
                        isDragLocked = false
                        dragDeviceID = deviceID
                        dragRequiredCount = 1
                        dragContactIDs = [contacts[idx].id]
                        twoFingerDragCandidate = nil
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

        // Evaluate two-finger pinch-to-zoom before processing lifted contacts.
        let eligiblePinchIndices = contacts.indices.filter { idx in
            let c = contacts[idx]
            return c.deviceID == deviceID
                && c.seenInFrame
                && (c.startZone.isActive || c.startZone == .seam)
                && c.touched
                && !c.sawPhysicalButton
                && !isPalmOversized(maxSize: c.maxSize, maxMajor: c.maxMajorAxis, config: rej)
        }

        if isPinching && pinchDeviceID == deviceID {
            let canContinue = isEnabled && !isMutedForCalibration && pinchEnabled && !isDragging && !physicalButtonDown
            if canContinue,
               eligiblePinchIndices.count == 2,
               let ids = pinchContactIDs {
                let idx0 = eligiblePinchIndices[0]
                let idx1 = eligiblePinchIndices[1]
                let sortedPair: (Int, Int) = contacts[idx0].id < contacts[idx1].id ? (idx0, idx1) : (idx1, idx0)
                if contacts[sortedPair.0].id == ids.0 && contacts[sortedPair.1].id == ids.1 {
                    let cA = contacts[sortedPair.0]
                    let cB = contacts[sortedPair.1]
                    let ax = Double(cA.x) * Self.surfaceWidthMM
                    let ay = Double(cA.y) * Self.surfaceHeightMM
                    let bx = Double(cB.x) * Self.surfaceWidthMM
                    let by = Double(cB.y) * Self.surfaceHeightMM
                    let distMM = hypot(bx - ax, by - ay)
                    pinchMidNormX = (cA.x + cB.x) * 0.5
                    pinchMidNormY = (cA.y + cB.y) * 0.5
                    pinchLastActivityTime = timestamp
                    lastScrollTime = timestamp

                    let rawDelta = ((distMM - pinchLastDistMM) / Self.pinchBaseScaleMM) * max(0.25, rej.pinchSensitivity)
                    let clampedDelta = max(-Self.pinchMaxDeltaStep, min(Self.pinchMaxDeltaStep, rawDelta))
                    if abs(clampedDelta) >= Self.pinchMinDeltaStep {
                        let stepDelta = abs(distMM - pinchLastDistMM)
                        pinchLastDistMM = distMM
                        pinchMaxDeltaMM += stepDelta
                        commands.append(.pinchChange(magnification: clampedDelta, at: cursor))
                    }
                } else {
                    endActivePinch(timestamp: timestamp, cursor: cursor, commands: &commands, events: &events)
                }
            } else {
                endActivePinch(timestamp: timestamp, cursor: cursor, commands: &commands, events: &events)
            }
        } else if !isPinching {
            let canDetect = isEnabled && !isMutedForCalibration && pinchEnabled && !isDragging && !physicalButtonDown
            if canDetect && eligiblePinchIndices.count == 2 {
                let idx0 = eligiblePinchIndices[0]
                let idx1 = eligiblePinchIndices[1]
                let (idxA, idxB) = contacts[idx0].id < contacts[idx1].id ? (idx0, idx1) : (idx1, idx0)
                let idA = contacts[idxA].id
                let idB = contacts[idxB].id
                let ax = Double(contacts[idxA].x) * Self.surfaceWidthMM
                let ay = Double(contacts[idxA].y) * Self.surfaceHeightMM
                let bx = Double(contacts[idxB].x) * Self.surfaceWidthMM
                let by = Double(contacts[idxB].y) * Self.surfaceHeightMM
                let dist = hypot(bx - ax, by - ay)
                let midX = (ax + bx) * 0.5
                let midY = (ay + by) * 0.5

                if var cand = pinchCandidate, cand.deviceID == deviceID, cand.idA == idA, cand.idB == idB {
                    if !cand.disqualified {
                        let dxA = ax - cand.anchorAX
                        let dyA = ay - cand.anchorAY
                        let moveA = hypot(dxA, dyA)
                        let dxB = bx - cand.anchorBX
                        let dyB = by - cand.anchorBY
                        let moveB = hypot(dxB, dyB)
                        let midMove = hypot(midX - cand.anchorMidX, midY - cand.anchorMidY)
                        let absDeltaDist = abs(dist - cand.anchorDistMM)
                        let dot = dxA * dxB + dyA * dyB

                        if midMove >= Self.pinchMaxPreActivationMidMoveMM && absDeltaDist < Self.pinchStartDistanceMM {
                            cand.disqualified = true
                            pinchCandidate = cand
                        } else if absDeltaDist >= Self.pinchStartDistanceMM
                            && absDeltaDist > midMove * 1.15
                            && min(moveA, moveB) >= Self.pinchMinSingleFingerMoveMM
                            && dot <= 0.25 * moveA * moveB {
                            isPinching = true
                            pinchDeviceID = deviceID
                            pinchContactIDs = (idA, idB)
                            pinchCandidate = nil
                            twoFingerDragCandidate = nil
                            pinchStartTime = timestamp
                            pinchLastDistMM = dist
                            pinchLastActivityTime = timestamp
                            pinchMidNormX = (contacts[idxA].x + contacts[idxB].x) * 0.5
                            pinchMidNormY = (contacts[idxA].y + contacts[idxB].y) * 0.5
                            pinchMaxDeltaMM = absDeltaDist
                            lastLeftTapTime = 0
                            lastScrollTime = timestamp

                            contacts[idxA].participatedInPinch = true
                            contacts[idxB].participatedInPinch = true
                            contacts[idxA].dragArmed = false
                            contacts[idxB].dragArmed = false
                            if let cid = contacts[idxA].chordID, var grp = chords[cid] {
                                grp.invalidated = true
                                grp.pinched = true
                                chords[cid] = grp
                            }
                            if let cid = contacts[idxB].chordID, var grp = chords[cid] {
                                grp.invalidated = true
                                grp.pinched = true
                                chords[cid] = grp
                            }
                            commands.append(.pinchBegin(at: cursor))
                        }
                    }
                } else {
                    pinchCandidate = PinchCandidate(
                        deviceID: deviceID,
                        idA: idA,
                        idB: idB,
                        anchorAX: ax,
                        anchorAY: ay,
                        anchorBX: bx,
                        anchorBY: by,
                        anchorDistMM: dist,
                        anchorMidX: midX,
                        anchorMidY: midY
                    )
                }
            } else if pinchCandidate?.deviceID == deviceID {
                pinchCandidate = nil
            }
        }

        // Evaluate two-finger hold-to-drag after pinch so spread-to-zoom wins when fingers separate first.
        if !isDragging && !isPinching && isEnabled && !isMutedForCalibration && twoFingerHoldDragEnabled && !physicalButtonDown {
            let activeIndices = contacts.indices.filter { idx in
                let c = contacts[idx]
                return c.deviceID == deviceID && c.seenInFrame && c.startZone.isActive
            }
            if activeIndices.count == 2 {
                let idx0 = activeIndices[0]
                let idx1 = activeIndices[1]
                let (idxA, idxB) = contacts[idx0].id < contacts[idx1].id ? (idx0, idx1) : (idx1, idx0)
                let cA = contacts[idxA]
                let cB = contacts[idxB]

                if var cand = twoFingerDragCandidate, cand.deviceID == deviceID, cand.idA == cA.id, cand.idB == cB.id {
                    if !cand.disqualified {
                        let disqualified = (timestamp - cand.startTime) > Self.twoFingerHoldArmTimeout
                            || cA.sawPhysicalButton || cB.sawPhysicalButton
                            || Double(cA.maxSurfaceMove) >= rej.scrollTriggerMove
                            || Double(cB.maxSurfaceMove) >= rej.scrollTriggerMove
                            || isPalmOversized(maxSize: cA.maxSize, maxMajor: cA.maxMajorAxis, config: rej)
                            || isPalmOversized(maxSize: cB.maxSize, maxMajor: cB.maxMajorAxis, config: rej)
                        if disqualified {
                            cand.disqualified = true
                            twoFingerDragCandidate = cand
                        } else if cA.touched && cB.touched {
                            let cdev = hypot(cursor.x - cand.startCursor.x, cursor.y - cand.startCursor.y)
                            if cdev >= rej.dragStartCursorThreshold {
                                isDragging = true
                                isDragLocked = false
                                dragDeviceID = deviceID
                                dragRequiredCount = 2
                                dragContactIDs = [cA.id, cB.id]
                                lastDragActivityTime = timestamp
                                lastLeftTapTime = 0
                                twoFingerDragCandidate = nil
                                pinchCandidate = nil

                                contacts[idxA].participatedInDrag = true
                                contacts[idxB].participatedInDrag = true
                                contacts[idxA].dragArmed = false
                                contacts[idxB].dragArmed = false
                                if let cid = contacts[idxA].chordID, var grp = chords[cid] {
                                    grp.invalidated = true
                                    grp.dragged = true
                                    chords[cid] = grp
                                }
                                if let cid = contacts[idxB].chordID, var grp = chords[cid] {
                                    grp.invalidated = true
                                    grp.dragged = true
                                    chords[cid] = grp
                                }

                                commands.append(.dragStart(origin: cand.startCursor, current: cursor))
                                events.append(TouchEventRecord(
                                    timestamp: timestamp,
                                    x: (cA.startX + cB.startX) * 0.5,
                                    y: (cA.startY + cB.startY) * 0.5,
                                    duration: timestamp - cand.startTime,
                                    surfaceMove: max(cA.maxSurfaceMove, cB.maxSurfaceMove),
                                    cursorMove: cdev,
                                    maxSize: max(cA.maxSize, cB.maxSize),
                                    maxMajorAxis: max(cA.maxMajorAxis, cB.maxMajorAxis),
                                    zone: .left,
                                    kind: .dragStart
                                ))
                            }
                        }
                    }
                } else if abs(cA.startTime - cB.startTime) <= Self.twoFingerHoldMatchWindow {
                    twoFingerDragCandidate = TwoFingerDragCandidate(
                        deviceID: deviceID,
                        idA: cA.id,
                        idB: cB.id,
                        startTime: min(cA.startTime, cB.startTime),
                        startCursor: cursor
                    )
                } else {
                    twoFingerDragCandidate = nil
                }
            } else if twoFingerDragCandidate?.deviceID == deviceID {
                twoFingerDragCandidate = nil
            }
        } else if twoFingerDragCandidate?.deviceID == deviceID {
            twoFingerDragCandidate = nil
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
            if isDragging && c.deviceID == dragDeviceID && dragContactIDs.contains(c.id) {
                let wasComplete = dragContactIDs.count >= dragRequiredCount
                dragContactIDs.remove(c.id)
                if let cid = c.chordID, var grp = chords[cid] {
                    grp.aliveCount -= 1
                    if grp.aliveCount <= 0 {
                        chords.removeValue(forKey: cid)
                    } else {
                        chords[cid] = grp
                    }
                }
                if !isDragLocked && wasComplete && dragContactIDs.count < dragRequiredCount {
                    dragLiftGeneration += 1
                    commands.append(.scheduleDragGraceCheck(generation: dragLiftGeneration, afterSeconds: rej.dragFlickerGrace))
                }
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
                    } else if grp.pinched {
                        events.append(makeEvent(timestamp, centerX, centerY, totalDur, grp.maxMove, cursorDev, grp.maxSize, grp.maxMajor, c.startZone, .rejected(.pinching)))
                    } else if grp.dragged {
                        events.append(makeEvent(timestamp, centerX, centerY, totalDur, grp.maxMove, cursorDev, grp.maxSize, grp.maxMajor, c.startZone, .rejected(.dragging)))
                    } else if grp.invalidated || totalDur >= rej.maxTapDuration {
                        let reason: RejectionReason = totalDur >= rej.maxTapDuration ? .longPress : .moved
                        events.append(makeEvent(timestamp, centerX, centerY, totalDur, grp.maxMove, cursorDev, grp.maxSize, grp.maxMajor, c.startZone, .rejected(reason)))
                    } else if action.isNone {
                        events.append(makeEvent(timestamp, centerX, centerY, totalDur, grp.maxMove, cursorDev, grp.maxSize, grp.maxMajor, c.startZone, .rejected(.unbound)))
                    } else if debounceHit {
                        events.append(makeEvent(timestamp, centerX, centerY, totalDur, grp.maxMove, cursorDev, grp.maxSize, grp.maxMajor, c.startZone, .rejected(.debounce)))
                    } else if action == .dragHold {
                        events.append(makeEvent(timestamp, centerX, centerY, totalDur, grp.maxMove, cursorDev, grp.maxSize, grp.maxMajor, c.startZone, .rejected(.tooShort)))
                    } else if action == .dragToggle {
                        lastLeftTapTime = 0
                        lastPostTime = timestamp
                        if isDragging {
                            isDragging = false
                            isDragLocked = false
                            dragDeviceID = nil
                            dragContactIDs.removeAll()
                            dragRequiredCount = 1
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
                            dragContactIDs.removeAll()
                            dragRequiredCount = 0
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
                    dragContactIDs.removeAll()
                    dragRequiredCount = 1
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
            } else if isDragging || c.participatedInDrag {
                reason = .dragging
            } else if lastDragEndTime > 0 && (timestamp - lastDragEndTime) < 0.10 {
                reason = .postDrag
            } else if isPinching || c.participatedInPinch || (lastPinchEndTime > 0 && (timestamp - lastPinchEndTime) < Self.postPinchCooldown) {
                reason = .pinching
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
                    isDragging: isDragging && c.deviceID == dragDeviceID && dragContactIDs.contains(c.id),
                    isPinching: isPinching && c.deviceID == pinchDeviceID && (c.id == pinchContactIDs?.0 || c.id == pinchContactIDs?.1)
                ))
            }
        }

        return EngineFrameOutput(commands: commands, events: events, liveTouches: snapshots)
    }

    private func endActivePinch(
        timestamp: Double,
        cursor: CGPoint,
        commands: inout [EngineCommand],
        events: inout [TouchEventRecord]
    ) {
        guard isPinching else { return }
        let dur = max(0, timestamp - pinchStartTime)
        let midX = pinchMidNormX
        let midY = pinchMidNormY
        let moveNorm = Float(pinchMaxDeltaMM / Self.surfaceHeightMM)
        isPinching = false
        pinchDeviceID = nil
        pinchContactIDs = nil
        pinchCandidate = nil
        pinchStartTime = 0
        pinchLastDistMM = 0
        pinchLastActivityTime = 0
        pinchMaxDeltaMM = 0
        lastPinchEndTime = timestamp
        lastScrollTime = timestamp
        lastLeftTapTime = 0
        commands.append(.pinchEnd(at: cursor))
        events.append(makeEvent(timestamp, midX, midY, dur, moveNorm, 0, 0, 0, .middle, .pinchZoom))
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
