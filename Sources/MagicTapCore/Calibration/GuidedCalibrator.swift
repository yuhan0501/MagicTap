import Foundation

public enum CalibrationStage: Int, CaseIterable, Sendable {
    case leftTaps = 0
    case rightTaps = 1
    case palmBrushes = 2
    case summary = 3

    public var requiredSamples: Int {
        switch self {
        case .leftTaps: return 5
        case .rightTaps: return 5
        case .palmBrushes: return 4
        case .summary: return 0
        }
    }
}

public struct CalibrationSample: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var size: Double
    public var majorAxis: Double

    public init(x: Double, y: Double, size: Double, majorAxis: Double) {
        self.x = x
        self.y = y
        self.size = size
        self.majorAxis = majorAxis
    }
}

public struct CalibrationRecommendation: Equatable, Sendable {
    public var minY: Double
    public var splitX: Double
    public var seamWidth: Double
    public var maxTouchSize: Double
    public var maxMajorAxis: Double

    public init(minY: Double, splitX: Double, seamWidth: Double, maxTouchSize: Double, maxMajorAxis: Double) {
        self.minY = minY
        self.splitX = splitX
        self.seamWidth = seamWidth
        self.maxTouchSize = maxTouchSize
        self.maxMajorAxis = maxMajorAxis
    }
}

public final class GuidedCalibrator {
    public private(set) var stage: CalibrationStage = .leftTaps
    public private(set) var leftSamples: [CalibrationSample] = []
    public private(set) var rightSamples: [CalibrationSample] = []
    public private(set) var palmSamples: [CalibrationSample] = []
    public private(set) var recommendation: CalibrationRecommendation?

    public init() {}

    public func reset() {
        stage = .leftTaps
        leftSamples.removeAll()
        rightSamples.removeAll()
        palmSamples.removeAll()
        recommendation = nil
    }

    public var currentCount: Int {
        switch stage {
        case .leftTaps: return leftSamples.count
        case .rightTaps: return rightSamples.count
        case .palmBrushes: return palmSamples.count
        case .summary: return 0
        }
    }

    @discardableResult
    public func ingest(_ event: TouchEventRecord) -> Bool {
        guard stage != .summary else { return false }
        // Ignore ultra-short glitches.
        if case .rejected(.tooShort) = event.kind { return false }
        if case .rejected(.hover) = event.kind { return false }

        let sample = CalibrationSample(
            x: Double(event.x),
            y: Double(event.y),
            size: Double(event.maxSize),
            majorAxis: Double(event.maxMajorAxis)
        )

        switch stage {
        case .leftTaps:
            leftSamples.append(sample)
            if leftSamples.count >= stage.requiredSamples {
                stage = .rightTaps
            }
            return true
        case .rightTaps:
            rightSamples.append(sample)
            if rightSamples.count >= stage.requiredSamples {
                stage = .palmBrushes
            }
            return true
        case .palmBrushes:
            palmSamples.append(sample)
            if palmSamples.count >= stage.requiredSamples {
                recommendation = Self.computeRecommendation(
                    left: leftSamples,
                    right: rightSamples,
                    palm: palmSamples
                )
                stage = .summary
            }
            return true
        case .summary:
            return false
        }
    }

    public static func computeRecommendation(
        left: [CalibrationSample],
        right: [CalibrationSample],
        palm: [CalibrationSample]
    ) -> CalibrationRecommendation {
        let medLeftX = median(left.map(\.x)) ?? 0.30
        let medRightX = median(right.map(\.x)) ?? 0.78
        let rawSplit = (medLeftX + medRightX) * 0.5
        let splitX = clamp(roundTo(rawSplit, step: 0.01), min: 0.40, max: 0.62)

        let leftMax = left.map(\.x).max() ?? medLeftX
        let rightMin = right.map(\.x).min() ?? medRightX
        let gap = rightMin - leftMax
        let rawSeam = gap > 0.16 ? 0.06 : (gap > 0.08 ? 0.08 : 0.05)
        let seamWidth = clamp(rawSeam, min: 0.04, max: 0.10)

        let fingerSamples = left + right
        let minFingerY = fingerSamples.map(\.y).min() ?? 0.55
        let maxPalmY = palm.map(\.y).max() ?? 0.25
        let rawMinY = maxPalmY < minFingerY ? (maxPalmY + minFingerY) * 0.5 : minFingerY - 0.10
        let minY = clamp(roundTo(rawMinY, step: 0.01), min: 0.20, max: 0.65)

        let fingerP90Size = percentile(fingerSamples.map(\.size), p: 0.90) ?? 1.5
        let minPalmSize = palm.map(\.size).min() ?? 2.8
        let rawMaxSize = minPalmSize > fingerP90Size + 0.2
            ? (fingerP90Size + minPalmSize) * 0.5
            : fingerP90Size + 0.75
        let maxTouchSize = clamp(roundTo(rawMaxSize, step: 0.05), min: 1.8, max: 4.5)

        let fingerP90Major = percentile(fingerSamples.map(\.majorAxis), p: 0.90) ?? 12.0
        let minPalmMajor = palm.map(\.majorAxis).min() ?? 21.0
        let rawMaxMajor = minPalmMajor > fingerP90Major + 2.0
            ? (fingerP90Major + minPalmMajor) * 0.5
            : fingerP90Major + 4.5
        let maxMajorAxis = clamp(roundTo(rawMaxMajor, step: 0.5), min: 14.0, max: 28.0)

        return CalibrationRecommendation(
            minY: minY,
            splitX: splitX,
            seamWidth: seamWidth,
            maxTouchSize: maxTouchSize,
            maxMajorAxis: maxMajorAxis
        )
    }

    private static func median(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let mid = sorted.count / 2
        if sorted.count % 2 == 0 {
            return (sorted[mid - 1] + sorted[mid]) * 0.5
        }
        return sorted[mid]
    }

    private static func percentile(_ values: [Double], p: Double) -> Double? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let idx = min(sorted.count - 1, max(0, Int(Double(sorted.count - 1) * p)))
        return sorted[idx]
    }

    private static func clamp(_ value: Double, min lo: Double, max hi: Double) -> Double {
        Swift.max(lo, Swift.min(hi, value))
    }

    private static func roundTo(_ value: Double, step: Double) -> Double {
        (value / step).rounded() * step
    }
}
