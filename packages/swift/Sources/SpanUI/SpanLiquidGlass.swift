import SwiftUI

/// The glass pack uses the public Apple SDK, not a reconstruction of a
/// proprietary shader. Older SDKs/platforms intentionally use a material
/// fallback and keep standard control behavior.
public enum SpanGlassRuntime {
    public static var hasNativeEffect: Bool {
        #if compiler(>=6.2)
        if #available(iOS 26.0, macOS 26.0, *) { return true }
        #endif
        return false
    }

    public static var rendererLabel: String {
        hasNativeEffect ? "Native system Liquid Glass" : "Standard controls and Material fallback"
    }
}

public enum SpanLiquidGlassShape {
    case capsule
    case circle
    case roundedRectangle(CGFloat)
}

public enum SpanLiquidGlassMaterial: Equatable {
    case regular
    case clear
}

/// Public SwiftUI glassEffect API, availability-gated to iOS 26/macOS 26.
/// The fallback is deliberately not described as Liquid Glass.
public struct SpanLiquidGlassSurface<Content: View>: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var scheme
    let shape: SpanLiquidGlassShape
    let material: SpanLiquidGlassMaterial
    let tint: Color?
    let interactive: Bool
    let content: Content

    public init(shape: SpanLiquidGlassShape = .capsule,
                material: SpanLiquidGlassMaterial = .regular,
                tint: Color? = nil, interactive: Bool = false,
                @ViewBuilder content: () -> Content) {
        self.shape = shape; self.material = material; self.tint = tint
        self.interactive = interactive; self.content = content()
    }

    @ViewBuilder
    private func fallback<S: InsettableShape>(_ s: S) -> some View {
        if reduceTransparency {
            content.background(SpanPalette(dark: scheme == .dark).surface, in: s)
                .overlay(s.strokeBorder(Color.primary.opacity(0.08), lineWidth: 1).allowsHitTesting(false))
        } else {
            content.background(.ultraThinMaterial, in: s)
                .background(s.fill((tint ?? .clear).opacity(0.14)))
                .overlay(s.strokeBorder(.white.opacity(0.35), lineWidth: 1).allowsHitTesting(false))
        }
    }

    @ViewBuilder
    private func rendered<S: InsettableShape>(_ s: S) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, macOS 26.0, *) {
            let base: Glass = material == .clear ? .clear : .regular
            let colored = tint.map { base.tint($0) } ?? base
            content.glassEffect(interactive ? colored.interactive() : colored, in: s)
        } else {
            fallback(s)
        }
        #else
        fallback(s)
        #endif
    }

    public var body: some View {
        switch shape {
        case .capsule: rendered(Capsule())
        case .circle: rendered(Circle())
        case .roundedRectangle(let radius):
            rendered(RoundedRectangle(cornerRadius: radius, style: .continuous))
        }
    }
}

/// Interconnected custom glass surfaces share the system container so Apple
/// can render and morph related shapes efficiently on supported platforms.
public struct SpanGlassContainer<Content: View>: View {
    let spacing: CGFloat
    let content: Content
    public init(spacing: CGFloat = 16, @ViewBuilder content: () -> Content) {
        self.spacing = spacing; self.content = content()
    }
    @ViewBuilder public var body: some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, macOS 26.0, *) {
            GlassEffectContainer(spacing: spacing) { content }
        } else {
            content
        }
        #else
        content
        #endif
    }
}

/// System-provided glass / glassProminent button styles are preferred to
/// approximating the press, highlight and pointer interactions manually.
public struct SpanGlassButton<Label: View>: View {
    let prominent: Bool
    let tint: Color?
    let action: () -> Void
    let label: Label
    public init(prominent: Bool = false, tint: Color? = nil, action: @escaping () -> Void,
                @ViewBuilder label: () -> Label) {
        self.prominent = prominent; self.tint = tint; self.action = action; self.label = label()
    }

    @ViewBuilder public var body: some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, macOS 26.0, *) {
            if prominent {
                Button(action: action) { label }.buttonStyle(.glassProminent).tint(tint)
            } else {
                Button(action: action) { label }.buttonStyle(.glass).tint(tint)
            }
        } else {
            fallback
        }
        #else
        fallback
        #endif
    }

    @ViewBuilder private var fallback: some View {
        if prominent {
            Button(action: action) { label }.buttonStyle(.borderedProminent).tint(tint)
        } else {
            Button(action: action) { label }.buttonStyle(.bordered).tint(tint)
        }
    }
}
public extension SpanGlassButton where Label == Text {
    init(_ title: String, prominent: Bool = false, tint: Color? = nil, action: @escaping () -> Void) {
        self.init(prominent: prominent, tint: tint, action: action) { Text(title) }
    }
}

/// A custom floating action group uses the real GlassEffectContainer; system
/// navigation toolbars are exposed separately by SpanGlassNavigationBar.
public struct SpanGlassToolbar<Content: View>: View {
    let content: Content
    public init(@ViewBuilder content: () -> Content) { self.content = content() }
    public var body: some View {
        SpanGlassContainer(spacing: 12) {
            HStack(spacing: 12) { content }.padding(8)
        }
    }
}

/// Native NavigationStack and standard toolbar. The OS supplies navigation
/// glass, scroll-edge treatment, accessibility and back gestures.
public struct SpanGlassNavigationBar<Content: View, Items: ToolbarContent>: View {
    let title: String
    let content: Content
    let items: Items
    let usesExistingNavigationStack: Bool
    /// Prefer the host's actual NavigationStack for screens already inside
    /// navigation. A second stack nested in a path destination can reset the
    /// outer SwiftUI path, leaving the user on the preceding screen.
    public init(_ title: String, usesExistingNavigationStack: Bool = false,
                @ViewBuilder content: () -> Content,
                @ToolbarContentBuilder toolbar: () -> Items) {
        self.title = title; self.content = content(); self.items = toolbar()
        self.usesExistingNavigationStack = usesExistingNavigationStack
    }
    private var page: some View {
        content.navigationTitle(title).toolbar { items }
    }
    @ViewBuilder public var body: some View {
        if usesExistingNavigationStack { page }
        else { NavigationStack { page } }
    }
}

/// Native tab navigation. On supported iPhones the native minimizing behavior
/// is optional; older systems use their own system tab bar without pretending
/// to render the new material.
public struct SpanGlassTabBar<Selection: Hashable, Content: View>: View {
    @Binding var selection: Selection
    let minimizeOnScroll: Bool
    let content: Content
    public init(selection: Binding<Selection>, minimizeOnScroll: Bool = true,
                @ViewBuilder content: () -> Content) {
        self._selection = selection; self.minimizeOnScroll = minimizeOnScroll; self.content = content()
    }

    @ViewBuilder public var body: some View {
        #if compiler(>=6.2) && os(iOS)
        if #available(iOS 26.0, *), minimizeOnScroll {
            TabView(selection: $selection) { content }.tabBarMinimizeBehavior(.onScrollDown)
        } else {
            TabView(selection: $selection) { content }
        }
        #else
        TabView(selection: $selection) { content }
        #endif
    }
}

/// Real effect identity morphing on new OS releases, with plainly labeled
/// standard material and view transition for older platforms.
public struct SpanGlassMorphingControls: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var expanded: Bool
    @Namespace private var glassNamespace
    let action: () -> Void
    public init(expanded: Binding<Bool>, action: @escaping () -> Void) {
        self._expanded = expanded; self.action = action
    }

    private func toggle() {
        if reduceMotion { expanded.toggle() }
        else { withAnimation(.spring(response: 0.38, dampingFraction: 0.78)) { expanded.toggle() } }
    }

    @ViewBuilder public var body: some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, macOS 26.0, *) {
            GlassEffectContainer(spacing: 14) {
                HStack(spacing: 14) {
                    Button(action: toggle) {
                        Image(systemName: expanded ? "minus" : "plus").frame(width: 52, height: 52)
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.interactive(), in: Circle())
                    .glassEffectID("span-glass-primary", in: glassNamespace)
                    .accessibilityLabel(expanded ? "Collapse glass controls" : "Expand glass controls")
                    if expanded {
                        Button(action: action) {
                            Label("Favorite", systemImage: "heart").padding(.horizontal, 18).frame(height: 52)
                        }
                        .buttonStyle(.plain)
                        .glassEffect(.regular.interactive(), in: Capsule())
                        .glassEffectID("span-glass-secondary", in: glassNamespace)
                        .accessibilityLabel("Secondary glass action")
                    }
                }
            }
        } else {
            fallback
        }
        #else
        fallback
        #endif
    }

    private var fallback: some View {
        HStack(spacing: 14) {
            Button(action: toggle) {
                SpanLiquidGlassSurface(shape: .circle, interactive: true) {
                    Image(systemName: expanded ? "minus" : "plus").frame(width: 52, height: 52)
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(expanded ? "Collapse glass controls" : "Expand glass controls")
            if expanded {
                Button(action: action) {
                    SpanLiquidGlassSurface(interactive: true) {
                        Label("Favorite", systemImage: "heart").padding(.horizontal, 18).frame(height: 52)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Secondary glass action")
                .transition(.scale.combined(with: .opacity))
            }
        }
    }
}

/// Standard native sheet presentation; partial-height sheets pick up the
/// system glass presentation where the OS supports it.
public struct SpanGlassSheet<Trigger: View, Content: View>: View {
    @Binding var presented: Bool
    let trigger: Trigger
    let content: Content
    public init(presented: Binding<Bool>, @ViewBuilder trigger: () -> Trigger,
                @ViewBuilder content: () -> Content) {
        self._presented = presented; self.trigger = trigger(); self.content = content()
    }
    public var body: some View {
        trigger.sheet(isPresented: $presented) {
            content
            #if os(iOS)
                .presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
            #endif
        }
    }
}

/// Native searchable navigation. The system places and animates the search
/// control, including the new design when supported by the OS.
public struct SpanGlassSearchBar<Content: View>: View {
    @Binding var text: String
    let title: String
    let prompt: String
    let content: Content
    let usesExistingNavigationStack: Bool
    public init(text: Binding<String>, title: String = "Search", prompt: String = "Search",
                usesExistingNavigationStack: Bool = false,
                @ViewBuilder content: () -> Content) {
        self._text = text; self.title = title; self.prompt = prompt; self.content = content()
        self.usesExistingNavigationStack = usesExistingNavigationStack
    }
    private var page: some View {
        content.navigationTitle(title).searchable(text: $text, prompt: Text(prompt))
    }
    @ViewBuilder public var body: some View {
        if usesExistingNavigationStack { page }
        else { NavigationStack { page } }
    }
}

/// Use the OS controls themselves. Their platform appearance and built-in
/// interaction/accessibility behavior may differ from a custom glass shader.
public struct SpanGlassSegmentedControl: View {
    @Binding var selection: String
    let options: [String]
    public init(options: [String], selection: Binding<String>) {
        self.options = options; self._selection = selection
    }
    public var body: some View {
        Picker("Segments", selection: $selection) {
            ForEach(options, id: \.self) { Text($0).tag($0) }
        }.pickerStyle(.segmented)
    }
}

public struct SpanGlassSlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    public init(value: Binding<Double>, range: ClosedRange<Double> = 0...1) {
        self._value = value; self.range = range
    }
    public var body: some View { Slider(value: $value, in: range) }
}

public struct SpanGlassSwitch: View {
    @Binding var selected: Bool
    let title: String
    public init(_ title: String, selected: Binding<Bool>) { self.title = title; self._selected = selected }
    public var body: some View { Toggle(title, isOn: $selected).toggleStyle(.switch) }
}

public struct SpanGlassMenu<Label: View, Items: View>: View {
    let label: Label
    let items: Items
    public init(@ViewBuilder items: () -> Items, @ViewBuilder label: () -> Label) {
        self.label = label(); self.items = items()
    }
    public var body: some View {
        Menu { items } label: {
            SpanLiquidGlassSurface(interactive: true) { label.padding(.horizontal, 16).padding(.vertical, 10) }
        }
    }
}

public struct SpanLiquidGlassCard<Content: View>: View {
    let tint: Color?
    let content: Content
    public init(tint: Color? = nil, @ViewBuilder content: () -> Content) {
        self.tint = tint; self.content = content()
    }
    public var body: some View {
        SpanLiquidGlassSurface(shape: .roundedRectangle(24), tint: tint) {
            content.padding(20).frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
