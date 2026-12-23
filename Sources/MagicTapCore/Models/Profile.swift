import Foundation

public struct ZoneGeometry: Codable, Equatable, Sendable {
    public var minY: Double
    public var edgeMargin: Double
    public var splitX: Double
    public var seamWidth: Double
    public var middleZoneEnabled: Bool
    public var middleZoneWidth: Double

    public init(
        minY: Double = 0.38,
        edgeMargin: Double = 0.06,
        splitX: Double = 0.55,
        seamWidth: Double = 0.06,
        middleZoneEnabled: Bool = false,
        middleZoneWidth: Double = 0.18
    ) {
        self.minY = minY
        self.edgeMargin = edgeMargin
        self.splitX = splitX
        self.seamWidth = seamWidth
        self.middleZoneEnabled = middleZoneEnabled
        self.middleZoneWidth = middleZoneWidth
    }

    public static let `default` = ZoneGeometry()
}

public struct RejectionConfig: Codable, Equatable, Sendable {
    public var maxTapDuration: Double
    public var minTapDuration: Double
    public var maxSurfaceMove: Double
    public var scrollTriggerMove: Double
    public var scrollCooldown: Double
    public var maxTouchSize: Double
    public var minTouchSize: Double
    public var maxMajorAxis: Double
    public var maxCursorMove: Double
    public var blockSimultaneousLanding: Bool
    public var blockScrollCooldown: Bool
    public var doubleTapWindow: Double
    public var dragStartCursorThreshold: Double
    public var dragFlickerGrace: Double
    public var pinchSensitivity: Double

    enum CodingKeys: String, CodingKey {
        case maxTapDuration
        case minTapDuration
        case maxSurfaceMove
        case scrollTriggerMove
        case scrollCooldown
        case maxTouchSize
        case minTouchSize
        case maxMajorAxis
        case maxCursorMove
        case blockSimultaneousLanding
        case blockScrollCooldown
        case doubleTapWindow
        case dragStartCursorThreshold
        case dragFlickerGrace
        case pinchSensitivity
    }

    public init(
        maxTapDuration: Double = 0.25,
        minTapDuration: Double = 0.015,
        maxSurfaceMove: Double = 0.05,
        scrollTriggerMove: Double = 0.06,
        scrollCooldown: Double = 0.15,
        maxTouchSize: Double = 2.4,
        minTouchSize: Double = 0.25,
        maxMajorAxis: Double = 18.0,
        maxCursorMove: Double = 10.0,
        blockSimultaneousLanding: Bool = true,
        blockScrollCooldown: Bool = true,
        doubleTapWindow: Double = 0.32,
        dragStartCursorThreshold: Double = 4.0,
        dragFlickerGrace: Double = 0.07,
        pinchSensitivity: Double = 1.0
    ) {
        self.maxTapDuration = maxTapDuration
        self.minTapDuration = minTapDuration
        self.maxSurfaceMove = maxSurfaceMove
        self.scrollTriggerMove = scrollTriggerMove
        self.scrollCooldown = scrollCooldown
        self.maxTouchSize = maxTouchSize
        self.minTouchSize = minTouchSize
        self.maxMajorAxis = maxMajorAxis
        self.maxCursorMove = maxCursorMove
        self.blockSimultaneousLanding = blockSimultaneousLanding
        self.blockScrollCooldown = blockScrollCooldown
        self.doubleTapWindow = doubleTapWindow
        self.dragStartCursorThreshold = dragStartCursorThreshold
        self.dragFlickerGrace = dragFlickerGrace
        self.pinchSensitivity = pinchSensitivity
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = RejectionConfig.default
        self.maxTapDuration = try c.decodeIfPresent(Double.self, forKey: .maxTapDuration) ?? d.maxTapDuration
        self.minTapDuration = try c.decodeIfPresent(Double.self, forKey: .minTapDuration) ?? d.minTapDuration
        self.maxSurfaceMove = try c.decodeIfPresent(Double.self, forKey: .maxSurfaceMove) ?? d.maxSurfaceMove
        self.scrollTriggerMove = try c.decodeIfPresent(Double.self, forKey: .scrollTriggerMove) ?? d.scrollTriggerMove
        self.scrollCooldown = try c.decodeIfPresent(Double.self, forKey: .scrollCooldown) ?? d.scrollCooldown
        self.maxTouchSize = try c.decodeIfPresent(Double.self, forKey: .maxTouchSize) ?? d.maxTouchSize
        self.minTouchSize = try c.decodeIfPresent(Double.self, forKey: .minTouchSize) ?? d.minTouchSize
        self.maxMajorAxis = try c.decodeIfPresent(Double.self, forKey: .maxMajorAxis) ?? d.maxMajorAxis
        self.maxCursorMove = try c.decodeIfPresent(Double.self, forKey: .maxCursorMove) ?? d.maxCursorMove
        self.blockSimultaneousLanding = try c.decodeIfPresent(Bool.self, forKey: .blockSimultaneousLanding) ?? d.blockSimultaneousLanding
        self.blockScrollCooldown = try c.decodeIfPresent(Bool.self, forKey: .blockScrollCooldown) ?? d.blockScrollCooldown
        self.doubleTapWindow = try c.decodeIfPresent(Double.self, forKey: .doubleTapWindow) ?? d.doubleTapWindow
        self.dragStartCursorThreshold = try c.decodeIfPresent(Double.self, forKey: .dragStartCursorThreshold) ?? d.dragStartCursorThreshold
        self.dragFlickerGrace = try c.decodeIfPresent(Double.self, forKey: .dragFlickerGrace) ?? d.dragFlickerGrace
        self.pinchSensitivity = try c.decodeIfPresent(Double.self, forKey: .pinchSensitivity) ?? d.pinchSensitivity
    }

    public static let `default` = RejectionConfig()

    public var isMaxSizeLimited: Bool { maxTouchSize < 4.95 }
    public var isMaxMajorLimited: Bool { maxMajorAxis < 34.5 }
}

public enum GestureTrigger: String, CaseIterable, Codable, Identifiable, Sendable {
    case leftTap
    case rightTap
    case middleTap
    case leftTapHoldDrag
    case twoFingerTap
    case threeFingerTap
    case twoFingerPinch

    public var id: String { rawValue }
}

public struct ShortcutBinding: Codable, Equatable, Hashable, Sendable {
    public var keyCode: UInt16
    /// Raw CGEventFlags bits (e.g. maskCommand = 0x100000, maskShift = 0x20000, maskAlternate = 0x80000, maskControl = 0x40000).
    public var modifiers: UInt64
    public var display: String

    public init(keyCode: UInt16, modifiers: UInt64, display: String) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.display = display
    }

    public static let flagCommand: UInt64 = 0x0010_0000
    public static let flagShift: UInt64   = 0x0002_0000
    public static let flagOption: UInt64  = 0x0008_0000
    public static let flagControl: UInt64 = 0x0004_0000

    public static let presets: [ShortcutBinding] = [
        ShortcutBinding(keyCode: 33,  modifiers: flagCommand, display: "⌘["),
        ShortcutBinding(keyCode: 30,  modifiers: flagCommand, display: "⌘]"),
        ShortcutBinding(keyCode: 13,  modifiers: flagCommand, display: "⌘W"),
        ShortcutBinding(keyCode: 17,  modifiers: flagCommand, display: "⌘T"),
        ShortcutBinding(keyCode: 8,   modifiers: flagCommand, display: "⌘C"),
        ShortcutBinding(keyCode: 9,   modifiers: flagCommand, display: "⌘V"),
        ShortcutBinding(keyCode: 126, modifiers: flagControl, display: "⌃↑"),
        ShortcutBinding(keyCode: 49,  modifiers: flagCommand, display: "⌘Space")
    ]
}

public enum GestureAction: Codable, Equatable, Hashable, Sendable {
    case none
    case leftClick
    case rightClick
    case middleClick
    case doubleClick
    case dragHold
    case dragToggle
    case pinchZoom
    case shortcut(ShortcutBinding)

    public var isNone: Bool {
        if case .none = self { return true }
        return false
    }

    public var shortLabel: String {
        switch self {
        case .none: return "Disabled"
        case .leftClick: return "Left Click"
        case .rightClick: return "Right Click"
        case .middleClick: return "Middle Click"
        case .doubleClick: return "Double Click"
        case .dragHold: return "Drag Hold"
        case .dragToggle: return "Toggle Drag"
        case .pinchZoom: return "Pinch to Zoom"
        case .shortcut(let s): return s.display
        }
    }
}

public struct TapProfile: Codable, Equatable, Sendable {
    public var zones: ZoneGeometry
    public var rejection: RejectionConfig
    public var bindings: [GestureTrigger: GestureAction]

    enum CodingKeys: String, CodingKey {
        case zones
        case rejection
        case bindings
    }

    public init(
        zones: ZoneGeometry = .default,
        rejection: RejectionConfig = .default,
        bindings: [GestureTrigger: GestureAction] = Self.defaultBindings
    ) {
        self.zones = zones
        self.rejection = rejection
        self.bindings = bindings
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.zones = try c.decodeIfPresent(ZoneGeometry.self, forKey: .zones) ?? .default
        self.rejection = try c.decodeIfPresent(RejectionConfig.self, forKey: .rejection) ?? .default
        var decodedBindings = try c.decodeIfPresent([GestureTrigger: GestureAction].self, forKey: .bindings) ?? Self.defaultBindings
        if !decodedBindings.keys.contains(.twoFingerPinch) {
            decodedBindings[.twoFingerPinch] = .pinchZoom
        }
        self.bindings = decodedBindings
    }

    public func action(for trigger: GestureTrigger) -> GestureAction {
        bindings[trigger] ?? .none
    }

    public static let defaultBindings: [GestureTrigger: GestureAction] = [
        .leftTap: .leftClick,
        .rightTap: .rightClick,
        .middleTap: .none,
        .leftTapHoldDrag: .dragHold,
        .twoFingerTap: .dragToggle,
        .threeFingerTap: .none,
        .twoFingerPinch: .pinchZoom
    ]

    public static let `default` = TapProfile()
}
