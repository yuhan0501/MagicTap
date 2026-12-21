import Cocoa

private final class NonActivatingOverlayPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

private final class DragCursorBadgeView: NSView {
    var isLocked: Bool = false {
        didSet {
            if oldValue != isLocked {
                needsDisplay = true
            }
        }
    }

    private let hotspot: NSPoint

    init(frame frameRect: NSRect, hotspot: NSPoint) {
        self.hotspot = hotspot
        super.init(frame: frameRect)
        wantsLayer = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isFlipped: Bool { false }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.clear.setFill()
        dirtyRect.fill()

        let accent = isLocked ? NSColor.systemPurple : NSColor.systemBlue
        let ringRadius: CGFloat = 12.5
        let ringRect = NSRect(
            x: hotspot.x - ringRadius,
            y: hotspot.y - ringRadius,
            width: ringRadius * 2,
            height: ringRadius * 2
        )

        // Soft outer halo and subtle tint around cursor hotspot
        let glowPath = NSBezierPath(ovalIn: ringRect)
        accent.withAlphaComponent(0.22).setStroke()
        glowPath.lineWidth = 5.0
        glowPath.stroke()

        accent.withAlphaComponent(0.08).setFill()
        glowPath.fill()

        accent.withAlphaComponent(0.92).setStroke()
        glowPath.lineWidth = 2.0
        glowPath.stroke()

        // Inner white highlight ring for contrast on dark and light backgrounds
        let innerRadius: CGFloat = 10.7
        let innerRect = NSRect(
            x: hotspot.x - innerRadius,
            y: hotspot.y - innerRadius,
            width: innerRadius * 2,
            height: innerRadius * 2
        )
        let innerPath = NSBezierPath(ovalIn: innerRect)
        NSColor.white.withAlphaComponent(0.55).setStroke()
        innerPath.lineWidth = 0.75
        innerPath.stroke()

        // Compact badge offset bottom-right of cursor tip so target remains unobstructed
        let badgeRect: NSRect
        if isLocked {
            badgeRect = NSRect(x: 30, y: 10, width: 38, height: 22)
        } else {
            badgeRect = NSRect(x: 32, y: 10, width: 22, height: 22)
        }

        let badgePath = NSBezierPath(roundedRect: badgeRect, xRadius: 11, yRadius: 11)
        NSColor(calibratedWhite: 0.11, alpha: isLocked ? 0.88 : 0.86).setFill()
        badgePath.fill()

        accent.withAlphaComponent(0.95).setStroke()
        badgePath.lineWidth = 1.3
        badgePath.stroke()

        if isLocked {
            drawSymbol(
                named: "hand.raised.fill",
                pointSize: 11,
                weight: .semibold,
                in: NSRect(x: 34, y: 13, width: 15, height: 16)
            )
            drawSymbol(
                named: "lock.fill",
                pointSize: 10,
                weight: .semibold,
                in: NSRect(x: 50, y: 13, width: 14, height: 16)
            )
        } else {
            drawSymbol(
                named: "hand.raised.fill",
                pointSize: 11.5,
                weight: .semibold,
                in: badgeRect.insetBy(dx: 3, dy: 3)
            )
        }
    }

    private func drawSymbol(named name: String, pointSize: CGFloat, weight: NSFont.Weight, in rect: NSRect) {
        let baseConfig = NSImage.SymbolConfiguration(pointSize: pointSize, weight: weight)
        let colorConfig = NSImage.SymbolConfiguration(paletteColors: [.white])
        guard let image = NSImage(systemSymbolName: name, accessibilityDescription: nil)?
            .withSymbolConfiguration(baseConfig.applying(colorConfig)) else {
            return
        }
        let imgSize = image.size
        guard imgSize.width > 0, imgSize.height > 0 else { return }
        let scale = min(rect.width / imgSize.width, rect.height / imgSize.height)
        let drawSize = NSSize(width: imgSize.width * scale, height: imgSize.height * scale)
        let drawOrigin = NSPoint(
            x: rect.midX - drawSize.width * 0.5,
            y: rect.midY - drawSize.height * 0.5
        )
        image.draw(in: NSRect(origin: drawOrigin, size: drawSize))
    }
}

@MainActor
final class DragCursorOverlay {
    private static let panelSize = NSSize(width: 72, height: 64)
    private static let hotspotOffset = NSPoint(x: 20, y: 44)

    private let panel: NonActivatingOverlayPanel
    private let badgeView: DragCursorBadgeView
    private var trackTimer: Timer?
    private var isVisible = false
    private var lastMousePoint: NSPoint = .zero

    init() {
        let frame = NSRect(origin: .zero, size: Self.panelSize)
        let panel = NonActivatingOverlayPanel(
            contentRect: frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.level = .screenSaver
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle, .stationary]
        panel.animationBehavior = .none

        let badgeView = DragCursorBadgeView(frame: frame, hotspot: Self.hotspotOffset)
        panel.contentView = badgeView

        self.panel = panel
        self.badgeView = badgeView
    }

    func show(locked: Bool) {
        badgeView.isLocked = locked
        updatePosition(force: true)
        if !isVisible {
            panel.orderFrontRegardless()
            isVisible = true
            let timer = Timer(timeInterval: 1.0 / 120.0, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.updatePosition(force: false)
                }
            }
            RunLoop.main.add(timer, forMode: .common)
            trackTimer = timer
        }
    }

    func hide() {
        trackTimer?.invalidate()
        trackTimer = nil
        if isVisible {
            panel.orderOut(nil)
            isVisible = false
        }
    }

    private func updatePosition(force: Bool) {
        let mouse = NSEvent.mouseLocation
        if !force && mouse == lastMousePoint {
            return
        }
        lastMousePoint = mouse
        panel.setFrameOrigin(NSPoint(x: mouse.x - Self.hotspotOffset.x, y: mouse.y - Self.hotspotOffset.y))
    }
}
