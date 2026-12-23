import MagicTapCore
import SwiftUI

struct InteractiveSurfaceView: View {
    @ObservedObject var state: AppState

    private enum DragHandle {
        case rearMinY
        case splitX
        case leftEdge
        case rightEdge
    }

    @State private var activeHandle: DragHandle?

    var body: some View {
        HStack(spacing: 0) {
            // Left: Interactive Magic Mouse canvas + legend
            VStack(spacing: 12) {
                HStack {
                    Text(L("surface.title", "Interactive Touch Surface"))
                        .font(.system(size: 15, weight: .semibold))
                    Spacer()
                    Toggle(L("surface.heatmap", "Heatmap"), isOn: $state.showHeatmap)
                        .toggleStyle(.checkbox)
                        .controlSize(.small)
                    Button(L("surface.clearheat", "Clear")) {
                        state.clearHeatmap()
                    }
                    .controlSize(.small)
                }

                Text(L("surface.subtitle", "Drag the red rear line, vertical divider, or side edges directly on the mouse."))
                    .font(.system(size: 11.5))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                GeometryReader { geo in
                    let surfRect = surfaceRect(in: geo.size)
                    Canvas { ctx, size in
                        drawSurface(ctx: &ctx, size: size, rect: surfRect)
                    }
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                handleDrag(location: value.location, rect: surfRect)
                            }
                            .onEnded { _ in
                                activeHandle = nil
                            }
                    )
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                legendRow
            }
            .padding(18)
            .frame(maxWidth: .infinity)

            Divider()

            // Right: Precision sliders & toggles
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(L("surface.tuning", "Precision Tuning"))
                        .font(.system(size: 14, weight: .semibold))

                    sliderRow(
                        title: L("param.minY", "Rear Deadzone (minY)"),
                        valueText: String(format: "%.2f", state.profile.zones.minY),
                        value: Binding(
                            get: { state.profile.zones.minY },
                            set: { v in state.updateZones { $0.minY = v } }
                        ),
                        range: 0.0...0.75
                    )

                    sliderRow(
                        title: L("param.splitX", "Zone Split (splitX)"),
                        valueText: String(format: "%.2f", state.profile.zones.splitX),
                        value: Binding(
                            get: { state.profile.zones.splitX },
                            set: { v in state.updateZones { $0.splitX = v } }
                        ),
                        range: 0.30...0.70
                    )

                    sliderRow(
                        title: L("param.seam", "Center Seam Width"),
                        valueText: String(format: "%.2f", state.profile.zones.seamWidth),
                        value: Binding(
                            get: { state.profile.zones.seamWidth },
                            set: { v in state.updateZones { $0.seamWidth = v } }
                        ),
                        range: 0.0...0.16
                    )

                    sliderRow(
                        title: L("param.edge", "Side Edge Margin"),
                        valueText: String(format: "%.2f", state.profile.zones.edgeMargin),
                        value: Binding(
                            get: { state.profile.zones.edgeMargin },
                            set: { v in state.updateZones { $0.edgeMargin = v } }
                        ),
                        range: 0.0...0.20
                    )

                    Toggle(L("param.middleEnable", "Enable Middle Click Zone"), isOn: Binding(
                        get: { state.profile.zones.middleZoneEnabled },
                        set: { v in state.updateZones { $0.middleZoneEnabled = v } }
                    ))
                    .controlSize(.small)

                    if state.profile.zones.middleZoneEnabled {
                        sliderRow(
                            title: L("param.middleWidth", "Middle Zone Width"),
                            valueText: String(format: "%.2f", state.profile.zones.middleZoneWidth),
                            value: Binding(
                                get: { state.profile.zones.middleZoneWidth },
                                set: { v in state.updateZones { $0.middleZoneWidth = v } }
                            ),
                            range: 0.08...0.34
                        )
                    }

                    Divider()

                    sliderRow(
                        title: L("param.maxTap", "Max Tap Duration"),
                        valueText: String(format: "%.2f s", state.profile.rejection.maxTapDuration),
                        value: Binding(
                            get: { state.profile.rejection.maxTapDuration },
                            set: { v in state.updateRejection { $0.maxTapDuration = v } }
                        ),
                        range: 0.12...0.45
                    )

                    sliderRow(
                        title: L("param.maxSize", "Max Contact Size"),
                        valueText: state.profile.rejection.isMaxSizeLimited
                            ? String(format: "%.2f", state.profile.rejection.maxTouchSize)
                            : L("param.unlimited", "Unlimited"),
                        value: Binding(
                            get: { state.profile.rejection.maxTouchSize },
                            set: { v in state.updateRejection { $0.maxTouchSize = v } }
                        ),
                        range: 1.0...5.0
                    )

                    sliderRow(
                        title: L("param.maxMajor", "Max Ellipse Major Axis"),
                        valueText: state.profile.rejection.isMaxMajorLimited
                            ? String(format: "%.1f mm", state.profile.rejection.maxMajorAxis)
                            : L("param.unlimited", "Unlimited"),
                        value: Binding(
                            get: { state.profile.rejection.maxMajorAxis },
                            set: { v in state.updateRejection { $0.maxMajorAxis = v } }
                        ),
                        range: 10.0...35.0
                    )

                    sliderRow(
                        title: L("param.maxCursor", "Max Cursor Travel"),
                        valueText: String(format: "%.0f px", state.profile.rejection.maxCursorMove),
                        value: Binding(
                            get: { state.profile.rejection.maxCursorMove },
                            set: { v in state.updateRejection { $0.maxCursorMove = v } }
                        ),
                        range: 3.0...30.0
                    )

                    Toggle(L("param.simul", "Block simultaneous landing (<60ms)"), isOn: Binding(
                        get: { state.profile.rejection.blockSimultaneousLanding },
                        set: { v in state.updateRejection { $0.blockSimultaneousLanding = v } }
                    ))
                    .controlSize(.small)

                    Toggle(L("param.scroll", "Block scroll & 150ms cooldown"), isOn: Binding(
                        get: { state.profile.rejection.blockScrollCooldown },
                        set: { v in state.updateRejection { $0.blockScrollCooldown = v } }
                    ))
                    .controlSize(.small)

                    sliderRow(
                        title: L("param.pinchSensitivity", "Pinch Zoom Sensitivity"),
                        valueText: String(format: "%.1fx", state.profile.rejection.pinchSensitivity),
                        value: Binding(
                            get: { state.profile.rejection.pinchSensitivity },
                            set: { v in state.updateRejection { $0.pinchSensitivity = v } }
                        ),
                        range: 0.4...2.5
                    )

                    HStack {
                        Spacer()
                        Button(L("surface.reset", "Reset Defaults")) {
                            state.resetDefaultGeometry()
                        }
                    }
                    .padding(.top, 4)
                }
                .padding(16)
            }
            .frame(width: 280)
        }
    }

    private func sliderRow(
        title: String,
        valueText: String,
        value: Binding<Double>,
        range: ClosedRange<Double>
    ) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(title).font(.system(size: 11.5, weight: .medium))
                Spacer()
                Text(valueText)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.secondary)
            }
            Slider(value: value, in: range)
                .controlSize(.small)
        }
    }

    private var legendRow: some View {
        HStack(spacing: 12) {
            legendDot(.blue, L("zone.left", "Left"))
            if state.profile.zones.middleZoneEnabled {
                legendDot(.teal, L("zone.middle", "Middle"))
            }
            legendDot(.green, L("zone.right", "Right"))
            legendDot(.purple, L("legend.drag", "Drag"))
            legendDot(.cyan, L("legend.pinch", "Pinch"))
            legendDot(.orange, L("legend.rest", "Resting"))
            legendDot(.red, L("legend.blocked", "Blocked"))
        }
        .font(.system(size: 10.5))
    }

    private func legendDot(_ color: Color, _ label: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(label).foregroundColor(.secondary)
        }
    }

    private func surfaceRect(in size: CGSize) -> CGRect {
        let maxH = max(120, size.height - 46)
        let maxW = max(80, size.width - 50)
        // Magic Mouse physical ratio is ~57mm x 113mm
        let aspect: CGFloat = 57.0 / 113.0
        var h = maxH
        var w = h * aspect
        if w > maxW {
            w = maxW
            h = w / aspect
        }
        return CGRect(
            x: (size.width - w) * 0.5,
            y: (size.height - h) * 0.5,
            width: w,
            height: h
        )
    }

    private func handleDrag(location: CGPoint, rect: CGRect) {
        let zones = state.profile.zones
        let nx = Double((location.x - rect.minX) / rect.width)
        let ny = Double(1.0 - (location.y - rect.minY) / rect.height) // Canvas y=0 is top

        if activeHandle == nil {
            let distMinY = abs(ny - zones.minY)
            let distSplit = abs(nx - zones.splitX)
            let distLeft = abs(nx - zones.edgeMargin)
            let distRight = abs(nx - (1.0 - zones.edgeMargin))

            let best = min(distMinY, distSplit, distLeft, distRight)
            if best > 0.14 { return }
            if best == distMinY { activeHandle = .rearMinY }
            else if best == distSplit { activeHandle = .splitX }
            else if best == distLeft { activeHandle = .leftEdge }
            else { activeHandle = .rightEdge }
        }

        switch activeHandle {
        case .rearMinY:
            state.updateZones { $0.minY = min(0.75, max(0.0, ny)) }
        case .splitX:
            state.updateZones { $0.splitX = min(0.70, max(0.30, nx)) }
        case .leftEdge:
            state.updateZones { $0.edgeMargin = min(0.20, max(0.0, nx)) }
        case .rightEdge:
            state.updateZones { $0.edgeMargin = min(0.20, max(0.0, 1.0 - nx)) }
        case nil:
            break
        }
    }

    private func drawSurface(ctx: inout GraphicsContext, size: CGSize, rect: CGRect) {
        let zones = state.profile.zones
        let hasRight = !state.profile.action(for: .rightTap).isNone

        // Top / bottom orientation captions
        let frontLabel = Text(L("surface.front", "Front / Fingertips ↑"))
            .font(.system(size: 10.5, weight: .medium))
            .foregroundColor(.secondary)
        let backLabel = Text(L("surface.rear", "Rear / Palm ↓"))
            .font(.system(size: 10.5, weight: .medium))
            .foregroundColor(.secondary)
        ctx.draw(frontLabel, at: CGPoint(x: rect.midX, y: max(10, rect.minY - 12)))
        ctx.draw(backLabel, at: CGPoint(x: rect.midX, y: min(size.height - 10, rect.maxY + 12)))

        let radius = rect.width * 0.36
        let capsule = Path(roundedRect: rect, cornerRadius: radius)

        // Base smoked-glass surface
        ctx.fill(capsule, with: .color(Color(nsColor: .controlBackgroundColor)))

        ctx.drawLayer { layer in
            layer.clip(to: capsule)

            // Normalized y=0 is bottom (rear), y=1 is top (front).
            let minYY = rect.maxY - rect.height * CGFloat(zones.minY)
            let activeH = minYY - rect.minY
            let leftEdgeX = rect.minX + rect.width * CGFloat(zones.edgeMargin)
            let rightEdgeX = rect.maxX - rect.width * CGFloat(zones.edgeMargin)

            // Edge deadzones
            if zones.edgeMargin > 0.001 && activeH > 0 {
                layer.fill(
                    Path(CGRect(x: rect.minX, y: rect.minY, width: leftEdgeX - rect.minX, height: activeH)),
                    with: .color(Color.gray.opacity(0.20))
                )
                layer.fill(
                    Path(CGRect(x: rightEdgeX, y: rect.minY, width: rect.maxX - rightEdgeX, height: activeH)),
                    with: .color(Color.gray.opacity(0.20))
                )
            }

            // Active zones
            if activeH > 0 && rightEdgeX > leftEdgeX {
                if zones.middleZoneEnabled {
                    let halfMid = CGFloat(zones.middleZoneWidth * 0.5)
                    let halfSeam = CGFloat(zones.seamWidth * 0.25)
                    let midL = max(leftEdgeX, rect.minX + rect.width * (CGFloat(zones.splitX) - halfMid))
                    let midR = min(rightEdgeX, rect.minX + rect.width * (CGFloat(zones.splitX) + halfMid))
                    let leftEnd = max(leftEdgeX, midL - rect.width * halfSeam)
                    let rightStart = min(rightEdgeX, midR + rect.width * halfSeam)

                    if leftEnd > leftEdgeX {
                        let r = CGRect(x: leftEdgeX, y: rect.minY, width: leftEnd - leftEdgeX, height: activeH)
                        layer.fill(Path(r), with: .color(Color.blue.opacity(0.18)))
                        layer.draw(Text(L("zone.left", "L")).font(.system(size: 12, weight: .semibold)).foregroundColor(.blue), at: CGPoint(x: r.midX, y: r.midY))
                    }
                    if midR > midL {
                        let r = CGRect(x: midL, y: rect.minY, width: midR - midL, height: activeH)
                        layer.fill(Path(r), with: .color(Color.teal.opacity(0.22)))
                        layer.draw(Text(L("zone.middle", "M")).font(.system(size: 11, weight: .semibold)).foregroundColor(.teal), at: CGPoint(x: r.midX, y: r.midY))
                    }
                    if rightEdgeX > rightStart {
                        let r = CGRect(x: rightStart, y: rect.minY, width: rightEdgeX - rightStart, height: activeH)
                        layer.fill(Path(r), with: .color(Color.green.opacity(0.18)))
                        layer.draw(Text(L("zone.right", "R")).font(.system(size: 12, weight: .semibold)).foregroundColor(.green), at: CGPoint(x: r.midX, y: r.midY))
                    }
                } else if !hasRight {
                    let r = CGRect(x: leftEdgeX, y: rect.minY, width: rightEdgeX - leftEdgeX, height: activeH)
                    layer.fill(Path(r), with: .color(Color.blue.opacity(0.18)))
                    layer.draw(Text(L("zone.left", "Left")).font(.system(size: 13, weight: .semibold)).foregroundColor(.blue), at: CGPoint(x: r.midX, y: r.midY))
                } else {
                    let halfSeam = CGFloat(zones.seamWidth * 0.5)
                    let seamL = max(leftEdgeX, rect.minX + rect.width * (CGFloat(zones.splitX) - halfSeam))
                    let seamR = min(rightEdgeX, rect.minX + rect.width * (CGFloat(zones.splitX) + halfSeam))

                    if seamL > leftEdgeX {
                        let r = CGRect(x: leftEdgeX, y: rect.minY, width: seamL - leftEdgeX, height: activeH)
                        layer.fill(Path(r), with: .color(Color.blue.opacity(0.18)))
                        layer.draw(Text(L("zone.left", "Left")).font(.system(size: 12, weight: .semibold)).foregroundColor(.blue), at: CGPoint(x: r.midX, y: r.midY))
                    }
                    if seamR > seamL {
                        let r = CGRect(x: seamL, y: rect.minY, width: seamR - seamL, height: activeH)
                        layer.fill(Path(r), with: .color(Color.gray.opacity(0.24)))
                    }
                    if rightEdgeX > seamR {
                        let r = CGRect(x: seamR, y: rect.minY, width: rightEdgeX - seamR, height: activeH)
                        layer.fill(Path(r), with: .color(Color.green.opacity(0.18)))
                        layer.draw(Text(L("zone.right", "Right")).font(.system(size: 12, weight: .semibold)).foregroundColor(.green), at: CGPoint(x: r.midX, y: r.midY))
                    }
                }
            }

            // Rear / palm deadzone
            if zones.minY > 0.001 {
                let rearRect = CGRect(x: rect.minX, y: minYY, width: rect.width, height: rect.maxY - minYY)
                layer.fill(Path(rearRect), with: .color(Color.red.opacity(0.20)))
                var div = Path()
                div.move(to: CGPoint(x: rect.minX, y: minYY))
                div.addLine(to: CGPoint(x: rect.maxX, y: minYY))
                layer.stroke(div, with: .color(.red.opacity(0.9)), style: StrokeStyle(lineWidth: 2, dash: [6, 4]))

                if rearRect.height > 24 {
                    let rearText = String(format: L("surface.rearzone", "Rear Deadzone (y < %.2f)"), zones.minY)
                    layer.draw(
                        Text(rearText).font(.system(size: 10.5, weight: .medium)).foregroundColor(.red),
                        at: CGPoint(x: rearRect.midX, y: rearRect.midY)
                    )
                }
            }

            // Draggable split reference line
            if (hasRight || zones.middleZoneEnabled) && activeH > 0 {
                let sx = rect.minX + rect.width * CGFloat(zones.splitX)
                var sl = Path()
                sl.move(to: CGPoint(x: sx, y: rect.minY))
                sl.addLine(to: CGPoint(x: sx, y: minYY))
                layer.stroke(sl, with: .color(.primary.opacity(0.45)), style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
            }

            // Heatmap overlay
            if state.showHeatmap {
                for sample in state.heatmapSamples {
                    let px = rect.minX + rect.width * CGFloat(sample.x)
                    let py = rect.maxY - rect.height * CGFloat(sample.y)
                    let color: Color = sample.accepted ? Color.cyan : Color.red
                    let r: CGFloat = 14
                    let grad = Gradient(colors: [color.opacity(0.22), color.opacity(0.0)])
                    layer.fill(
                        Path(ellipseIn: CGRect(x: px - r, y: py - r, width: r * 2, height: r * 2)),
                        with: .radialGradient(grad, center: CGPoint(x: px, y: py), startRadius: 0, endRadius: r)
                    )
                }
            }
        }

        // Outer capsule contour
        ctx.stroke(capsule, with: .color(Color(nsColor: .separatorColor)), lineWidth: 1.8)

        // Handle pill indicators
        let minYY = rect.maxY - rect.height * CGFloat(zones.minY)
        ctx.fill(
            Path(roundedRect: CGRect(x: rect.midX - 18, y: minYY - 3, width: 36, height: 6), cornerRadius: 3),
            with: .color(.red.opacity(0.9))
        )
        if hasRight || zones.middleZoneEnabled {
            let sx = rect.minX + rect.width * CGFloat(zones.splitX)
            let midY = rect.minY + (minYY - rect.minY) * 0.5
            ctx.fill(
                Path(roundedRect: CGRect(x: sx - 3, y: midY - 16, width: 6, height: 32), cornerRadius: 3),
                with: .color(.primary.opacity(0.55))
            )
        }

        // Live active touch ellipses
        let mmScale = rect.width / 57.0
        for touch in state.liveTouches {
            let cx = rect.minX + rect.width * CGFloat(touch.x)
            let cy = rect.maxY - rect.height * CGFloat(touch.y)
            let rx = max(6.0, min(rect.width * 0.35, CGFloat(touch.majorAxis) * mmScale * 0.5))
            let ry = max(5.0, min(rect.height * 0.35, CGFloat(touch.minorAxis) * mmScale * 0.5))

            let color: Color
            if touch.isDragging { color = .purple }
            else if touch.isPinching { color = .cyan }
            else if !touch.zone.isActive || touch.isPalmBlocked { color = .red }
            else if touch.isResting { color = .orange }
            else if touch.zone == .middle { color = .teal }
            else if touch.zone == .right { color = .green }
            else { color = .blue }

            ctx.drawLayer { layer in
                layer.translateBy(x: cx, y: cy)
                layer.rotate(by: .radians(Double(-touch.angle)))
                let ell = Path(ellipseIn: CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2))
                layer.fill(ell, with: .color(color.opacity(0.60)))
                layer.stroke(ell, with: .color(color), lineWidth: 1.8)
            }

            let tag = touch.isDragging ? " [DRAG]" : (touch.isPinching ? " [PINCH]" : "")
            let readout = String(format: "y=%.2f s=%.1f m=%.1f%@", touch.y, touch.size, touch.majorAxis, tag)
            let label = Text(readout).font(.system(size: 9.5, design: .monospaced))
            let lx = min(size.width - 70, max(70, cx + 10))
            let ly = max(14, min(size.height - 14, cy - 12))
            ctx.draw(label, at: CGPoint(x: lx, y: ly))
        }
    }
}
