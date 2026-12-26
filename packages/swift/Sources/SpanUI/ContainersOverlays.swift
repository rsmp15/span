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
public struct SpanAccordion<Content: View>: View {
    @Binding var expanded: Bool; let title: String; let content: Content
    public init(_ title: String, expanded: Binding<Bool>, @ViewBuilder content: ()->Content) { self.title = title; self._expanded = expanded; self.content = content() }
    public var body: some View {
        SpanSurface { VStack(alignment:.leading,spacing:8) {
            Button { withAnimation(.easeInOut(duration:0.2)) { expanded.toggle() } } label: {
                HStack { SpanText(title,weight:.medium); Spacer(); Image(systemName:"chevron.down").rotationEffect(.degrees(expanded ? 180 : 0)) }.contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityValue(expanded ? "Expanded" : "Collapsed")
            if expanded { content }
        } }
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
