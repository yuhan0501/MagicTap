import Foundation

public enum MacOSPermissionModel: String, Equatable, Sendable {
    /// macOS 13–26: Privacy & Security → Accessibility
    case legacyAccessibility
    /// macOS 27.0–27.2: Privacy & Security → Device Control and Data Access
    case deviceControlAndDataAccess
    /// macOS 27.3+: Privacy & Security → System & App Protection Override
    case systemAndAppProtectionOverride

    public static func detect(major: Int, minor: Int) -> MacOSPermissionModel {
        if major > 27 || (major == 27 && minor >= 3) {
            return .systemAndAppProtectionOverride
        }
        if major == 27 {
            return .deviceControlAndDataAccess
        }
        return .legacyAccessibility
    }

    public static var current: MacOSPermissionModel {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        return detect(major: version.majorVersion, minor: version.minorVersion)
    }

    public var showsProtectionOverrideChecklist: Bool {
        self == .systemAndAppProtectionOverride
    }

    public var systemSettingsURLCandidates: [String] {
        switch self {
        case .systemAndAppProtectionOverride:
            return [
                "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_Accessibility",
                "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension",
                "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
            ]
        case .deviceControlAndDataAccess, .legacyAccessibility:
            return [
                "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility",
                "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension"
            ]
        }
    }
}
