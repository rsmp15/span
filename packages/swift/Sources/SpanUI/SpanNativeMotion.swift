import SwiftUI
import Foundation

/// Source-backed motion primitives for the HeroUI Native reference at
/// 13a45304e1996711ab0dc15f700d24d2027a5b6a and Reanimated 4.7.1.
/// The piecewise timing curve is evaluated from actual presentation time,
/// rather than using SwiftUI's visually similar but different easeInOut.
enum SpanNativeEasing {
    case quadraticInOut, easeIn, easeOut, easeInOutEase, outExponential

    func progress(_ input: Double) -> Double {
        let t = min(1, max(0, input))
        switch self {
        case .quadraticInOut:
            return t < 0.5 ? 2 * t * t : 1 - 2 * (1 - t) * (1 - t)
        case .easeIn:
            return Self.bezier(t, x1: 0.42, y1: 0, x2: 1, y2: 1)
        case .easeOut:
            return Self.bezier(t, x1: 0, y1: 0, x2: 0.58, y2: 1)
        case .easeInOutEase:
            return t < 0.5 ? 0.5 * Self.bezier(t * 2, x1: 0.42, y1: 0, x2: 1, y2: 1)
                : 1 - 0.5 * Self.bezier((1 - t) * 2, x1: 0.42, y1: 0, x2: 1, y2: 1)
        case .outExponential:
            return t >= 1 ? 1 : 1 - pow(2, -10 * t)
        }
    }

    private static func bezier(_ x: Double, x1: Double, y1: Double, x2: Double, y2: Double) -> Double {
        if x <= 0 { return 0 }
        if x >= 1 { return 1 }
        func coordinate(_ t: Double, _ a: Double, _ b: Double) -> Double {
            let u = 1 - t
            return 3 * u * u * t * a + 3 * u * t * t * b + t * t * t
        }
        // Monotonic x control points: deterministic inversion to < 1e-7.
        var lo = 0.0, hi = 1.0
        for _ in 0..<24 {
            let middle = (lo + hi) / 2
            if coordinate(middle, x1, x2) < x { lo = middle } else { hi = middle }
        }
        return coordinate((lo + hi) / 2, y1, y2)
    }
}

struct SpanNativeTween {
    let from: Double
    let to: Double
    let start: Date
    let duration: TimeInterval
    let delay: TimeInterval
    let easing: SpanNativeEasing

    static func settled(_ value: Double, at time: Date) -> Self {
        Self(from: value, to: value, start: time, duration: 0, delay: 0, easing: .quadraticInOut)
    }

    var deadline: Date { start.addingTimeInterval(delay + duration) }

    func value(at time: Date) -> Double {
        let elapsed = time.timeIntervalSince(start) - delay
        if elapsed < 0 { return from }
        if duration <= 0 || elapsed >= duration { return to }
        return from + (to - from) * easing.progress(elapsed / duration)
    }

    func retarget(_ value: Double, at time: Date, duration: TimeInterval,
                  delay: TimeInterval = 0, easing: SpanNativeEasing = .quadraticInOut) -> Self {
        Self(from: self.value(at: time), to: value, start: time, duration: duration, delay: delay, easing: easing)
    }
}

enum SpanNativeMotion {
    static let accordionLayoutMass = 4.0
    static let accordionLayoutStiffness = 1600.0
    static let accordionIndicatorStiffness = 1000.0
    static let accordionDamping = 140.0
    static let accordionFadeDuration = 0.2
    static let checkboxPressDuration = 0.15
    static let checkboxIndicatorDuration = 0.1
    static let checkboxRadiusDuration = 0.05
    static let checkboxCheckDelay = 0.1
    static let checkboxCheckDuration = 0.15

    static let accordionLayout = Animation.interpolatingSpring(
        mass: accordionLayoutMass, stiffness: accordionLayoutStiffness, damping: accordionDamping, initialVelocity: 0)
    static let accordionIndicator = Animation.interpolatingSpring(
        mass: accordionLayoutMass, stiffness: accordionIndicatorStiffness, damping: accordionDamping, initialVelocity: 0)

    static func accordionFade(expanding: Bool) -> Animation {
        expanding ? .timingCurve(0, 0, 0.58, 1, duration: accordionFadeDuration)
                  : .timingCurve(0.42, 0, 1, 1, duration: accordionFadeDuration)
    }
}

/// Actual presentation values, retargeted from their current value when input
/// changes. An interrupted checkmark entry holds its present value during the
/// new delay; exact rapid-reversal behavior remains a measured follow-up.
struct SpanCheckboxMotion {
    var press: SpanNativeTween
    var indicator: SpanNativeTween
    var radius: SpanNativeTween
    var check: SpanNativeTween
    var revision = UUID()

    init(selected: Bool, pressed: Bool, at time: Date = Date()) {
        press = .settled(pressed ? 0.96 : 1, at: time)
        indicator = .settled(selected ? 1 : 0, at: time)
        radius = .settled(selected ? 0 : 8, at: time)
        check = .settled(selected ? 1 : 0, at: time)
    }

    var deadline: Date { [press.deadline, indicator.deadline, radius.deadline, check.deadline].max()! }

    mutating func select(_ selected: Bool, at time: Date) {
        indicator = indicator.retarget(selected ? 1 : 0, at: time, duration: SpanNativeMotion.checkboxIndicatorDuration)
        radius = radius.retarget(selected ? 0 : 8, at: time, duration: SpanNativeMotion.checkboxRadiusDuration)
        check = check.retarget(selected ? 1 : 0, at: time, duration: SpanNativeMotion.checkboxCheckDuration,
                               delay: selected ? SpanNativeMotion.checkboxCheckDelay : 0,
                               easing: selected ? .easeOut : .quadraticInOut)
        revision = UUID()
    }

    mutating func setPressed(_ pressed: Bool, at time: Date) {
        press = press.retarget(pressed ? 0.96 : 1, at: time, duration: SpanNativeMotion.checkboxPressDuration)
        revision = UUID()
    }
}
