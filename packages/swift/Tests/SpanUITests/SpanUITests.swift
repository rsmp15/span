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

    func testReanimatedTimingCurves() {
        let curve = SpanNativeEasing.quadraticInOut
        XCTAssertEqual(curve.progress(0), 0)
        XCTAssertEqual(curve.progress(0.25), 0.125, accuracy: 0.000001)
        XCTAssertEqual(curve.progress(0.5), 0.5, accuracy: 0.000001)
        XCTAssertEqual(curve.progress(0.75), 0.875, accuracy: 0.000001)
        XCTAssertEqual(curve.progress(1), 1)
        // React Native Easing.out(Easing.ease) mirrors the .42,0,1,1 curve.
        let expected = 1 - SpanNativeEasing.easeIn.progress(0.75)
        XCTAssertEqual(SpanNativeEasing.easeOut.progress(0.25), expected, accuracy: 0.000001)
        XCTAssertGreaterThan(SpanNativeEasing.easeOut.progress(0.5), 0.5)
        XCTAssertLessThan(SpanNativeEasing.easeIn.progress(0.5), 0.5)
    }

    func testCheckboxRecordedMotionTimings() {
        let zero = Date(timeIntervalSinceReferenceDate: 0)
        func at(_ seconds: Double) -> Date { zero.addingTimeInterval(seconds) }
        var state = SpanCheckboxMotion(selected: false, pressed: false, at: zero)
        state.select(true, at: zero)
        XCTAssertEqual(state.indicator.value(at: at(0.025)), 0.125, accuracy: 0.000001)
        XCTAssertEqual(state.radius.value(at: at(0.025)), 4, accuracy: 0.000001)
        XCTAssertEqual(state.radius.value(at: at(0.05)), 0, accuracy: 0.000001)
        XCTAssertEqual(state.indicator.value(at: at(0.1)), 1, accuracy: 0.000001)
        XCTAssertEqual(state.check.value(at: at(0.099)), 0)
        XCTAssertEqual(state.check.value(at: at(0.1)), 0, accuracy: 0.000001)
        XCTAssertGreaterThan(state.check.value(at: at(0.175)), 0.5)
        XCTAssertEqual(state.check.value(at: at(0.25)), 1, accuracy: 0.000001)
        XCTAssertEqual(state.deadline.timeIntervalSince(zero), 0.25, accuracy: 0.000001)
        state.setPressed(true, at: at(0.3))
        XCTAssertEqual(state.press.value(at: at(0.375)), 0.98, accuracy: 0.000001)
        XCTAssertEqual(state.press.value(at: at(0.45)), 0.96, accuracy: 0.000001)
        state.setPressed(false, at: at(0.45))
        XCTAssertEqual(state.press.value(at: at(0.6)), 1, accuracy: 0.000001)
        state.select(false, at: at(0.65))
        XCTAssertEqual(state.check.value(at: at(0.725)), 0.5, accuracy: 0.000001)
        XCTAssertEqual(state.indicator.value(at: at(0.75)), 0, accuracy: 0.000001)
        XCTAssertEqual(state.radius.value(at: at(0.7)), 8, accuracy: 0.000001)
    }

    func testNativeMotionInterruptedValueContinuityAndAccordionSpecifications() {
        let zero = Date(timeIntervalSinceReferenceDate: 0)
        let halfway = zero.addingTimeInterval(0.05)
        var state = SpanCheckboxMotion(selected: false, pressed: false, at: zero)
        state.select(true, at: zero)
        let current = state.indicator.value(at: halfway)
        state.select(false, at: halfway)
        XCTAssertEqual(state.indicator.value(at: halfway), current, accuracy: 0.000001)
        XCTAssertEqual(state.indicator.value(at: halfway.addingTimeInterval(0.1)), 0, accuracy: 0.000001)
        XCTAssertEqual(SpanNativeMotion.accordionLayoutMass, 4)
        XCTAssertEqual(SpanNativeMotion.accordionLayoutStiffness, 1600)
        XCTAssertEqual(SpanNativeMotion.accordionIndicatorStiffness, 1000)
        XCTAssertEqual(SpanNativeMotion.accordionDamping, 140)
        XCTAssertEqual(SpanNativeMotion.accordionFadeDuration, 0.2)
    }

    func testPhysicalNativeAccordionIntermediateTrajectory() {
        let zero=Date(timeIntervalSince1970:100)
        var state=SpanAccordionPhysicalMotion(expanded:false,at:zero)
        state.select(true,at:zero)
        XCTAssertEqual(state.layout.sample(at:zero).position,0,accuracy:0.000001)
        let sample=state.layout.sample(at:zero.addingTimeInterval(0.05))
        XCTAssertGreaterThan(sample.position,0.1)
        XCTAssertLessThan(sample.position,0.9)
        XCTAssertGreaterThan(sample.velocity,0)
        let indicator=state.indicator.sample(at:zero.addingTimeInterval(0.1)).position
        let omega=sqrt(1000.0/4)
        XCTAssertEqual(indicator,1-exp(-omega*0.1)*(1+omega*0.1),accuracy:0.00001)
        XCTAssertGreaterThan(state.opacity.value(at:zero.addingTimeInterval(0.1)),0.5)
        let t=zero.addingTimeInterval(0.07)
        let current=state.layout.sample(at:t).position
        state.select(false,at:t)
        XCTAssertEqual(state.layout.sample(at:t).position,current,accuracy:0.000001)
        XCTAssertEqual(state.layout.sample(at:t).velocity,0,accuracy:0.000001)
        XCTAssertLessThan(state.layout.sample(at:t.addingTimeInterval(0.07)).position,current)
        XCTAssertEqual(state.layout.sample(at:state.deadline.addingTimeInterval(0.1)).position,0,accuracy:0.000001)
        XCTAssertEqual(state.opacity.value(at:state.deadline.addingTimeInterval(0.1)),0,accuracy:0.000001)
    }
}
