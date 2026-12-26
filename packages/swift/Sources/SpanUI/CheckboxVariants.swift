import SwiftUI
import Foundation

/// Native SwiftUI implementations of the three independently interactive
/// custom-style checkbox examples from the Apache-2.0 pinned HeroUI reference.
/// Values and timing are source-backed; SF Symbols substitute for its icon
/// fonts until a direct visual comparison is complete.
public enum SpanStyledCheckboxStyle: String, CaseIterable {
    case yellowCheck, indigoOffset, sunMoon
    var rootSize: CGFloat {
        switch self { case .yellowCheck: return 24; case .indigoOffset: return 32; case .sunMoon: return 48 }
    }
}

private struct SpanStyledCheckboxCheck: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width / 18, h = rect.height / 18
        var p = Path()
        p.move(to: CGPoint(x: 4*w, y: 9.5*h))
        p.addLine(to: CGPoint(x: 8*w, y: 13*h))
        p.addLine(to: CGPoint(x: 14*w, y: 6*h))
        return p
    }
    static let length = sqrt(4.0*4.0 + 3.5*3.5) + sqrt(6.0*6.0 + 7.0*7.0)
}

/// Reanimated 4.7.1 GentleSpring physical defaults D120/K900/M4 are
/// critically damped. Native view animation uses this time-domain form for
/// the sun/moon label's opacity, translation and scale.
struct SpanCheckboxVariantSpring {
    static func progress(elapsed: Double) -> Double {
        let t = max(0, elapsed)
        let omega = 15.0
        return min(1, max(0, 1 - (1 + omega*t) * exp(-omega*t)))
    }
}

private struct SpanStyledCheckboxVisual: View {
    @Environment(\.accessibilityReduceMotion) private var reducedMotion
    let selected: Bool
    let pressed: Bool
    let style: SpanStyledCheckboxStyle
    let animationEnabled: Bool
    @State private var press: SpanNativeTween
    @State private var selection: SpanNativeTween
    @State private var stroke: SpanNativeTween
    @State private var icon: SpanNativeTween
    @State private var springStart: Date
    @State private var revision = UUID()
    @State private var animating = false

    init(selected: Bool, pressed: Bool, style: SpanStyledCheckboxStyle, animationEnabled: Bool) {
        self.selected = selected; self.pressed = pressed; self.style = style
        self.animationEnabled = animationEnabled
        let time = Date()
        _press = State(initialValue: .settled(pressed ? 1 : 0, at: time))
        _selection = State(initialValue: .settled(selected ? 1 : 0, at: time))
        _stroke = State(initialValue: .settled(selected ? 1 : 0, at: time))
        _icon = State(initialValue: .settled(1, at: time))
        _springStart = State(initialValue: time.addingTimeInterval(-10))
    }
    private var motion: Bool { animationEnabled && !reducedMotion }

    private func reset(_ time: Date) {
        press = .settled(pressed ? 1 : 0, at: time)
        selection = .settled(selected ? 1 : 0, at: time)
        stroke = .settled(selected ? 1 : 0, at: time)
        icon = .settled(1, at: time)
        springStart = time.addingTimeInterval(-10)
        animating = false; revision = UUID()
    }

    private func updateSelection(_ time: Date) {
        guard motion else { reset(time); return }
        selection = selection.retarget(selected ? 1 : 0, at: time, duration: 0.1)
        stroke = stroke.retarget(selected ? 1 : 0, at: time, duration: selected ? 0.35 : 0.2,
                                 delay: selected ? 0.1 : 0, easing: selected ? .easeOut : .quadraticInOut)
        icon = SpanNativeTween(from: 0.5, to: 1, start: time, duration: 0.3, delay: 0, easing: .quadraticInOut)
        springStart = time
        animating = true; revision = UUID()
    }
    private func updatePress(_ time: Date) {
        guard motion else { reset(time); return }
        press = press.retarget(pressed ? 1 : 0, at: time, duration: style == .indigoOffset ? 0.1 : 0.15)
        animating = true; revision = UUID()
    }

    @ViewBuilder private func visual(_ date: Date) -> some View {
        let running = motion && animating
        // A paused native TimelineView must show actual bound state; an
        // old timeline date is not a valid settled presentation sample.
        let pressedValue = running ? press.value(at: date) : (pressed ? 1 : 0)
        switch style {
        case .yellowCheck:
            let value = running ? selection.value(at: date) : (selected ? 1.0 : 0.0)
            let draw = running ? stroke.value(at: date) : (selected ? 1.0 : 0.0)
            let fraction = CGFloat(min(1, max(0, draw) * 32 / SpanStyledCheckboxCheck.length))
            ZStack {
                Circle().fill(Color(spanRGB: 0xFACC15)).frame(width: 24, height: 24)
                SpanStyledCheckboxCheck()
                    .trim(from: 0, to: fraction)
                    .stroke(Color.blue, style: StrokeStyle(lineWidth: 1.5 * 32/18, lineCap: .round, lineJoin: .round))
                    .frame(width: 32, height: 32)
                    .scaleEffect(CGFloat(0.8 + 0.2 * value))
                    .offset(x: CGFloat(-3 + 6 * value), y: -2)
                    .opacity(fraction > 0 ? value : 0)
            }
            .frame(width: 24, height: 24)
            .scaleEffect(motion ? CGFloat(1 - 0.04 * pressedValue) : 1)
        case .indigoOffset:
            let shift = CGFloat(3 * (1 - pressedValue))
            let iconScale = running ? icon.value(at: date) : 1
            ZStack {
                RoundedRectangle(cornerRadius: 3, style: .continuous).fill(Color(spanRGB: 0x3730A3))
                RoundedRectangle(cornerRadius: 3, style: .continuous).fill(Color(spanRGB: 0xF472B6))
                    .overlay {
                        Image(systemName: selected ? "checkmark" : "xmark")
                            .font(.system(size: selected ? 14 : 16, weight: .bold))
                            .foregroundStyle(.white).offset(y: selected ? -0.5 : -1)
                            .scaleEffect(CGFloat(iconScale))
                    }
                    .offset(x: shift, y: shift)
            }.frame(width: 32, height: 32)
        case .sunMoon:
            let spring = running ? SpanCheckboxVariantSpring.progress(elapsed: date.timeIntervalSince(springStart)) : 1
            let dark = Color(spanRGB: 0x1E293B), light = Color(spanRGB: 0xE2E8F0)
            Circle().fill(light)
                .overlay {
                    Circle().fill(selected ? light : dark)
                        .overlay {
                            Image(systemName: selected ? "sun.max.fill" : "moon.fill")
                                .font(.system(size: selected ? 24 : 20))
                                .foregroundStyle(selected ? dark : light)
                                .scaleEffect(CGFloat(spring))
                        }
                        .offset(x: CGFloat(1 - spring) * (selected ? -25 : 25))
                        .opacity(spring)
                }
                .frame(width: 48, height: 48)
                .clipShape(Circle())
                .scaleEffect(motion ? CGFloat(1 - 0.04 * pressedValue) : 1)
        }
    }

    var body: some View {
        TimelineView(.animation(paused: !motion || !animating)) { context in
            visual(max(context.date, Date()))
        }
        .accessibilityHidden(true)
        .transaction { $0.animation = nil }
        .onChange(of: selected) { _ in updateSelection(Date()) }
        .onChange(of: pressed) { _ in updatePress(Date()) }
        .onChange(of: motion) { _ in reset(Date()) }
        .task(id: revision) {
            guard motion && animating else { return }
            let deadline = [press.deadline, selection.deadline, stroke.deadline, icon.deadline,
                            springStart.addingTimeInterval(style == .sunMoon ? 1 : 0)].max()!
            let delay = max(0, deadline.timeIntervalSinceNow + 0.04)
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            if !Task.isCancelled {
                let now = Date()
                press = .settled(pressed ? 1 : 0, at: now)
                selection = .settled(selected ? 1 : 0, at: now)
                stroke = .settled(selected ? 1 : 0, at: now)
                icon = .settled(1, at: now)
                springStart = now.addingTimeInterval(-10)
                animating = false
            }
        }
    }
}

private struct SpanStyledCheckboxButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) var enabled
    let selected: Bool
    let style: SpanStyledCheckboxStyle
    let animationEnabled: Bool
    func makeBody(configuration: Configuration) -> some View {
        SpanStyledCheckboxVisual(selected: selected, pressed: enabled && configuration.isPressed,
                                 style: style, animationEnabled: animationEnabled)
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
            .opacity(enabled ? 1 : 0.5)
    }
}

/// A controlled, accessible native checkbox with independently rendered
/// yellow/checkmark, pressed offset and sun/moon visual styles.
public struct SpanStyledCheckbox: View {
    @Binding var selected: Bool
    let style: SpanStyledCheckboxStyle
    let animationEnabled: Bool
    let label: String
    public init(_ label: String, selected: Binding<Bool>, style: SpanStyledCheckboxStyle,
                animationEnabled: Bool = true) {
        self._selected = selected; self.style = style
        self.animationEnabled = animationEnabled; self.label = label
    }
    public var body: some View {
        Button { selected.toggle() } label: {
            Text(label)
        }
        .buttonStyle(SpanStyledCheckboxButtonStyle(selected: selected, style: style,
                                                  animationEnabled: animationEnabled))
        .accessibilityLabel(label)
        .accessibilityValue(selected ? "Checked" : "Unchecked")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
