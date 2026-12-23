import Foundation

/// Semantic version representation supporting optional leading "v", 2- or 3-part versions,
/// and optional dot-separated prerelease identifiers (e.g. "1.2.0-beta.1").
public struct AppVersion: Equatable, Comparable, Sendable {
    public let major: Int
    public let minor: Int
    public let patch: Int
    public let prerelease: [String]

    public init(major: Int, minor: Int, patch: Int = 0, prerelease: [String] = []) {
        self.major = major
        self.minor = minor
        self.patch = patch
        self.prerelease = prerelease
    }

    public init?(_ raw: String) {
        var trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        if trimmed.hasPrefix("v") || trimmed.hasPrefix("V") {
            trimmed.removeFirst()
        }
        guard !trimmed.isEmpty else { return nil }

        // Strip build metadata (+...) per SemVer 2.0.0
        if let plusIdx = trimmed.firstIndex(of: "+") {
            trimmed = String(trimmed[..<plusIdx])
        }

        let coreString: String
        let prereleaseParts: [String]
        if let dashIdx = trimmed.firstIndex(of: "-") {
            coreString = String(trimmed[..<dashIdx])
            let preRaw = String(trimmed[trimmed.index(after: dashIdx)...])
            let parts = preRaw.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
            guard !parts.isEmpty, parts.allSatisfy({ !$0.isEmpty }) else { return nil }
            prereleaseParts = parts
        } else {
            coreString = trimmed
            prereleaseParts = []
        }

        let components = coreString.split(separator: ".", omittingEmptySubsequences: false)
        guard components.count == 2 || components.count == 3 else { return nil }

        var nums: [Int] = []
        nums.reserveCapacity(3)
        for comp in components {
            guard !comp.isEmpty, comp.allSatisfy({ $0.isASCII && $0.isNumber }),
                  let value = Int(comp), value >= 0 else {
                return nil
            }
            nums.append(value)
        }

        self.major = nums[0]
        self.minor = nums[1]
        self.patch = nums.count == 3 ? nums[2] : 0
        self.prerelease = prereleaseParts
    }

    public var displayString: String {
        let core = "\(major).\(minor).\(patch)"
        if prerelease.isEmpty {
            return core
        }
        return "\(core)-\(prerelease.joined(separator: "."))"
    }

    public static func < (lhs: AppVersion, rhs: AppVersion) -> Bool {
        if lhs.major != rhs.major { return lhs.major < rhs.major }
        if lhs.minor != rhs.minor { return lhs.minor < rhs.minor }
        if lhs.patch != rhs.patch { return lhs.patch < rhs.patch }

        // A normal release has higher precedence than a prerelease of the same core version.
        if lhs.prerelease.isEmpty && rhs.prerelease.isEmpty { return false }
        if lhs.prerelease.isEmpty { return false }
        if rhs.prerelease.isEmpty { return true }

        let count = min(lhs.prerelease.count, rhs.prerelease.count)
        for i in 0..<count {
            let a = lhs.prerelease[i]
            let b = rhs.prerelease[i]
            if a == b { continue }

            let aNum = Int(a)
            let bNum = Int(b)
            switch (aNum, bNum) {
            case let (x?, y?):
                return x < y
            case (.some, .none):
                return true
            case (.none, .some):
                return false
            case (.none, .none):
                return a < b
            }
        }
        return lhs.prerelease.count < rhs.prerelease.count
    }
}
