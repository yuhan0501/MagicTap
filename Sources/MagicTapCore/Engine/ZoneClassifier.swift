import Foundation

public enum ZoneClassifier {
    public static func classify(
        x: Float,
        y: Float,
        geometry: ZoneGeometry,
        hasRightAction: Bool
    ) -> TouchZone {
        let xd = Double(x)
        let yd = Double(y)

        if yd < geometry.minY {
            return .rear
        }
        if xd < geometry.edgeMargin || xd > (1.0 - geometry.edgeMargin) {
            return .edge
        }

        if geometry.middleZoneEnabled {
            let halfMid = max(0.02, geometry.middleZoneWidth * 0.5)
            let halfSeam = max(0.0, geometry.seamWidth * 0.25)
            let midLeft = geometry.splitX - halfMid
            let midRight = geometry.splitX + halfMid

            if xd >= midLeft && xd <= midRight {
                return .middle
            }
            if xd < midLeft - halfSeam {
                return .left
            }
            if xd > midRight + halfSeam {
                return .right
            }
            return .seam
        }

        if !hasRightAction {
            return .left
        }

        let halfSeam = max(0.0, geometry.seamWidth * 0.5)
        if xd < geometry.splitX - halfSeam {
            return .left
        }
        if xd > geometry.splitX + halfSeam {
            return .right
        }
        return .seam
    }
}
