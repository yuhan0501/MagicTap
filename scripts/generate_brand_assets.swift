// Original pure CoreGraphics vector brand renderer for MagicTap.
// Generates MagicTap.iconset/ (16..1024 @1x/@2x) and docs/logo.png (512x512).
import Cocoa
import CoreGraphics
import Foundation

private func makeRoundedRect(_ rect: CGRect, radius: CGFloat) -> CGPath {
    CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

private func renderIcon(size: Int) -> Data? {
    let s = CGFloat(size)
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil,
        width: size,
        height: size,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return nil }

    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)

    // 1. Deep-space obsidian → midnight-indigo squircle backdrop
    let pad = s * 0.06
    let bgRect = CGRect(x: pad, y: pad, width: s - pad * 2, height: s - pad * 2)
    let bgPath = makeRoundedRect(bgRect, radius: bgRect.width * 0.228)

    ctx.saveGState()
    ctx.setShadow(
        offset: CGSize(width: 0, height: -s * 0.018),
        blur: s * 0.045,
        color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.42)
    )
    ctx.addPath(bgPath)
    ctx.setFillColor(CGColor(red: 0.05, green: 0.06, blue: 0.12, alpha: 1.0))
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(bgPath)
    ctx.clip()

    if let bgGrad = CGGradient(
        colorsSpace: colorSpace,
        colors: [
            CGColor(red: 0.04, green: 0.05, blue: 0.11, alpha: 1.0),
            CGColor(red: 0.07, green: 0.10, blue: 0.22, alpha: 1.0),
            CGColor(red: 0.10, green: 0.14, blue: 0.30, alpha: 1.0)
        ] as CFArray,
        locations: [0.0, 0.55, 1.0]
    ) {
        ctx.drawLinearGradient(
            bgGrad,
            start: CGPoint(x: bgRect.minX, y: bgRect.maxY),
            end: CGPoint(x: bgRect.maxX, y: bgRect.minY),
            options: []
        )
    }

    // Subtle cosmic ambient glow behind the mouse
    if let ambient = CGGradient(
        colorsSpace: colorSpace,
        colors: [
            CGColor(red: 0.14, green: 0.56, blue: 0.92, alpha: 0.30),
            CGColor(red: 0.10, green: 0.72, blue: 0.66, alpha: 0.10),
            CGColor(red: 0.0, green: 0.0, blue: 0.0, alpha: 0.0)
        ] as CFArray,
        locations: [0.0, 0.45, 1.0]
    ) {
        let glowCenter = CGPoint(x: s * 0.46, y: s * 0.56)
        ctx.drawRadialGradient(
            ambient,
            startCenter: glowCenter,
            startRadius: 0,
            endCenter: glowCenter,
            endRadius: s * 0.48,
            options: []
        )
    }

    // 2. Stylized top-down Magic Mouse capsule silhouette
    let mouseW = s * 0.405
    let mouseH = s * 0.720
    let mouseRect = CGRect(
        x: (s - mouseW) * 0.5,
        y: (s - mouseH) * 0.5,
        width: mouseW,
        height: mouseH
    )
    let mousePath = makeRoundedRect(mouseRect, radius: mouseW * 0.44)

    // Mouse drop shadow inside backdrop
    ctx.saveGState()
    ctx.setShadow(
        offset: CGSize(width: 0, height: -s * 0.020),
        blur: s * 0.055,
        color: CGColor(red: 0.0, green: 0.0, blue: 0.0, alpha: 0.65)
    )
    ctx.addPath(mousePath)
    ctx.setFillColor(CGColor(red: 0.08, green: 0.10, blue: 0.18, alpha: 1.0))
    ctx.fillPath()
    ctx.restoreGState()

    // Smoked-glass mouse body
    ctx.saveGState()
    ctx.addPath(mousePath)
    ctx.clip()

    if let bodyGrad = CGGradient(
        colorsSpace: colorSpace,
        colors: [
            CGColor(red: 0.16, green: 0.20, blue: 0.30, alpha: 1.0),
            CGColor(red: 0.09, green: 0.11, blue: 0.19, alpha: 1.0),
            CGColor(red: 0.05, green: 0.06, blue: 0.12, alpha: 1.0)
        ] as CFArray,
        locations: [0.0, 0.52, 1.0]
    ) {
        ctx.drawLinearGradient(
            bodyGrad,
            start: CGPoint(x: mouseRect.minX, y: mouseRect.maxY),
            end: CGPoint(x: mouseRect.maxX, y: mouseRect.minY),
            options: []
        )
    }

    // Active zone split Y and X
    let rearCutY = mouseRect.minY + mouseRect.height * 0.34
    let splitX = mouseRect.minX + mouseRect.width * 0.53
    let seamHalf = mouseRect.width * 0.018

    // Left luminous cyan-blue zone
    let leftRect = CGRect(
        x: mouseRect.minX,
        y: rearCutY,
        width: (splitX - seamHalf) - mouseRect.minX,
        height: mouseRect.maxY - rearCutY
    )
    if let leftGrad = CGGradient(
        colorsSpace: colorSpace,
        colors: [
            CGColor(red: 0.18, green: 0.72, blue: 1.0, alpha: 0.50),
            CGColor(red: 0.10, green: 0.44, blue: 0.96, alpha: 0.22)
        ] as CFArray,
        locations: [0.0, 1.0]
    ) {
        ctx.saveGState()
        ctx.clip(to: leftRect)
        ctx.drawLinearGradient(
            leftGrad,
            start: CGPoint(x: leftRect.midX, y: leftRect.maxY),
            end: CGPoint(x: leftRect.midX, y: leftRect.minY),
            options: []
        )
        ctx.restoreGState()
    }

    // Right luminous emerald-teal zone
    let rightRect = CGRect(
        x: splitX + seamHalf,
        y: rearCutY,
        width: mouseRect.maxX - (splitX + seamHalf),
        height: mouseRect.maxY - rearCutY
    )
    if let rightGrad = CGGradient(
        colorsSpace: colorSpace,
        colors: [
            CGColor(red: 0.14, green: 0.88, blue: 0.70, alpha: 0.40),
            CGColor(red: 0.06, green: 0.56, blue: 0.48, alpha: 0.16)
        ] as CFArray,
        locations: [0.0, 1.0]
    ) {
        ctx.saveGState()
        ctx.clip(to: rightRect)
        ctx.drawLinearGradient(
            rightGrad,
            start: CGPoint(x: rightRect.midX, y: rightRect.maxY),
            end: CGPoint(x: rightRect.midX, y: rightRect.minY),
            options: []
        )
        ctx.restoreGState()
    }

    // Dimmed warm-red rear palm deadzone arc
    let rearRect = CGRect(
        x: mouseRect.minX,
        y: mouseRect.minY,
        width: mouseRect.width,
        height: rearCutY - mouseRect.minY
    )
    if let rearGrad = CGGradient(
        colorsSpace: colorSpace,
        colors: [
            CGColor(red: 0.90, green: 0.28, blue: 0.30, alpha: 0.22),
            CGColor(red: 0.36, green: 0.08, blue: 0.12, alpha: 0.10)
        ] as CFArray,
        locations: [0.0, 1.0]
    ) {
        ctx.saveGState()
        ctx.clip(to: rearRect)
        ctx.drawLinearGradient(
            rearGrad,
            start: CGPoint(x: rearRect.midX, y: rearRect.maxY),
            end: CGPoint(x: rearRect.midX, y: rearRect.minY),
            options: []
        )
        ctx.restoreGState()
    }

    // Subtle arched divider between active surface and rear deadzone
    let archPath = CGMutablePath()
    archPath.move(to: CGPoint(x: mouseRect.minX, y: rearCutY - s * 0.012))
    archPath.addQuadCurve(
        to: CGPoint(x: mouseRect.maxX, y: rearCutY - s * 0.012),
        control: CGPoint(x: mouseRect.midX, y: rearCutY + s * 0.022)
    )
    ctx.setStrokeColor(CGColor(red: 1.0, green: 0.42, blue: 0.42, alpha: 0.45))
    ctx.setLineWidth(max(1.0, s * 0.008))
    ctx.addPath(archPath)
    ctx.strokePath()

    // Vertical split hairline between left and right zones
    ctx.setStrokeColor(CGColor(red: 0.85, green: 0.95, blue: 1.0, alpha: 0.38))
    ctx.setLineWidth(max(1.0, s * 0.007))
    ctx.move(to: CGPoint(x: splitX, y: rearCutY + s * 0.025))
    ctx.addLine(to: CGPoint(x: splitX, y: mouseRect.maxY - s * 0.028))
    ctx.strokePath()

    // Subtle glass specular sweep across top of mouse
    let specRect = CGRect(
        x: mouseRect.minX + mouseW * 0.12,
        y: mouseRect.maxY - mouseH * 0.24,
        width: mouseW * 0.76,
        height: mouseH * 0.20
    )
    let specPath = CGPath(ellipseIn: specRect, transform: nil)
    ctx.saveGState()
    ctx.addPath(specPath)
    ctx.clip()
    if let specGrad = CGGradient(
        colorsSpace: colorSpace,
        colors: [
            CGColor(red: 1, green: 1, blue: 1, alpha: 0.22),
            CGColor(red: 1, green: 1, blue: 1, alpha: 0.0)
        ] as CFArray,
        locations: [0.0, 1.0]
    ) {
        ctx.drawLinearGradient(
            specGrad,
            start: CGPoint(x: specRect.midX, y: specRect.maxY),
            end: CGPoint(x: specRect.midX, y: specRect.minY),
            options: []
        )
    }
    ctx.restoreGState()

    // 3. Concentric glowing tap-ripple rings in upper-left fingertip zone
    let tapCenter = CGPoint(x: mouseRect.minX + mouseW * 0.31, y: mouseRect.minY + mouseH * 0.68)
    let ringRadii: [CGFloat] = [s * 0.055, s * 0.105, s * 0.160]
    let ringAlphas: [CGFloat] = [0.85, 0.50, 0.24]
    for (r, a) in zip(ringRadii, ringAlphas) {
        let rr = CGRect(x: tapCenter.x - r, y: tapCenter.y - r, width: r * 2, height: r * 2)
        ctx.setStrokeColor(CGColor(red: 0.68, green: 0.94, blue: 1.0, alpha: a))
        ctx.setLineWidth(max(1.0, s * 0.011))
        ctx.strokeEllipse(in: rr)
    }

    // Luminous fingertip dot
    let dotGlowR = s * 0.052
    if let dotGlow = CGGradient(
        colorsSpace: colorSpace,
        colors: [
            CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.95),
            CGColor(red: 0.45, green: 0.92, blue: 1.0, alpha: 0.55),
            CGColor(red: 0.20, green: 0.72, blue: 1.0, alpha: 0.0)
        ] as CFArray,
        locations: [0.0, 0.45, 1.0]
    ) {
        ctx.drawRadialGradient(
            dotGlow,
            startCenter: tapCenter,
            startRadius: 0,
            endCenter: tapCenter,
            endRadius: dotGlowR,
            options: []
        )
    }
    let coreR = s * 0.022
    ctx.setFillColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0))
    ctx.fillEllipse(in: CGRect(x: tapCenter.x - coreR, y: tapCenter.y - coreR, width: coreR * 2, height: coreR * 2))

    ctx.restoreGState() // end mouse clip

    // Crisp silver outer contour around the mouse silhouette
    ctx.addPath(mousePath)
    ctx.setStrokeColor(CGColor(red: 0.80, green: 0.90, blue: 1.0, alpha: 0.52))
    ctx.setLineWidth(max(1.0, s * 0.011))
    ctx.strokePath()

    // Specular edge rim on the rounded squircle backdrop
    ctx.restoreGState() // end squircle clip
    let rimInset = max(0.75, s * 0.005)
    let rimPath = makeRoundedRect(bgRect.insetBy(dx: rimInset, dy: rimInset), radius: bgRect.width * 0.228 - rimInset)
    ctx.addPath(rimPath)
    ctx.setStrokeColor(CGColor(red: 0.65, green: 0.80, blue: 1.0, alpha: 0.24))
    ctx.setLineWidth(max(0.75, s * 0.009))
    ctx.strokePath()

    guard let cgImage = ctx.makeImage() else { return nil }
    let rep = NSBitmapImageRep(cgImage: cgImage)
    return rep.representation(using: .png, properties: [:])
}

let fm = FileManager.default
let iconset = "MagicTap.iconset"
try? fm.removeItem(atPath: iconset)
try fm.createDirectory(atPath: iconset, withIntermediateDirectories: true)
try fm.createDirectory(atPath: "docs", withIntermediateDirectories: true)

let baseSizes = [16, 32, 128, 256, 512]
for sz in baseSizes {
    if let data1x = renderIcon(size: sz) {
        try data1x.write(to: URL(fileURLWithPath: "\(iconset)/icon_\(sz)x\(sz).png"))
    }
    if let data2x = renderIcon(size: sz * 2) {
        try data2x.write(to: URL(fileURLWithPath: "\(iconset)/icon_\(sz)x\(sz)@2x.png"))
        if sz * 2 == 512 {
            try data2x.write(to: URL(fileURLWithPath: "docs/logo.png"))
        }
    }
}
print("Generated \(iconset) and docs/logo.png")
