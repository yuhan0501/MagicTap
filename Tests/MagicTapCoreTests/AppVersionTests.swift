import XCTest
@testable import MagicTapCore

final class AppVersionTests: XCTestCase {
    func testParsesLeadingVAndTwoOrThreeComponents() {
        XCTAssertEqual(AppVersion("v1.2.3")?.displayString, "1.2.3")
        XCTAssertEqual(AppVersion("V2.0.1")?.displayString, "2.0.1")
        XCTAssertEqual(AppVersion("1.4")?.displayString, "1.4.0")
        XCTAssertEqual(AppVersion("  1.2.3+build.42  ")?.displayString, "1.2.3")
    }

    func testMultiDigitComparison() {
        let v1_2 = AppVersion("1.2.0")!
        let v1_10 = AppVersion("1.10.0")!
        let v2_0 = AppVersion("v2.0")!
        XCTAssertLessThan(v1_2, v1_10)
        XCTAssertLessThan(v1_10, v2_0)
        XCTAssertEqual(AppVersion("1.4"), AppVersion("v1.4.0"))
    }

    func testPrereleaseOrdering() {
        let alpha = AppVersion("1.2.0-alpha.1")!
        let beta1 = AppVersion("1.2.0-beta.1")!
        let beta2 = AppVersion("1.2.0-beta.2")!
        let beta10 = AppVersion("1.2.0-beta.10")!
        let release = AppVersion("1.2.0")!

        XCTAssertLessThan(alpha, beta1)
        XCTAssertLessThan(beta1, beta2)
        XCTAssertLessThan(beta2, beta10)
        XCTAssertLessThan(beta10, release)
    }

    func testInvalidStringsReturnNil() {
        XCTAssertNil(AppVersion(""))
        XCTAssertNil(AppVersion("   "))
        XCTAssertNil(AppVersion("v"))
        XCTAssertNil(AppVersion("1"))
        XCTAssertNil(AppVersion("1.2.3.4"))
        XCTAssertNil(AppVersion("1.a.0"))
        XCTAssertNil(AppVersion("1.2.0-"))
        XCTAssertNil(AppVersion("1.2.0-beta..1"))
        XCTAssertNil(AppVersion("latest"))
    }
}
