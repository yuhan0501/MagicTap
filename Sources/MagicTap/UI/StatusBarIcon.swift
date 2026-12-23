import Cocoa
import CoreGraphics

enum StatusBarIconState: Hashable {
    case active
    case disconnected
    case disabled
    case dragging(locked: Bool)
    case needsPermission
}

enum StatusBarIcon {
    private static let iconSize = NSSize(width: 18, height: 18)

    @MainActor
    private static var cache: [StatusBarIconState: NSImage] = [:]

    @MainActor
    static func image(for state: StatusBarIconState) -> NSImage {
        if let cached = cache[state] {
            return cached
        }
        let image = NSImage(size: iconSize, flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.setAllowsAntialiasing(true)
            ctx.setShouldAntialias(true)
            draw(state: state, in: ctx)
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "MagicTap"
        cache[state] = image
        return image
    }

    private static func draw(state: StatusBarIconState, in ctx: CGContext) {
        switch state {
        case .active:
            drawActive(in: ctx)
        case .disconnected:
            drawDisconnected(in: ctx)
        case .disabled:
            drawDisabled(in: ctx)
        case .dragging(let locked):
            if locked {
                drawDraggingLocked(in: ctx)
            } else {
                drawDraggingHold(in: ctx)
            }
        case .needsPermission:
            drawNeedsPermission(in: ctx)
        }
    }

    private static func capsulePath(rect: CGRect, radius: CGFloat) -> CGPath {
        CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    }

    private static func fillColor(_ ctx: CGContext, alpha: CGFloat = 1.0) {
        ctx.setFillColor(CGColor(gray: 0.0, alpha: alpha))
    }

    private static func strokeColor(_ ctx: CGContext, alpha: CGFloat = 1.0) {
        ctx.setStrokeColor(CGColor(gray: 0.0, alpha: alpha))
    }

    private static func drawSplitLine(in ctx: CGContext, x: CGFloat, yStart: CGFloat, yEnd: CGFloat, width: CGFloat, alpha: CGFloat = 0.38, clear: Bool = false) {
        ctx.saveGState()
        if clear {
            ctx.setBlendMode(.clear)
        } else {
            strokeColor(ctx, alpha: alpha)
        }
        ctx.setLineWidth(width)
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: x, y: yStart))
        ctx.addLine(to: CGPoint(x: x, y: yEnd))
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func fillDot(in ctx: CGContext, center: CGPoint, radius: CGFloat, alpha: CGFloat = 1.0, clear: Bool = false) {
        ctx.saveGState()
        if clear {
            ctx.setBlendMode(.clear)
        } else {
            fillColor(ctx, alpha: alpha)
        }
        ctx.fillEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
        ctx.restoreGState()
    }

    private static func drawActive(in ctx: CGContext) {
        let body = CGRect(x: 5.2, y: 1.2, width: 9.8, height: 15.6)
        let path = capsulePath(rect: body, radius: 4.7)

        strokeColor(ctx, alpha: 1.0)
        ctx.setLineWidth(1.45)
        ctx.addPath(path)
        ctx.strokePath()

        drawSplitLine(in: ctx, x: 10.1, yStart: 9.8, yEnd: 15.9, width: 0.95, alpha: 0.38)
        fillDot(in: ctx, center: CGPoint(x: 7.8, y: 12.6), radius: 1.35, alpha: 1.0)

        let rippleCenter = CGPoint(x: 6.4, y: 13.0)
        let startAngle: CGFloat = 135.0 * .pi / 180.0
        let endAngle: CGFloat = 205.0 * .pi / 180.0

        ctx.setLineCap(.round)
        strokeColor(ctx, alpha: 0.85)
        ctx.setLineWidth(1.2)
        ctx.addArc(center: rippleCenter, radius: 3.0, startAngle: startAngle, endAngle: endAngle, clockwise: false)
        ctx.strokePath()

        strokeColor(ctx, alpha: 0.45)
        ctx.setLineWidth(1.1)
        ctx.addArc(center: rippleCenter, radius: 4.8, startAngle: startAngle, endAngle: endAngle, clockwise: false)
        ctx.strokePath()
    }

    private static func drawDisconnected(in ctx: CGContext) {
        let body = CGRect(x: 4.1, y: 1.2, width: 9.8, height: 15.6)
        let path = capsulePath(rect: body, radius: 4.7)

        strokeColor(ctx, alpha: 0.78)
        ctx.setLineWidth(1.45)
        ctx.addPath(path)
        ctx.strokePath()

        drawSplitLine(in: ctx, x: 9.0, yStart: 9.8, yEnd: 15.9, width: 0.95, alpha: 0.30)

        let ringRadius: CGFloat = 1.25
        let ringCenter = CGPoint(x: 6.7, y: 12.6)
        strokeColor(ctx, alpha: 0.65)
        ctx.setLineWidth(1.0)
        ctx.strokeEllipse(in: CGRect(
            x: ringCenter.x - ringRadius,
            y: ringCenter.y - ringRadius,
            width: ringRadius * 2,
            height: ringRadius * 2
        ))
    }

    private static func drawDisabled(in ctx: CGContext) {
        let body = CGRect(x: 4.1, y: 1.2, width: 9.8, height: 15.6)
        let path = capsulePath(rect: body, radius: 4.7)

        strokeColor(ctx, alpha: 0.90)
        ctx.setLineWidth(1.45)
        ctx.addPath(path)
        ctx.strokePath()

        drawSplitLine(in: ctx, x: 9.0, yStart: 9.8, yEnd: 15.9, width: 0.95, alpha: 0.30)

        ctx.saveGState()
        ctx.setBlendMode(.clear)
        ctx.setLineWidth(3.4)
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: 2.4, y: 2.4))
        ctx.addLine(to: CGPoint(x: 15.6, y: 15.6))
        ctx.strokePath()
        ctx.restoreGState()

        strokeColor(ctx, alpha: 1.0)
        ctx.setLineWidth(1.5)
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: 2.4, y: 2.4))
        ctx.addLine(to: CGPoint(x: 15.6, y: 15.6))
        ctx.strokePath()
    }

    private static func drawDraggingHold(in ctx: CGContext) {
        let body = CGRect(x: 4.1, y: 1.2, width: 9.8, height: 15.6)
        let path = capsulePath(rect: body, radius: 4.7)

        fillColor(ctx, alpha: 1.0)
        ctx.addPath(path)
        ctx.fillPath()

        drawSplitLine(in: ctx, x: 9.0, yStart: 9.8, yEnd: 15.6, width: 1.0, clear: true)
        fillDot(in: ctx, center: CGPoint(x: 6.8, y: 12.4), radius: 1.15, clear: true)
        fillDot(in: ctx, center: CGPoint(x: 11.2, y: 12.4), radius: 1.15, clear: true)
    }

    private static func drawDraggingLocked(in ctx: CGContext) {
        let body = CGRect(x: 2.8, y: 1.2, width: 9.4, height: 15.6)
        let path = capsulePath(rect: body, radius: 4.5)

        fillColor(ctx, alpha: 1.0)
        ctx.addPath(path)
        ctx.fillPath()

        fillDot(in: ctx, center: CGPoint(x: 5.5, y: 12.4), radius: 1.2, clear: true)

        // Clear knockout halo behind bottom-right padlock badge
        ctx.saveGState()
        ctx.setBlendMode(.clear)
        let haloRect = CGRect(x: 9.5, y: 0.6, width: 7.7, height: 6.2)
        ctx.addPath(capsulePath(rect: haloRect, radius: 1.8))
        ctx.fillPath()
        ctx.setLineWidth(3.2)
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: 11.8, y: 5.5))
        ctx.addLine(to: CGPoint(x: 11.8, y: 6.3))
        ctx.addArc(center: CGPoint(x: 13.5, y: 6.3), radius: 1.7, startAngle: .pi, endAngle: 0, clockwise: true)
        ctx.addLine(to: CGPoint(x: 15.2, y: 5.5))
        ctx.strokePath()
        ctx.restoreGState()

        // Padlock shackle
        strokeColor(ctx, alpha: 1.0)
        ctx.setLineWidth(1.25)
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: 11.8, y: 5.5))
        ctx.addLine(to: CGPoint(x: 11.8, y: 6.3))
        ctx.addArc(center: CGPoint(x: 13.5, y: 6.3), radius: 1.7, startAngle: .pi, endAngle: 0, clockwise: true)
        ctx.addLine(to: CGPoint(x: 15.2, y: 5.5))
        ctx.strokePath()

        // Padlock body
        fillColor(ctx, alpha: 1.0)
        let lockBody = CGRect(x: 10.6, y: 1.3, width: 5.8, height: 4.4)
        ctx.addPath(capsulePath(rect: lockBody, radius: 1.1))
        ctx.fillPath()
    }

    private static func drawNeedsPermission(in ctx: CGContext) {
        let body = CGRect(x: 2.8, y: 1.2, width: 9.4, height: 15.6)
        let path = capsulePath(rect: body, radius: 4.5)

        strokeColor(ctx, alpha: 0.90)
        ctx.setLineWidth(1.45)
        ctx.addPath(path)
        ctx.strokePath()

        let badgeCenter = CGPoint(x: 13.2, y: 4.6)

        // Knockout ring around warning badge
        fillDot(in: ctx, center: badgeCenter, radius: 4.8, clear: true)

        // Solid badge circle
        fillDot(in: ctx, center: badgeCenter, radius: 3.8, alpha: 1.0)

        // Knocked-out exclamation mark
        ctx.saveGState()
        ctx.setBlendMode(.clear)
        ctx.setLineWidth(1.3)
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: 13.2, y: 6.4))
        ctx.addLine(to: CGPoint(x: 13.2, y: 4.4))
        ctx.strokePath()
        ctx.restoreGState()

        fillDot(in: ctx, center: CGPoint(x: 13.2, y: 2.9), radius: 0.72, clear: true)
    }
}
