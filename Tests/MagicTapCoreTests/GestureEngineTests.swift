import CoreGraphics
@testable import MagicTapCore
import XCTest

final class GestureEngineTests: XCTestCase {
    private let devID: UInt64 = 42

    private func touch(
        _ id: Int32,
        x: Float,
        y: Float,
        size: Float = 1.1,
        major: Float = 10.5,
        state: Int32 = 4
    ) -> TouchSample {
        TouchSample(identifier: id, state: state, x: x, y: y, size: size, majorAxis: major)
    }

    func testRearPalmRejectedAndIsolatedFromFrontLeftTap() {
        let engine = GestureEngine(profile: TapProfile.builtInPresets[0])
        let cursor = CGPoint(x: 200, y: 200)

        // Rear palm lands at t=1.00 and drifts significantly (would trigger scroll cooldown if NOT isolated).
        _ = engine.processFrame(
            deviceID: devID,
            touches: [touch(1, x: 0.40, y: 0.18, size: 2.8, major: 22.0)],
            timestamp: 1.00,
            cursor: cursor,
            physicalButtonDown: false,
            physicalLeftDown: false,
            collectLiveSnapshots: false
        )
        _ = engine.processFrame(
            deviceID: devID,
            touches: [touch(1, x: 0.40, y: 0.30, size: 2.8, major: 22.0)],
            timestamp: 1.02,
            cursor: cursor,
            physicalButtonDown: false,
            physicalLeftDown: false,
            collectLiveSnapshots: false
        )

        // Simultaneously (within 20ms), index finger taps the front left zone.
        _ = engine.processFrame(
            deviceID: devID,
            touches: [touch(1, x: 0.40, y: 0.30, size: 2.8, major: 22.0), touch(2, x: 0.30, y: 0.72)],
            timestamp: 1.03,
            cursor: cursor,
            physicalButtonDown: false,
            physicalLeftDown: false,
            collectLiveSnapshots: false
        )
        _ = engine.processFrame(
            deviceID: devID,
            touches: [touch(1, x: 0.40, y: 0.30, size: 2.8, major: 22.0), touch(2, x: 0.30, y: 0.72, state: 5)],
            timestamp: 1.06,
            cursor: cursor,
            physicalButtonDown: false,
            physicalLeftDown: false,
            collectLiveSnapshots: false
        )
        let liftOut = engine.processFrame(
            deviceID: devID,
            touches: [touch(1, x: 0.40, y: 0.30, size: 2.8, major: 22.0)],
            timestamp: 1.10,
            cursor: cursor,
            physicalButtonDown: false,
            physicalLeftDown: false,
            collectLiveSnapshots: false
        )

        XCTAssertEqual(liftOut.commands, [.performAction(.leftClick, at: cursor)])

        // Lifting rear palm produces .rear rejection and no click.
        let rearLift = engine.processFrame(
            deviceID: devID,
            touches: [],
            timestamp: 1.12,
            cursor: cursor,
            physicalButtonDown: false,
            physicalLeftDown: false,
            collectLiveSnapshots: false
        )
        XCTAssertTrue(rearLift.commands.isEmpty)
        XCTAssertEqual(rearLift.events.first?.kind, .rejected(.rear))
    }

    func testRestingRightFingerDoesNotBlockLeftZoneTap() {
        let engine = GestureEngine(profile: TapProfile.builtInPresets[0])
        let cursor = CGPoint(x: 300, y: 300)

        // Middle finger rests quietly on right zone starting at t=1.00.
        _ = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.78, y: 0.70)], timestamp: 1.00, cursor: cursor, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.78, y: 0.70, state: 5)], timestamp: 1.50, cursor: cursor, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)

        // Index finger taps left zone cleanly while middle finger stays down.
        _ = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.78, y: 0.70, state: 5), touch(2, x: 0.28, y: 0.70)], timestamp: 1.80, cursor: cursor, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.78, y: 0.70, state: 5), touch(2, x: 0.28, y: 0.70, state: 5)], timestamp: 1.84, cursor: cursor, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        let tapLift = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.78, y: 0.70, state: 5)], timestamp: 1.88, cursor: cursor, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)

        XCTAssertEqual(tapLift.commands, [.performAction(.leftClick, at: cursor)])
    }

    func testMiddleZoneEnabledProducesMiddleClick() {
        let engine = GestureEngine(profile: TapProfile.builtInPresets[2]) // Three-Zone Browser
        let cursor = CGPoint(x: 100, y: 100)

        _ = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.55, y: 0.72)], timestamp: 2.00, cursor: cursor, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.55, y: 0.72, state: 5)], timestamp: 2.04, cursor: cursor, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        let lift = engine.processFrame(deviceID: devID, touches: [], timestamp: 2.09, cursor: cursor, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)

        XCTAssertEqual(lift.commands, [.performAction(.middleClick, at: cursor)])
    }

    func testTwoFingerChordFiresBoundShortcut() {
        let engine = GestureEngine(profile: TapProfile.builtInPresets[2]) // twoFingerTap -> Cmd+W
        let cursor = CGPoint(x: 100, y: 100)

        _ = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.28, y: 0.72)], timestamp: 3.00, cursor: cursor, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.28, y: 0.72, state: 5), touch(2, x: 0.80, y: 0.72)], timestamp: 3.02, cursor: cursor, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.28, y: 0.72, state: 5), touch(2, x: 0.80, y: 0.72, state: 5)], timestamp: 3.05, cursor: cursor, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        let midLift = engine.processFrame(deviceID: devID, touches: [touch(2, x: 0.80, y: 0.72, state: 5)], timestamp: 3.08, cursor: cursor, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        XCTAssertTrue(midLift.commands.isEmpty)

        let lastLift = engine.processFrame(deviceID: devID, touches: [], timestamp: 3.10, cursor: cursor, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        let expectedShortcut = ShortcutBinding(keyCode: 13, modifiers: ShortcutBinding.flagCommand, display: "⌘W")
        XCTAssertEqual(lastLift.commands, [.performAction(.shortcut(expectedShortcut), at: cursor)])
    }

    func testTapAndAHalfDragFlickerGraceAndTimeout() {
        let engine = GestureEngine(profile: TapProfile.builtInPresets[0])
        let p0 = CGPoint(x: 500, y: 500)
        let p1 = CGPoint(x: 506, y: 500)

        // First left tap
        _ = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.30, y: 0.70)], timestamp: 4.00, cursor: p0, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.30, y: 0.70, state: 5)], timestamp: 4.03, cursor: p0, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        let firstTap = engine.processFrame(deviceID: devID, touches: [], timestamp: 4.07, cursor: p0, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        XCTAssertEqual(firstTap.commands, [.performAction(.leftClick, at: p0)])

        // Second touch lands within 320ms and cursor moves >= 4px -> drag starts.
        _ = engine.processFrame(deviceID: devID, touches: [touch(2, x: 0.30, y: 0.70)], timestamp: 4.18, cursor: p0, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        let startOut = engine.processFrame(deviceID: devID, touches: [touch(2, x: 0.30, y: 0.70, state: 5)], timestamp: 4.22, cursor: p1, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        XCTAssertEqual(startOut.commands, [.dragStart(origin: p0, current: p1)])
        XCTAssertTrue(engine.dragging)
        XCTAssertFalse(engine.dragLocked)

        // Brief capacitive flicker lift -> schedules grace check instead of dropping immediately.
        let flickerOut = engine.processFrame(deviceID: devID, touches: [], timestamp: 4.40, cursor: p1, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        guard case .scheduleDragGraceCheck(let gen1, let delay)? = flickerOut.commands.first else {
            return XCTFail("Expected scheduleDragGraceCheck")
        }
        XCTAssertEqual(delay, 0.07, accuracy: 0.001)
        XCTAssertTrue(engine.dragging)

        // Finger reappears within 40ms -> seamless re-attach; old timer is ignored.
        _ = engine.processFrame(deviceID: devID, touches: [touch(3, x: 0.31, y: 0.70, state: 5)], timestamp: 4.44, cursor: p1, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        let staleTimeout = engine.handleDragGraceTimeout(generation: gen1, timestamp: 4.47, cursor: p1)
        XCTAssertTrue(staleTimeout.commands.isEmpty)
        XCTAssertTrue(engine.dragging)

        // Real lift -> grace timeout expires -> dragEnd emitted.
        let finalLift = engine.processFrame(deviceID: devID, touches: [], timestamp: 4.60, cursor: p1, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        guard case .scheduleDragGraceCheck(let gen2, _)? = finalLift.commands.first else {
            return XCTFail("Expected second scheduleDragGraceCheck")
        }
        let endOut = engine.handleDragGraceTimeout(generation: gen2, timestamp: 4.67, cursor: p1)
        XCTAssertEqual(endOut.commands, [.dragEnd(at: p1)])
        XCTAssertFalse(engine.dragging)
    }

    func testPhysicalLeftClickDuringDragCancelsWithoutMouseUp() {
        let engine = GestureEngine(profile: TapProfile.builtInPresets[0])
        let p0 = CGPoint(x: 100, y: 100)
        let p1 = CGPoint(x: 110, y: 100)

        _ = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.30, y: 0.70)], timestamp: 5.00, cursor: p0, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.30, y: 0.70, state: 5)], timestamp: 5.03, cursor: p0, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [], timestamp: 5.06, cursor: p0, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [touch(2, x: 0.30, y: 0.70)], timestamp: 5.15, cursor: p0, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [touch(2, x: 0.30, y: 0.70, state: 5)], timestamp: 5.19, cursor: p1, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        XCTAssertTrue(engine.dragging)

        let physCancel = engine.processFrame(deviceID: devID, touches: [touch(2, x: 0.30, y: 0.70, state: 5)], timestamp: 5.25, cursor: p1, physicalButtonDown: true, physicalLeftDown: true, collectLiveSnapshots: false)
        XCTAssertTrue(physCancel.commands.isEmpty)
        XCTAssertFalse(engine.dragging)
    }

    func testProfileJSONRoundTripAndGuidedCalibrator() throws {
        let original = TapProfile.builtInPresets[2]
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(TapProfile.self, from: data)
        XCTAssertEqual(decoded, original)

        let left = (0..<5).map { _ in CalibrationSample(x: 0.30, y: 0.70, size: 1.2, majorAxis: 11.0) }
        let right = (0..<5).map { _ in CalibrationSample(x: 0.80, y: 0.72, size: 1.3, majorAxis: 11.5) }
        let palm = (0..<4).map { _ in CalibrationSample(x: 0.50, y: 0.22, size: 3.1, majorAxis: 24.0) }
        let rec = GuidedCalibrator.computeRecommendation(left: left, right: right, palm: palm)

        XCTAssertEqual(rec.splitX, 0.55, accuracy: 0.01)
        XCTAssertGreaterThan(rec.minY, 0.25)
        XCTAssertLessThan(rec.minY, 0.65)
        XCTAssertGreaterThan(rec.maxTouchSize, 1.8)
        XCTAssertLessThan(rec.maxTouchSize, 3.1)
        XCTAssertGreaterThan(rec.maxMajorAxis, 14.0)
        XCTAssertLessThan(rec.maxMajorAxis, 24.0)
    }

    func testResetContactsUsesProvidedCursorAndDragWatchdogReleasesStuckDrag() {
        let engine = GestureEngine(profile: TapProfile.builtInPresets[0])
        let p0 = CGPoint(x: 400, y: 300)
        let p1 = CGPoint(x: 412, y: 300)
        let p2 = CGPoint(x: 450, y: 320)

        // Start drag via tap-and-a-half.
        _ = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.30, y: 0.70)], timestamp: 10.00, cursor: p0, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.30, y: 0.70, state: 5)], timestamp: 10.03, cursor: p0, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [], timestamp: 10.06, cursor: p0, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [touch(2, x: 0.30, y: 0.70)], timestamp: 10.15, cursor: p0, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [touch(2, x: 0.30, y: 0.70, state: 5)], timestamp: 10.19, cursor: p1, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        XCTAssertTrue(engine.dragging)

        // Watchdog should ignore < 1.5s inactivity, then release at >= 1.5s with provided cursor.
        XCTAssertTrue(engine.checkDragWatchdog(timestamp: 11.20, cursor: p2).commands.isEmpty)
        let watchdogOut = engine.checkDragWatchdog(timestamp: 11.80, cursor: p2)
        XCTAssertEqual(watchdogOut.commands, [.dragEnd(at: p2)])
        XCTAssertFalse(engine.dragging)

        // Start drag again and verify resetContacts(cursor:) releases at p2, NOT .zero.
        _ = engine.processFrame(deviceID: devID, touches: [touch(3, x: 0.30, y: 0.70)], timestamp: 12.00, cursor: p0, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [touch(3, x: 0.30, y: 0.70, state: 5)], timestamp: 12.03, cursor: p0, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [], timestamp: 12.06, cursor: p0, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [touch(4, x: 0.30, y: 0.70)], timestamp: 12.15, cursor: p0, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [touch(4, x: 0.30, y: 0.70, state: 5)], timestamp: 12.19, cursor: p1, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        XCTAssertTrue(engine.dragging)

        let resetCmds = engine.resetContacts(cursor: p2)
        XCTAssertEqual(resetCmds, [.dragEnd(at: p2)])
        XCTAssertFalse(engine.dragging)
    }

    func testTwoFingerTapDragLockStartRearIgnoredAndSingleTapRelease() {
        let engine = GestureEngine(profile: TapProfile.builtInPresets[0])
        let p0 = CGPoint(x: 200, y: 200)
        let p1 = CGPoint(x: 340, y: 260)

        // 1. Two-finger simultaneous tap starts locked drag.
        _ = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.28, y: 0.72)], timestamp: 20.00, cursor: p0, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.28, y: 0.72, state: 5), touch(2, x: 0.78, y: 0.72)], timestamp: 20.02, cursor: p0, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.28, y: 0.72, state: 5), touch(2, x: 0.78, y: 0.72, state: 5)], timestamp: 20.06, cursor: p0, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        let midLift = engine.processFrame(deviceID: devID, touches: [touch(2, x: 0.78, y: 0.72, state: 5)], timestamp: 20.08, cursor: p0, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        XCTAssertTrue(midLift.commands.isEmpty)
        let startOut = engine.processFrame(deviceID: devID, touches: [], timestamp: 20.10, cursor: p0, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        XCTAssertEqual(startOut.commands, [.dragStart(origin: p0, current: p0)])
        XCTAssertEqual(startOut.events.first?.kind, .dragStart)
        XCTAssertTrue(engine.dragging)
        XCTAssertTrue(engine.dragLocked)

        // 2. Watchdog must NOT drop a locked drag after 3.0s without touches.
        XCTAssertTrue(engine.checkDragWatchdog(timestamp: 23.10, cursor: p1).commands.isEmpty)
        XCTAssertTrue(engine.dragging)

        // 3. Rear palm brush during locked drag is rejected with .dragging and keeps drag locked.
        _ = engine.processFrame(deviceID: devID, touches: [touch(3, x: 0.45, y: 0.20, size: 2.8, major: 22.0)], timestamp: 23.20, cursor: p1, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [touch(3, x: 0.45, y: 0.20, size: 2.8, major: 22.0, state: 5)], timestamp: 23.24, cursor: p1, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        let rearOut = engine.processFrame(deviceID: devID, touches: [], timestamp: 23.28, cursor: p1, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        XCTAssertTrue(rearOut.commands.isEmpty)
        XCTAssertEqual(rearOut.events.first?.kind, .rejected(.dragging))
        XCTAssertTrue(engine.dragging)

        // 4. Clean single-finger active-zone tap releases locked drag without emitting an extra click.
        _ = engine.processFrame(deviceID: devID, touches: [touch(4, x: 0.30, y: 0.70)], timestamp: 23.40, cursor: p1, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [touch(4, x: 0.30, y: 0.70, state: 5)], timestamp: 23.43, cursor: p1, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        let releaseOut = engine.processFrame(deviceID: devID, touches: [], timestamp: 23.46, cursor: p1, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        XCTAssertEqual(releaseOut.commands, [.dragEnd(at: p1)])
        XCTAssertEqual(releaseOut.events.first?.kind, .dragEnd)
        XCTAssertFalse(engine.dragging)
        XCTAssertFalse(engine.dragLocked)

        // 5. Second two-finger tap toggles locked drag off cleanly.
        _ = engine.processFrame(deviceID: devID, touches: [touch(5, x: 0.28, y: 0.72)], timestamp: 24.00, cursor: p1, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [touch(5, x: 0.28, y: 0.72, state: 5), touch(6, x: 0.78, y: 0.72)], timestamp: 24.02, cursor: p1, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [touch(5, x: 0.28, y: 0.72, state: 5), touch(6, x: 0.78, y: 0.72, state: 5)], timestamp: 24.06, cursor: p1, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        let startOut2 = engine.processFrame(deviceID: devID, touches: [], timestamp: 24.10, cursor: p1, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        XCTAssertEqual(startOut2.commands, [.dragStart(origin: p1, current: p1)])
        XCTAssertTrue(engine.dragging)

        _ = engine.processFrame(deviceID: devID, touches: [touch(7, x: 0.28, y: 0.72)], timestamp: 24.30, cursor: p1, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [touch(7, x: 0.28, y: 0.72, state: 5), touch(8, x: 0.78, y: 0.72)], timestamp: 24.32, cursor: p1, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [touch(7, x: 0.28, y: 0.72, state: 5), touch(8, x: 0.78, y: 0.72, state: 5)], timestamp: 24.36, cursor: p1, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        let endOut2 = engine.processFrame(deviceID: devID, touches: [], timestamp: 24.40, cursor: p1, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        XCTAssertEqual(endOut2.commands, [.dragEnd(at: p1)])
        XCTAssertEqual(endOut2.events.first?.kind, .dragEnd)
        XCTAssertFalse(engine.dragging)
        XCTAssertFalse(engine.dragLocked)
    }

    func testRestingFingerThatMovedEarlierDoesNotBlockSubsequentLeftTap() {
        let engine = GestureEngine(profile: TapProfile.builtInPresets[0])
        let cursor = CGPoint(x: 320, y: 320)

        // Part A: Right finger lands, drifts 0.08 (>= 0.06 scroll trigger), then stays stationary (<= 0.002 noise).
        _ = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.78, y: 0.66)], timestamp: 30.00, cursor: cursor, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.78, y: 0.74, state: 5)], timestamp: 30.05, cursor: cursor, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.78, y: 0.742, state: 5)], timestamp: 30.18, cursor: cursor, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)

        // After > 150ms cooldown, clean left tap must succeed even though the right finger never lifted.
        _ = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.78, y: 0.741, state: 5), touch(2, x: 0.28, y: 0.70)], timestamp: 30.26, cursor: cursor, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.78, y: 0.742, state: 5), touch(2, x: 0.28, y: 0.70, state: 5)], timestamp: 30.30, cursor: cursor, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        let allowedLift = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.78, y: 0.741, state: 5)], timestamp: 30.35, cursor: cursor, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        XCTAssertEqual(allowedLift.commands, [.performAction(.leftClick, at: cursor)])

        // Part B: Same resting right finger resumes active sliding -> concurrent left tap IS rejected as .scrolling.
        _ = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.78, y: 0.78, state: 5), touch(3, x: 0.28, y: 0.70)], timestamp: 31.00, cursor: cursor, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        _ = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.78, y: 0.82, state: 5), touch(3, x: 0.28, y: 0.70, state: 5)], timestamp: 31.06, cursor: cursor, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        let blockedLift = engine.processFrame(deviceID: devID, touches: [touch(1, x: 0.78, y: 0.86, state: 5)], timestamp: 31.12, cursor: cursor, physicalButtonDown: false, physicalLeftDown: false, collectLiveSnapshots: false)
        XCTAssertTrue(blockedLift.commands.isEmpty)
        XCTAssertEqual(blockedLift.events.first?.kind, .rejected(.scrolling))
    }
}
