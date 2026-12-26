import SwiftUI

public struct SpanSurface<Content: View>: View {
    @Environment(\.colorScheme) var scheme
    let level: Int; let content: Content
    public init(level: Int = 1, @ViewBuilder content: () -> Content) { self.level = level; self.content = content() }
    public var body: some View {
        let p = SpanPalette(dark:scheme == .dark)
        content.padding(16).frame(maxWidth:.infinity,alignment:.leading)
            .background(level == 3 ? p.tertiary : level == 2 ? p.secondary : p.surface,in: RoundedRectangle(cornerRadius:24))
            .overlay(RoundedRectangle(cornerRadius:24).stroke(p.border.opacity(0.6),lineWidth:1))
    }
}
public struct SpanCard<Content: View>: View {
    let title: String?; let subtitle: String?; let content: Content
    public init(title: String? = nil, subtitle: String? = nil, @ViewBuilder content: ()->Content) { self.title = title; self.subtitle = subtitle; self.content = content() }
    public var body: some View {
        SpanSurface { VStack(alignment:.leading,spacing:8) {
            if let title { SpanText(title,type:.h5) }; if let subtitle { SpanDescription(subtitle) }; content
        } }
    }
}
/// The upstream default is transparent; the surface variant renders one
/// continuous 24pt panel around its items.
public enum SpanAccordionVariant: String, CaseIterable { case standard, surface }

private struct SpanAccordionGroupContext {
    let variant: SpanAccordionVariant
    let animationEnabled: Bool
}
private struct SpanAccordionGroupKey: EnvironmentKey {
    static let defaultValue: SpanAccordionGroupContext? = nil
}
private extension EnvironmentValues {
    var spanAccordionGroup: SpanAccordionGroupContext? {
        get { self[SpanAccordionGroupKey.self] }
        set { self[SpanAccordionGroupKey.self] = newValue }
    }
}

private struct SpanAccordionSurface<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        let palette = SpanPalette(dark: scheme == .dark)
        content
            .background(palette.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(palette.surface, lineWidth: 1).allowsHitTesting(false))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .shadow(color: (scheme == .dark ? Color.white : Color.black).opacity(scheme == .dark ? 0.14 : 0.04), radius: 0, x: 0, y: 0)
            .shadow(color: Color.black.opacity(scheme == .dark ? 0.4 : 0.04), radius: 1, x: 0, y: 1)
    }
}

/// Group items in a single native layout, with optional surface styling.
/// Provide controlled expansion bindings to each row and insert a
/// SpanAccordionSeparator between rows when requested.
public struct SpanAccordionGroup<Content: View>: View {
    let variant: SpanAccordionVariant
    let animationEnabled: Bool
    let content: Content
    public init(variant: SpanAccordionVariant = .standard, animationEnabled: Bool = true,
                @ViewBuilder content: () -> Content) {
        self.variant = variant; self.animationEnabled = animationEnabled; self.content = content()
    }
    public var body: some View {
        let rows = VStack(alignment: .leading, spacing: 0) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .environment(\.spanAccordionGroup, SpanAccordionGroupContext(
                variant: variant, animationEnabled: animationEnabled))
        if variant == .surface { SpanAccordionSurface { rows } }
        else { rows }
    }
}

public struct SpanAccordionSeparator: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.displayScale) private var displayScale
    @Environment(\.spanAccordionGroup) private var group
    public init() {}
    public var body: some View {
        Rectangle()
            .fill(SpanPalette(dark: scheme == .dark).separator)
            .frame(height: 1 / max(1, displayScale))
            .padding(.horizontal, group?.variant == .surface ? 12 : 0)
            .accessibilityHidden(true)
    }
}

private struct SpanAccordionContentHeight: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}

/// Rounded 24-unit chevron outline used by the 16pt reference indicator.
/// The stroked center line reproduces the upstream rounded SVG geometry.
private struct SpanAccordionChevron: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width / 24, h = rect.height / 24
        var result = Path()
        result.move(to: CGPoint(x: 5.25 * w, y: 9 * h))
        result.addLine(to: CGPoint(x: 12 * w, y: 15.75 * h))
        result.addLine(to: CGPoint(x: 18.75 * w, y: 9 * h))
        return result
    }
}

public struct SpanAccordion<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.spanAccordionGroup) private var group
    @Binding var expanded: Bool
    @State private var measuredHeight: CGFloat = 0
    let title: String
    let variant: SpanAccordionVariant
    let animationEnabled: Bool
    let leading: AnyView?
    let titleColor: Color?
    let accessibilityTitle: String?
    let indicatorStyle: SpanAccordionIndicatorStyle
    let entryEffect: SpanAccordionEntryEffect
    let indicatorSpring: SpanAccordionSpring
    let layoutSpring: SpanAccordionSpring
    let contentInset: CGFloat?
    let content: Content

    public init(_ title: String, expanded: Binding<Bool>,
                variant: SpanAccordionVariant = .standard, animationEnabled: Bool = true,
                leading: AnyView? = nil, titleColor: Color? = nil, accessibilityTitle: String? = nil,
                indicatorStyle: SpanAccordionIndicatorStyle = .chevron,
                entryEffect: SpanAccordionEntryEffect = .fade,
                indicatorSpring: SpanAccordionSpring = .indicator,
                layoutSpring: SpanAccordionSpring = .layout, contentInset: CGFloat? = nil,
                @ViewBuilder content: () -> Content) {
        self.title = title; self._expanded = expanded; self.variant = variant
        self.animationEnabled = animationEnabled; self.leading = leading
        self.titleColor = titleColor; self.accessibilityTitle = accessibilityTitle
        self.indicatorStyle = indicatorStyle; self.entryEffect = entryEffect
        self.indicatorSpring = indicatorSpring; self.layoutSpring = layoutSpring
        self.contentInset = contentInset; self.content = content()
    }

    private var effectiveVariant: SpanAccordionVariant { group?.variant ?? variant }
    private var motion: Bool { animationEnabled && (group?.animationEnabled ?? true) && !reduceMotion }
    private var inset: CGFloat { contentInset ?? (effectiveVariant == .surface ? 20 : 12) }

    private var row: some View {
        let palette = SpanPalette(dark: scheme == .dark)
        return VStack(alignment: .leading, spacing: 0) {
            Button { expanded.toggle() } label: {
                HStack(alignment: .center, spacing: 16) {
                    if let leading { leading }
                    Text(title).font(.system(size: 16, weight: .regular))
                        .foregroundStyle(titleColor ?? palette.foreground)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if indicatorStyle == .chevron {
                        SpanAccordionChevron()
                            .stroke(palette.foreground, style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
                            .frame(width: 16, height: 16)
                            .rotationEffect(.degrees(expanded ? -180 : 0))
                            .animation(motion ? indicatorSpring.animation : nil, value: expanded)
                            .accessibilityHidden(true)
                    } else {
                        SpanAccordionCustomIndicator(style: indicatorStyle, expanded: expanded, motion: motion,
                            color: palette.accent.opacity(0.8))
                    }
                }
                .padding(.horizontal, inset)
                .padding(.vertical, 16)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(accessibilityTitle ?? title)
            .accessibilityValue(expanded ? "Expanded" : "Collapsed")
            .accessibilityAddTraits(expanded ? .isSelected : [])
            Group {
                if entryEffect == .fade {
                    measuredContent
                        .opacity(expanded ? 1 : 0)
                        .animation(motion ? SpanNativeMotion.accordionFade(expanding: expanded) : nil, value: expanded)
                } else {
                    SpanAccordionCustomEntry(expanded: expanded, effect: entryEffect, motion: motion) { measuredContent }
                }
            }
            .frame(height: expanded ? (measuredHeight > 0 ? measuredHeight : nil) : 0, alignment: .top)
            .animation(motion ? layoutSpring.animation : nil, value: expanded)
            .clipped()
            .allowsHitTesting(expanded)
            .accessibilityHidden(!expanded)
        }
        .onPreferenceChange(SpanAccordionContentHeight.self) { measuredHeight = $0 }
    }

    private var measuredContent: some View {
        content
            .padding(.horizontal, inset)
            .padding(.bottom, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            .background(GeometryReader { geometry in
                Color.clear.preference(key: SpanAccordionContentHeight.self, value: geometry.size.height)
            })
    }

    public var body: some View {
        if group == nil && effectiveVariant == .surface { SpanAccordionSurface { row } }
        else { row }
    }
}
public struct SpanListGroup<Content: View>: View {
    let content: Content
    public init(@ViewBuilder content: ()->Content) { self.content = content() }
    public var body: some View { SpanSurface { VStack(spacing:0) { content } } }
}
public struct SpanListRow: View {
    let title: String; let icon: String?; let action: ()->Void
    public init(_ title:String, icon:String? = nil, action:@escaping ()->Void) { self.title = title; self.icon = icon; self.action = action }
    public var body: some View { Button(action:action) { HStack { if let icon { Image(systemName:icon) }; SpanText(title); Spacer(); Image(systemName:"chevron.right").font(.caption) }.padding(.vertical,12).contentShape(Rectangle()) }.buttonStyle(.plain) }
}
public struct SpanSeparator: View {
    @Environment(\.colorScheme) var scheme
    let vertical: Bool
    public init(vertical: Bool = false) { self.vertical = vertical }
    public var body: some View { Rectangle().fill(SpanPalette(dark:scheme == .dark).border).frame(width: vertical ? 1 : nil,height:vertical ? nil : 1).accessibilityHidden(true) }
}
public struct SpanGlassView<Content: View>: View {
    let content: Content; let radius: CGFloat
    public init(radius:CGFloat = 24, @ViewBuilder content:()->Content) { self.radius = radius; self.content = content() }
    public var body: some View { content.padding(16).background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:radius)).overlay(RoundedRectangle(cornerRadius:radius).stroke(.white.opacity(0.35),lineWidth:1)) }
}
public struct SpanThemeBackground<Content: View>: View {
    @Environment(\.colorScheme) var scheme
    let content: Content
    public init(@ViewBuilder content: ()->Content) { self.content = content() }
    public var body: some View { content.frame(maxWidth:.infinity,maxHeight:.infinity).background(SpanPalette(dark:scheme == .dark).background) }
}
public struct SpanScrollShadow<Content: View>: View {
    @Environment(\.colorScheme) var scheme
    @State private var contentFrame: CGRect = .zero
    @State private var viewport: CGSize = .zero
    @Namespace private var space
    let content: Content
    public init(@ViewBuilder content: ()->Content) { self.content = content() }
    public var body: some View {
        let p = SpanPalette(dark:scheme == .dark)
        ScrollView { content.background(GeometryReader { proxy in Color.clear.preference(key: SpanScrollFrame.self,value:proxy.frame(in:.named(space))) }) }
            .coordinateSpace(name:space)
            .background(GeometryReader { proxy in Color.clear.onAppear { viewport = proxy.size }.onChange(of:proxy.size) { viewport = $0 } })
            .onPreferenceChange(SpanScrollFrame.self) { contentFrame = $0 }
            .overlay(alignment:.top) { if contentFrame.minY < -1 { LinearGradient(colors:[p.background,.clear],startPoint:.top,endPoint:.bottom).frame(height:16).allowsHitTesting(false) } }
            .overlay(alignment:.bottom) { if viewport.height > 0 && contentFrame.maxY > viewport.height + 1 { LinearGradient(colors:[.clear,p.background],startPoint:.top,endPoint:.bottom).frame(height:16).allowsHitTesting(false) } }
    }
}
private struct SpanScrollFrame: PreferenceKey { static var defaultValue: CGRect = .zero; static func reduce(value: inout CGRect,nextValue:()->CGRect) { value = nextValue() } }
public struct SpanSkeleton: View {
    @Environment(\.colorScheme) var scheme
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @State private var pulse = false
    let width: CGFloat?; let height: CGFloat; let radius: CGFloat
    public init(width:CGFloat? = nil,height:CGFloat = 16,radius:CGFloat = 8) { self.width = width; self.height = height; self.radius = radius }
    public var body: some View {
        RoundedRectangle(cornerRadius:radius).fill(SpanPalette(dark:scheme == .dark).neutral)
            .frame(width:width,height:height).frame(maxWidth:width == nil ? .infinity : nil)
            .opacity(pulse ? 0.5 : 1).onAppear { if !reduceMotion { withAnimation(.easeInOut(duration:0.85).repeatForever(autoreverses:true)) { pulse = true } } }.accessibilityLabel("Loading")
    }
}
public struct SpanSkeletonGroup<Content: View>: View {
    let loading: Bool; let content: Content
    public init(loading:Bool,@ViewBuilder content:()->Content) { self.loading = loading; self.content = content() }
    public var body: some View { if loading { VStack(alignment:.leading,spacing:12) { SpanSkeleton(height:72,radius:20); SpanSkeleton(); SpanSkeleton(width:180) } } else { content } }
}
public struct SpanSpinner: View {
    @Environment(\.colorScheme) var scheme
    let size:SpanSize; let color:SpanColor
    public init(size:SpanSize = .md,color:SpanColor = .accent) { self.size = size; self.color = color }
    public var body: some View { ProgressView().progressViewStyle(.circular).tint(color.value(SpanPalette(dark:scheme == .dark))).scaleEffect(size.choose(0.75,1,1.25)).frame(width:size.choose(24,32,40),height:size.choose(24,32,40)).accessibilityLabel("Loading") }
}
public struct SpanAlert<Content: View>: View {
    @Environment(\.colorScheme) var scheme
    let title: String; let color: SpanColor; let detail: String?; let content:Content
    public init(_ title:String, detail:String? = nil,color:SpanColor = .accent,@ViewBuilder content:()->Content) { self.title = title; self.detail = detail; self.color = color; self.content = content() }
    public var body: some View {
        let p = SpanPalette(dark:scheme == .dark)
        HStack(alignment:.top,spacing:12) { Image(systemName:color == .success ? "checkmark.circle" : color == .danger ? "xmark.octagon" : "info.circle").foregroundStyle(color.label(p)); VStack(alignment:.leading,spacing:6) { SpanText(title,weight:.semibold); if let detail { SpanDescription(detail) }; content }; Spacer(minLength:0) }
            .padding(16).background(color.value(p).opacity(0.12),in:RoundedRectangle(cornerRadius:20))
    }
}
public extension SpanAlert where Content == EmptyView { init(_ title:String,detail:String? = nil,color:SpanColor = .accent) { self.init(title,detail:detail,color:color) { EmptyView() } } }
public struct SpanBottomSheet<Trigger:View, Content:View>: View {
    @Binding var presented: Bool; let trigger:Trigger; let content:Content
    public init(presented:Binding<Bool>,@ViewBuilder trigger:()->Trigger,@ViewBuilder content:()->Content) { self._presented = presented; self.trigger = trigger(); self.content = content() }
    public var body: some View {
        trigger.sheet(isPresented:$presented) {
            ScrollView { VStack(alignment:.leading,spacing:16) { content }.padding(24) }
            #if os(iOS)
                .presentationDetents([.medium,.large]).presentationDragIndicator(.visible)
            #endif
        }
    }
}
public struct SpanDialog<Trigger:View,Content:View>: View {
    @Binding var presented: Bool; let trigger:Trigger; let title:String; let content:Content
    public init(_ title:String,presented:Binding<Bool>,@ViewBuilder trigger:()->Trigger,@ViewBuilder content:()->Content) { self.title = title;self._presented = presented;self.trigger = trigger();self.content = content() }
    public var body: some View { trigger.sheet(isPresented:$presented) { NavigationStack { VStack(alignment:.leading,spacing:16) { SpanText(title,type:.h3); content; Spacer(minLength:0); SpanButton("Close",variant:.secondary,fullWidth:true) { presented = false } }.padding(24) }.frame(minHeight:230) } }
}
public struct SpanPopover<Trigger:View,Content:View>: View {
    @Binding var presented:Bool; let trigger:Trigger; let content:Content
    public init(presented:Binding<Bool>,@ViewBuilder trigger:()->Trigger,@ViewBuilder content:()->Content) { self._presented = presented; self.trigger = trigger();self.content = content() }
    public var body: some View { trigger.popover(isPresented:$presented) { content.padding(20) } }
}
public struct SpanMenu<Content:View,Label:View>:View {
    let content:Content; let label:Label
    public init(@ViewBuilder content:()->Content,@ViewBuilder label:()->Label) { self.content = content();self.label = label() }
    public var body:some View { Menu { content } label: { label } }
}
public struct SpanSubMenu<Content:View>:View {
    let title:String; let content:Content
    public init(_ title:String,@ViewBuilder content:()->Content) { self.title = title;self.content = content() }
    public var body:some View { Menu(title) { content } }
}
public struct SpanPortal<Content:View,Overlay:View>: View {
    @Binding var shown: Bool;let content:Content;let overlay:Overlay
    public init(shown:Binding<Bool>,@ViewBuilder content:()->Content,@ViewBuilder overlay:()->Overlay) { self._shown = shown;self.content = content();self.overlay = overlay() }
    public var body:some View { ZStack { content; if shown { Color.black.opacity(0.2).ignoresSafeArea().onTapGesture { shown = false }; overlay } } }
}
public struct SpanToast<Content:View>: View {
    @Binding var message:String?;let content:Content
    public init(message:Binding<String?>,@ViewBuilder content:()->Content) { self._message = message;self.content = content() }
    public var body:some View {
        ZStack(alignment:.bottom) {
            content
            if let text = message {
                SpanSurface { HStack { Image(systemName:"checkmark.circle"); Text(text); Spacer(); SpanCloseButton { message = nil } } }.padding(16).transition(.move(edge:.bottom).combined(with:.opacity))
            }
        }.animation(.easeInOut,value:message)
    }
}
