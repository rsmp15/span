import XCTest
import SwiftUI
@testable import SpanUI

final class SpanUITests: XCTestCase {
    func testCatalogCoverage() {
        XCTAssertEqual(SpanComponent.allCases.count, 44)
        XCTAssertEqual(Set(SpanComponent.allCases.map(\.id)).count, 44)
        XCTAssertTrue(SpanComponent.allCases.contains(.inputOTP))
        XCTAssertTrue(SpanComponent.allCases.contains(.portal))
    }
    func testSizesAndTypography() {
        XCTAssertEqual(SpanSize.sm.buttonHeight, 40)
        XCTAssertEqual(SpanSize.md.buttonHeight, 48)
        XCTAssertEqual(SpanSize.lg.buttonHeight, 56)
        XCTAssertEqual(SpanTextType.h1.size, 36)
        XCTAssertFalse(SpanTextType.body.heading)
    }
    func testSelectionModes() {
        XCTAssertEqual(SpanSelection.toggled("b", in: ["a"], mode: .single), ["b"])
        XCTAssertEqual(SpanSelection.toggled("b", in: ["a"], mode: .multiple), ["a","b"])
        XCTAssertEqual(SpanSelection.toggled("a", in: ["a"], mode: .single, allowEmpty: false), ["a"])
        XCTAssertEqual(SpanSelection.toggled("a", in: ["a"], mode: .multiple), [])
        XCTAssertEqual(SpanSelection.toggled("b", in: ["a"], mode: .none), ["a"])
    }
    func testOTPNormalization() {
        XCTAssertEqual(SpanOTP.normalize("12abc345678", length: 6), "123456")
        XCTAssertEqual(SpanOTP.normalize("a2 4", length: 4), "24")
        XCTAssertEqual(SpanOTP.normalize("123", length: 0), "")
    }
}
