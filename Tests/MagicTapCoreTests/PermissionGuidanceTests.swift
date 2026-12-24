import XCTest
@testable import MagicTapCore

final class PermissionGuidanceTests: XCTestCase {
    func testDetectsLegacyAccessibilityThroughMacOS26() {
        XCTAssertEqual(MacOSPermissionModel.detect(major: 13, minor: 0), .legacyAccessibility)
        XCTAssertEqual(MacOSPermissionModel.detect(major: 15, minor: 4), .legacyAccessibility)
        XCTAssertEqual(MacOSPermissionModel.detect(major: 26, minor: 2), .legacyAccessibility)
    }

    func testDetectsDeviceControlOnMacOS27EarlyReleases() {
        XCTAssertEqual(MacOSPermissionModel.detect(major: 27, minor: 0), .deviceControlAndDataAccess)
        XCTAssertEqual(MacOSPermissionModel.detect(major: 27, minor: 2), .deviceControlAndDataAccess)
    }

    func testDetectsProtectionOverrideOnMacOS27_3AndLater() {
        XCTAssertEqual(MacOSPermissionModel.detect(major: 27, minor: 3), .systemAndAppProtectionOverride)
        XCTAssertEqual(MacOSPermissionModel.detect(major: 27, minor: 4), .systemAndAppProtectionOverride)
        XCTAssertEqual(MacOSPermissionModel.detect(major: 28, minor: 0), .systemAndAppProtectionOverride)
    }

    func testChecklistFlagMatchesOverrideModelOnly() {
        XCTAssertFalse(MacOSPermissionModel.legacyAccessibility.showsProtectionOverrideChecklist)
        XCTAssertFalse(MacOSPermissionModel.deviceControlAndDataAccess.showsProtectionOverrideChecklist)
        XCTAssertTrue(MacOSPermissionModel.systemAndAppProtectionOverride.showsProtectionOverrideChecklist)
    }

    func testSystemSettingsURLCandidatesAreNonEmptyAndValid() {
        let models: [MacOSPermissionModel] = [
            .legacyAccessibility,
            .deviceControlAndDataAccess,
            .systemAndAppProtectionOverride
        ]
        for model in models {
            XCTAssertFalse(model.systemSettingsURLCandidates.isEmpty)
            for candidate in model.systemSettingsURLCandidates {
                XCTAssertNotNil(URL(string: candidate), "Invalid URL candidate: \(candidate)")
            }
        }
        XCTAssertEqual(
            MacOSPermissionModel.systemAndAppProtectionOverride.systemSettingsURLCandidates.first,
            "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_Accessibility"
        )
        XCTAssertEqual(
            MacOSPermissionModel.legacyAccessibility.systemSettingsURLCandidates.first,
            "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        )
    }
}
