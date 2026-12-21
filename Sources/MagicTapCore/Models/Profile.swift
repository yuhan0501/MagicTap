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
        dragFlickerGrace: Double = 0.07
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
        case .shortcut(let s): return s.display
        }
    }
}

public struct TapProfile: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var name: String
    public var isBuiltIn: Bool
    public var appBundleIDs: [String]
    public var zones: ZoneGeometry
    public var rejection: RejectionConfig
    public var bindings: [GestureTrigger: GestureAction]

    public init(
        id: UUID = UUID(),
        name: String,
        isBuiltIn: Bool = false,
        appBundleIDs: [String] = [],
        zones: ZoneGeometry = .default,
        rejection: RejectionConfig = .default,
        bindings: [GestureTrigger: GestureAction] = Self.defaultBindings
    ) {
        self.id = id
        self.name = name
        self.isBuiltIn = isBuiltIn
        self.appBundleIDs = appBundleIDs
        self.zones = zones
        self.rejection = rejection
        self.bindings = bindings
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
        .threeFingerTap: .none
    ]

    public static let rightHandedDefaultID = UUID(uuidString: "10000000-0000-0000-0000-000000000001")!
    public static let leftHandedMirrorID   = UUID(uuidString: "10000000-0000-0000-0000-000000000002")!
    public static let threeZoneBrowserID   = UUID(uuidString: "10000000-0000-0000-0000-000000000003")!
    public static let strictPalmGuardID    = UUID(uuidString: "10000000-0000-0000-0000-000000000004")!

    public static var builtInPresets: [TapProfile] {
        [
            TapProfile(
                id: rightHandedDefaultID,
                name: "Right-Handed Default",
                isBuiltIn: true,
                zones: ZoneGeometry(minY: 0.38, edgeMargin: 0.06, splitX: 0.55, seamWidth: 0.06),
                rejection: .default,
                bindings: defaultBindings
            ),
            TapProfile(
                id: leftHandedMirrorID,
                name: "Left-Handed Mirror",
                isBuiltIn: true,
                zones: ZoneGeometry(minY: 0.38, edgeMargin: 0.06, splitX: 0.45, seamWidth: 0.06),
                rejection: .default,
                bindings: [
                    .leftTap: .rightClick,
                    .rightTap: .leftClick,
                    .middleTap: .none,
                    .leftTapHoldDrag: .dragHold,
                    .twoFingerTap: .dragToggle,
                    .threeFingerTap: .none
                ]
            ),
            TapProfile(
                id: threeZoneBrowserID,
                name: "Three-Zone Browser",
                isBuiltIn: true,
                zones: ZoneGeometry(
                    minY: 0.38,
                    edgeMargin: 0.06,
                    splitX: 0.55,
                    seamWidth: 0.04,
                    middleZoneEnabled: true,
                    middleZoneWidth: 0.18
                ),
                rejection: .default,
                bindings: [
                    .leftTap: .leftClick,
                    .rightTap: .rightClick,
                    .middleTap: .middleClick,
                    .leftTapHoldDrag: .dragHold,
                    .twoFingerTap: .shortcut(ShortcutBinding(keyCode: 13, modifiers: ShortcutBinding.flagCommand, display: "⌘W")),
                    .threeFingerTap: .none
                ]
            ),
            TapProfile(
                id: strictPalmGuardID,
                name: "Strict Palm Guard",
                isBuiltIn: true,
                zones: ZoneGeometry(minY: 0.48, edgeMargin: 0.09, splitX: 0.55, seamWidth: 0.06),
                rejection: RejectionConfig(
                    maxTapDuration: 0.22,
                    minTapDuration: 0.020,
                    maxSurfaceMove: 0.04,
                    scrollTriggerMove: 0.05,
                    scrollCooldown: 0.18,
                    maxTouchSize: 2.0,
                    minTouchSize: 0.30,
                    maxMajorAxis: 15.5,
                    maxCursorMove: 7.0,
                    blockSimultaneousLanding: true,
                    blockScrollCooldown: true
                ),
                bindings: defaultBindings
            )
        ]
    }
}
