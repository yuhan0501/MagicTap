import Foundation

public enum TouchZone: String, Codable, CaseIterable, Sendable {
    case left
    case middle
    case right
    case rear
    case edge
    case seam

    public var isActive: Bool {
        switch self {
        case .left, .middle, .right: return true
        case .rear, .edge, .seam: return false
        }
    }
}

public enum RejectionReason: String, CaseIterable, Codable, Sendable {
    case disabled = "off"
    case rear = "rear"
    case edge = "edge"
    case seam = "seam"
    case physicalButton = "button"
    case hover = "hover"
    case tooShort = "too-short"
    case longPress = "long"
    case moved = "moved"
    case palmSize = "palm-size"
    case tooLight = "too-light"
    case cursorMoved = "cursor-moved"
    case scrolling = "scrolling"
    case simultaneousLanding = "simul-land"
    case debounce = "debounce"
    case dragging = "dragging"
    case postDrag = "post-drag"
    case pinching = "pinching"
    case unbound = "unbound"
}

public struct TouchSample: Equatable, Sendable {
    public var identifier: Int32
    public var state: Int32
    public var x: Float
    public var y: Float
    public var size: Float
    public var majorAxis: Float
    public var minorAxis: Float
    public var angle: Float

    public init(
        identifier: Int32,
        state: Int32,
        x: Float,
        y: Float,
        size: Float,
        majorAxis: Float,
        minorAxis: Float = 8.0,
        angle: Float = 0.0
    ) {
        self.identifier = identifier
        self.state = state
        self.x = x
        self.y = y
        self.size = size
        self.majorAxis = majorAxis
        self.minorAxis = minorAxis
        self.angle = angle
    }
}

public struct LiveTouchSnapshot: Identifiable, Equatable, Sendable {
    public var id: Int32
    public var x: Float
    public var y: Float
    public var size: Float
    public var majorAxis: Float
    public var minorAxis: Float
    public var angle: Float
    public var state: Int32
    public var duration: Double
    public var zone: TouchZone
    public var isPalmBlocked: Bool
    public var isResting: Bool
    public var isDragging: Bool
    public var isPinching: Bool

    public init(
        id: Int32,
        x: Float,
        y: Float,
        size: Float,
        majorAxis: Float,
        minorAxis: Float,
        angle: Float,
        state: Int32,
        duration: Double,
        zone: TouchZone,
        isPalmBlocked: Bool,
        isResting: Bool,
        isDragging: Bool,
        isPinching: Bool = false
    ) {
        self.id = id
        self.x = x
        self.y = y
        self.size = size
        self.majorAxis = majorAxis
        self.minorAxis = minorAxis
        self.angle = angle
        self.state = state
        self.duration = duration
        self.zone = zone
        self.isPalmBlocked = isPalmBlocked
        self.isResting = isResting
        self.isDragging = isDragging
        self.isPinching = isPinching
    }
}

public enum TouchEventKind: Equatable, Sendable {
    case action(GestureTrigger, GestureAction)
    case dragStart
    case dragEnd
    case pinchZoom
    case rejected(RejectionReason)

    public var isAccepted: Bool {
        switch self {
        case .action, .dragStart, .dragEnd, .pinchZoom: return true
        case .rejected: return false
        }
    }

    public var categoryKey: String {
        switch self {
        case .action(let trigger, _): return trigger.rawValue
        case .dragStart: return "drag-start"
        case .dragEnd: return "drag-end"
        case .pinchZoom: return "pinch-zoom"
        case .rejected(let reason): return reason.rawValue
        }
    }
}

public struct TouchEventRecord: Identifiable, Equatable, Sendable {
    public var id: UUID
    public var timestamp: Double
    public var x: Float
    public var y: Float
    public var duration: Double
    public var surfaceMove: Float
    public var cursorMove: Double
    public var maxSize: Float
    public var maxMajorAxis: Float
    public var zone: TouchZone
    public var kind: TouchEventKind

    public init(
        id: UUID = UUID(),
        timestamp: Double,
        x: Float,
        y: Float,
        duration: Double,
        surfaceMove: Float,
        cursorMove: Double,
        maxSize: Float,
        maxMajorAxis: Float,
        zone: TouchZone,
        kind: TouchEventKind
    ) {
        self.id = id
        self.timestamp = timestamp
        self.x = x
        self.y = y
        self.duration = duration
        self.surfaceMove = surfaceMove
        self.cursorMove = cursorMove
        self.maxSize = maxSize
        self.maxMajorAxis = maxMajorAxis
        self.zone = zone
        self.kind = kind
    }
}

public struct HeatmapSample: Identifiable, Equatable, Sendable {
    public var id: UUID
    public var x: Float
    public var y: Float
    public var accepted: Bool

    public init(id: UUID = UUID(), x: Float, y: Float, accepted: Bool) {
        self.id = id
        self.x = x
        self.y = y
        self.accepted = accepted
    }
}

public struct RejectionStat: Identifiable, Equatable, Sendable {
    public var id: String { reason }
    public var reason: String
    public var count: Int
    public var isAccepted: Bool

    public init(reason: String, count: Int, isAccepted: Bool) {
        self.reason = reason
        self.count = count
        self.isAccepted = isAccepted
    }
}
