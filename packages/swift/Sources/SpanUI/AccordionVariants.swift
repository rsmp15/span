import SwiftUI
import Foundation

/// Custom variants adapted to native SwiftUI from the Apache-2.0 HeroUI Native
/// 13a45304e1996711ab0dc15f700d24d2027a5b6a accordion example. These preserve
/// the source timing/geometry parameters, not a claim of measured frame parity.
public enum SpanAccordionIndicatorStyle: String, CaseIterable {
    case chevron, plusMinus, spinningClose
}

public enum SpanAccordionEntryEffect: String, CaseIterable {
    case fade, fadeFromRight, fadeFromLeft, zoom
    var enteringDuration: Double { self == .fade ? 0.2 : 0.3 }
    var enteringDelay: Double { self == .fade ? 0 : 0.05 }
    var startOffset: Double {
        switch self { case .fadeFromRight: return 25; case .fadeFromLeft: return -25; default: return 0 }
    }
    var startScale: Double { self == .zoom ? 0 : 1 }
}

public struct SpanAccordionSpring: Equatable {
    public let mass: Double
    public let stiffness: Double
    public let damping: Double
    public init(mass: Double, stiffness: Double, damping: Double) {
        precondition(mass > 0 && stiffness > 0 && damping >= 0)
        self.mass = mass; self.stiffness = stiffness; self.damping = damping
    }
    public static let layout = Self(mass: 4, stiffness: 1600, damping: 140)
    public static let indicator = Self(mass: 4, stiffness: 1000, damping: 140)
    public static let depth = Self(mass: 2, stiffness: 1000, damping: 70)
    public static let customRight = Self(mass: 3, stiffness: 900, damping: 60)
    public static let customLeft = Self(mass: 3, stiffness: 900, damping: 50)
    public static let customZoom = Self(mass: 3, stiffness: 900, damping: 40)
    var animation: Animation { .interpolatingSpring(mass: mass, stiffness: stiffness, damping: damping, initialVelocity: 0) }
}

private struct SpanAccordionVariantGlyph: Shape {
    enum Glyph { case plus, minus, cross }
    let glyph: Glyph
    func path(in rect: CGRect) -> Path {
        let w = rect.width / 16, h = rect.height / 16
        var p = Path()
        func line(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat) {
            p.move(to: CGPoint(x: x1*w, y: y1*h)); p.addLine(to: CGPoint(x: x2*w, y: y2*h))
        }
        switch glyph {
        case .plus:
            line(2.5, 8, 13.5, 8); line(8, 2.5, 8, 13.5)
        case .minus:
            line(2.5, 8, 13.5, 8)
        case .cross:
            line(4, 4, 12, 12); line(4, 12, 12, 4)
        }
        return p
    }
}

struct SpanAccordionCustomIndicator: View {
    let style: SpanAccordionIndicatorStyle
    let expanded: Bool
    let motion: Bool
    let color: Color
    @State private var plus: SpanNativeTween
    @State private var other: SpanNativeTween
    @State private var spin: SpanNativeTween
    @State private var alpha: SpanNativeTween
    @State private var revision = UUID()
    @State private var animating = false

    init(style: SpanAccordionIndicatorStyle, expanded: Bool, motion: Bool, color: Color) {
        self.style = style; self.expanded = expanded; self.motion = motion; self.color = color
        let now = Date()
        _plus = State(initialValue: .settled(expanded ? 0 : 1, at: now))
        _other = State(initialValue: .settled(expanded ? 1 : 0, at: now))
        _spin = State(initialValue: .settled(0, at: now))
        _alpha = State(initialValue: .settled(1, at: now))
    }
    private func glyph(_ value: SpanAccordionVariantGlyph.Glyph) -> some View {
        SpanAccordionVariantGlyph(glyph: value)
            .stroke(color, style: StrokeStyle(lineWidth: 1.3125, lineCap: .round, lineJoin: .round))
            .frame(width: 14, height: 14)
    }
    private func update(_ now: Date) {
        if !motion {
            plus = .settled(expanded ? 0 : 1, at: now)
            other = .settled(expanded ? 1 : 0, at: now)
            spin = .settled(0, at: now); alpha = .settled(1, at: now)
            animating = false; revision = UUID(); return
        }
        plus = plus.retarget(expanded ? 0 : 1, at: now, duration: 0.2, easing: .easeInOutEase)
        if expanded && style == .spinningClose {
            other = .settled(1, at: now)
            spin = SpanNativeTween(from: -210, to: 0, start: now, duration: 0.25, delay: 0, easing: .easeInOutEase)
            alpha = SpanNativeTween(from: 0.5, to: 1, start: now, duration: 0.25, delay: 0, easing: .easeInOutEase)
        } else {
            other = other.retarget(expanded ? 1 : 0, at: now, duration: 0.2, easing: .easeInOutEase)
        }
        animating = true; revision = UUID()
    }
    var body: some View {
        TimelineView(.animation(paused: !animating || !motion)) { context in
            let time = max(context.date, Date())
            // Paused native TimelineView dates can retain an old frame. An
            // actual settled selection always renders its current glyph.
            let running = motion && animating
            let plusScale = running ? plus.value(at: time) : (expanded ? 0 : 1)
            let otherScale = running ? other.value(at: time) : (expanded ? 1 : 0)
            ZStack {
                glyph(.plus).scaleEffect(CGFloat(plusScale)).opacity(plusScale > 0 ? 1 : 0)
                glyph(style == .spinningClose ? .cross : .minus)
                    .rotationEffect(.degrees(style == .spinningClose && running ? spin.value(at: time) : 0))
                    .opacity(style == .spinningClose && running ? alpha.value(at: time) : 1)
                    .scaleEffect(CGFloat(otherScale)).opacity(otherScale > 0 ? 1 : 0)
            }.frame(width: 20, height: 20)
        }
        .transaction { $0.animation = nil }
        .onChange(of: expanded) { _ in update(Date()) }
        .onChange(of: motion) { _ in update(Date()) }
        .task(id: revision) {
            guard motion && animating else { return }
            let deadline = [plus.deadline, other.deadline, spin.deadline, alpha.deadline].max()!
            let delay = max(0, deadline.timeIntervalSinceNow + 0.04)
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            if !Task.isCancelled {
                let now = Date()
                plus = .settled(expanded ? 0 : 1, at: now)
                other = .settled(expanded ? 1 : 0, at: now)
                spin = .settled(0, at: now); alpha = .settled(1, at: now)
                animating = false
            }
        }
        .accessibilityHidden(true)
    }
}

struct SpanAccordionCustomEntry<Content: View>: View {
    let expanded: Bool
    let effect: SpanAccordionEntryEffect
    let motion: Bool
    let content: Content
    @State private var opacity: SpanNativeTween
    @State private var transform: SpanNativeTween
    @State private var revision = UUID()
    @State private var animating = false

    init(expanded: Bool, effect: SpanAccordionEntryEffect, motion: Bool, @ViewBuilder content: () -> Content) {
        self.expanded = expanded; self.effect = effect; self.motion = motion; self.content = content()
        let now = Date()
        _opacity = State(initialValue: .settled(expanded ? 1 : 0, at: now))
        _transform = State(initialValue: .settled(expanded ? 1 : 0, at: now))
    }
    private func update(_ now: Date) {
        if !motion {
            opacity = .settled(expanded ? 1 : 0, at: now)
            transform = .settled(expanded ? 1 : 0, at: now)
            animating = false; revision = UUID(); return
        }
        if expanded {
            let ease: SpanNativeEasing = effect == .zoom ? .outExponential : .easeInOutEase
            // This is a fresh native entering variant. A closed item begins at
            // its source-defined offset/scale after the 50ms delay.
            transform = SpanNativeTween(from: 0, to: 1, start: now,
              duration: effect.enteringDuration, delay: effect.enteringDelay, easing: ease)
            if effect == .zoom {
                opacity = .settled(1, at: now)
            } else {
                opacity = SpanNativeTween(from: 0, to: 1, start: now,
                  duration: effect.enteringDuration, delay: effect.enteringDelay, easing: ease)
            }
        } else {
            // Upstream customizes entering only; its ordinary exit is a fade.
            opacity = opacity.retarget(0, at: now, duration: 0.2, easing: .easeIn)
            transform = .settled(transform.value(at: now), at: now)
        }
        animating = true; revision = UUID()
    }
    var body: some View {
        TimelineView(.animation(paused: !motion || !animating)) { context in
            let time = max(context.date, Date())
            let running = motion && animating
            let value = running ? transform.value(at: time) : 1
            content
              .offset(x: CGFloat(effect.startOffset * (1 - value)))
              .scaleEffect(CGFloat(effect.startScale + (1 - effect.startScale) * value))
              .opacity(running ? opacity.value(at: time) : (expanded ? 1 : 0))
              .transaction { $0.animation = nil }
        }
        .onChange(of: expanded) { _ in update(Date()) }
        .onChange(of: motion) { _ in update(Date()) }
        .task(id: revision) {
            guard motion && animating else { return }
            let deadline = max(opacity.deadline, transform.deadline)
            let delay = max(0, deadline.timeIntervalSinceNow + 0.04)
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            if !Task.isCancelled {
                let now = Date()
                opacity = .settled(expanded ? 1 : 0, at: now)
                transform = .settled(expanded ? 1 : 0, at: now)
                animating = false
            }
        }
    }
}

/// Wrapped panel corners depend on the selected neighboring row. On modern
/// platforms use the actual uneven continuous SwiftUI shape; on older supported
/// systems draw the uneven rounded path with public CoreGraphics geometry.
private struct SpanAccordionDepthShape: Shape {
    var top: CGFloat; var bottom: CGFloat
    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(top, bottom) }
        set { top = newValue.first; bottom = newValue.second }
    }
    func path(in rect: CGRect) -> Path {
        let t = min(max(top, 0), rect.width/2, rect.height/2)
        let b = min(max(bottom, 0), rect.width/2, rect.height/2)
        if #available(iOS 17, macOS 14, *) {
            return UnevenRoundedRectangle(topLeadingRadius: t, bottomLeadingRadius: b,
                bottomTrailingRadius: b, topTrailingRadius: t, style: .continuous).path(in: rect)
        }
        var p = Path()
        p.move(to: CGPoint(x: rect.minX+t, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX-t, y: rect.minY))
        p.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY+t), control: CGPoint(x: rect.maxX,y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX,y: rect.maxY-b))
        p.addQuadCurve(to: CGPoint(x: rect.maxX-b,y:rect.maxY), control: CGPoint(x:rect.maxX,y:rect.maxY))
        p.addLine(to: CGPoint(x:rect.minX+b,y:rect.maxY))
        p.addQuadCurve(to: CGPoint(x:rect.minX,y:rect.maxY-b),control:CGPoint(x:rect.minX,y:rect.maxY))
        p.addLine(to: CGPoint(x:rect.minX,y:rect.minY+t))
        p.addQuadCurve(to: CGPoint(x:rect.minX+t,y:rect.minY), control:CGPoint(x:rect.minX,y:rect.minY))
        p.closeSubpath()
        return p
    }
}

/// Native single-selection accordion with actual independently spring-driven
/// panel layout, neighbor rounding, optional depth scale and spinning close
/// glyph. No simulated playback or web view.
public struct SpanDepthAccordionGroup<Item: Identifiable, Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reducedMotion
    let items: [Item]
    @Binding var selection: Item.ID?
    let depth: Bool
    let animationEnabled: Bool
    let title: (Item) -> String
    let leading: (Item) -> AnyView?
    let content: (Item) -> Content

    public init(items: [Item], selection: Binding<Item.ID?>, depth: Bool = true,
                animationEnabled: Bool = true, title: @escaping (Item) -> String,
                leading: @escaping (Item) -> AnyView? = { _ in nil },
                @ViewBuilder content: @escaping (Item) -> Content) {
        self.items = items; self._selection = selection; self.depth = depth
        self.animationEnabled = animationEnabled; self.title = title; self.leading = leading
        self.content = content
    }
    private var motion: Bool { animationEnabled && !reducedMotion }
    public var body: some View {
        let palette = SpanPalette(dark: scheme == .dark)
        let chosen = items.firstIndex { $0.id == selection }
        let spacing: CGFloat = depth ? 16 : 24
        return VStack(spacing: 0) {
            ForEach(items) { item in
                let index = items.firstIndex { $0.id == item.id }!
                let active = selection == item.id
                let before = chosen == index + 1
                let after = chosen == index - 1
                let isLast = index == items.count - 1
                let shape = SpanAccordionDepthShape(top: active || index == 0 || after ? 16 : 0,
                    bottom: active || before ? 16 : isLast ? 24 : 0)
                let binding = Binding(get: { selection == item.id }, set: { value in
                    if value { selection = item.id } else if selection == item.id { selection = nil }
                })
                VStack(spacing: 0) {
                    SpanAccordion(title(item), expanded: binding, animationEnabled: animationEnabled,
                                  leading: leading(item), indicatorStyle: .spinningClose,
                                  layoutSpring: .depth, contentInset: 20) { content(item) }
                        .background(palette.surface, in: shape)
                        .clipShape(shape)
                    if !isLast && !before && !active {
                        SpanAccordionSeparator().padding(.horizontal, 12)
                            .padding(.bottom, depth ? 12 : 0)
                            .padding(.bottom, depth ? -12 : 0)
                            .background(palette.surface)
                            .transition(.opacity.animation(motion ? .easeInOut(duration: 0.2) : nil))
                    }
                }
                .scaleEffect(depth && !active ? 0.9 : 1)
                .animation(motion ? .timingCurve(0, 0, 0.58, 1, duration: 0.2) : nil, value: active)
                .animation(motion ? .timingCurve(0, 0, 0.58, 1, duration: 0.2) : nil, value: depth)
                .padding(.top, active && index > 0 ? spacing : 0)
                .padding(.bottom, active && !isLast ? spacing : 0)
                .animation(motion ? SpanAccordionSpring.depth.animation : nil, value: active)
            }
        }
        .animation(motion ? SpanAccordionSpring.depth.animation : nil, value: selection)
        .animation(motion ? SpanAccordionSpring.depth.animation : nil, value: depth)
        .frame(maxWidth: .infinity)
    }
}
