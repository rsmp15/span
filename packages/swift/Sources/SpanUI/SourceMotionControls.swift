import SwiftUI
import Foundation

// Native SwiftUI controls independently adapted from the source geometry and
// animation constants at Apache-2.0 HeroUI Native
// 13a45304e1996711ab0dc15f700d24d2027a5b6a. The native runtime and fonts
// are intentionally real; this is not a claim of frame-perfect parity.
enum SpanCoreControlMotion {
    static let pressDuration = 0.3
    static let highlightDuration = 0.2
    static let switchPressDuration = 0.15
    static let switchColorDuration = 0.175
    static let switchWidth: CGFloat = 48
    static let switchHeight: CGFloat = 24
    static let switchThumbWidth: CGFloat = 28
    static let switchThumbHeight: CGFloat = 20
    static let switchInset: CGFloat = 2
    static let sliderThumbWidth: CGFloat = 28
    static let sliderTrackHeight: CGFloat = 20
    static let switchTravel = Animation.interpolatingSpring(mass: 2, stiffness: 1600, damping: 120, initialVelocity: 0)
    static let sliderScale = Animation.interpolatingSpring(mass: 0.5, stiffness: 200, damping: 15, initialVelocity: 0)
    static let tabsIndicator = Animation.interpolatingSpring(mass: 4, stiffness: 1200, damping: 120, initialVelocity: 0)
    static let selectIndicator = Animation.interpolatingSpring(mass: 4, stiffness: 1000, damping: 140, initialVelocity: 0)

    static func pressedScale(width: CGFloat) -> Double {
        1 - 0.015 * (width > 0 ? 300 / Double(width) : 1)
    }
    static func normalizedSliderValue(at location: CGFloat, width: CGFloat,
                                      minimum: Double, maximum: Double, step: Double) -> Double {
        guard maximum > minimum else { return minimum }
        let effective = max(1, width - sliderThumbWidth)
        let fraction = min(1, max(0, (location-sliderThumbWidth/2)/effective))
        let raw = minimum + Double(fraction)*(maximum-minimum)
        return min(maximum, max(minimum, minimum + ((raw-minimum)/max(step,0.000001)).rounded()*max(step,0.000001)))
    }
}

private struct SpanMeasuredControlWidth: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value,nextValue()) }
}

/// Native ButtonStyle presentation with source-matched width coefficient and
/// independent time-domain scale/highlight. Button text remains above the
/// highlight layer when supplied with a separate surface.
struct SpanSourcePressPresentation<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reducedMotion
    @Environment(\.isEnabled) private var enabled
    let pressed: Bool
    let feedback: SpanFeedback
    let radius: CGFloat
    let surface: Color?
    let border: Color?
    let highlight: Color?
    let label: Content
    @State private var width: CGFloat = 0
    @State private var scale = SpanNativeTween.settled(1, at: Date())
    @State private var opacity = SpanNativeTween.settled(0, at: Date())
    @State private var revision = UUID()
    @State private var animating = false

    init(pressed:Bool,feedback:SpanFeedback,radius:CGFloat,surface:Color?,border:Color?,highlight:Color?,label:Content) {
        self.pressed=pressed; self.feedback=feedback; self.radius=radius
        self.surface=surface; self.border=border; self.highlight=highlight; self.label=label
    }
    var isAnimated: Bool { enabled && feedback != .none && !reducedMotion }
    private var highlights: Bool { feedback == .scaleHighlight || feedback == .scaleRipple }
    private func update() {
        let now = Date()
        if isAnimated {
            scale = scale.retarget(pressed ? SpanCoreControlMotion.pressedScale(width: width) : 1,
                                   at: now, duration: SpanCoreControlMotion.pressDuration, easing: .easeOut)
            opacity = opacity.retarget(pressed && highlights ? (highlight == nil ? 0.1 : 1) : 0,
                                       at: now, duration: SpanCoreControlMotion.highlightDuration)
            animating = true
        } else { scale = .settled(1, at: now); opacity = .settled(0, at: now); animating = false }
        revision = UUID()
    }
    var body: some View {
        TimelineView(.animation(paused: !animating || !isAnimated)) { context in
            let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
            let color = highlight ?? Color(spanRGB: scheme == .dark ? 0xD4D4D8 : 0x3F3F46)
            // A paused TimelineView may retain its last scheduled date. Never
            // render a stale in-flight sample after native press release.
            // While active, sample actual elapsed presentation time; once
            // settled, use the current native ButtonStyle configuration.
            let t = max(context.date, Date())
            let alpha = !isAnimated ? 0 : animating ? opacity.value(at: t) :
                (pressed && highlights ? (highlight == nil ? 0.1 : 1) : 0)
            let scaleValue = !isAnimated ? 1 : animating ? scale.value(at: t) :
                (pressed ? SpanCoreControlMotion.pressedScale(width: width) : 1)
            label
                .background(GeometryReader { proxy in Color.clear.preference(key: SpanMeasuredControlWidth.self, value: proxy.size.width) })
                .background {
                    if let surface {
                        shape.fill(surface).overlay(shape.fill(color.opacity(alpha)))
                    }
                }
                .overlay(shape.strokeBorder(border ?? .clear, lineWidth: border == nil ? 0 : 1).allowsHitTesting(false))
                .overlay {
                    if surface == nil {
                        shape.fill(color.opacity(alpha)).allowsHitTesting(false)
                    }
                }
                .scaleEffect(CGFloat(scaleValue))
                .transaction { $0.animation = nil }
        }
        .onPreferenceChange(SpanMeasuredControlWidth.self) { value in
            if width != value { width = value; if pressed { update() } }
        }
        .onChange(of: pressed) { _ in update() }
        .onChange(of: isAnimated) { _ in update() }
        .task(id: revision) {
            guard animating && isAnimated else { return }
            let delay = max(0,max(scale.deadline,opacity.deadline).timeIntervalSinceNow+0.04)
            try? await Task.sleep(nanoseconds: UInt64(delay*1_000_000_000))
            if !Task.isCancelled {
                let now = Date()
                scale = .settled(pressed ? SpanCoreControlMotion.pressedScale(width: width) : 1, at: now)
                opacity = .settled(pressed && highlights ? (highlight == nil ? 0.1 : 1) : 0, at: now)
                animating = false
            }
        }
    }
}

private struct SpanSwitchPress: AnimatableModifier {
    var progress: Double
    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }
    func body(content: Content) -> some View {
        content.scaleEffect(CGFloat(1-0.04*SpanNativeEasing.quadraticInOut.progress(progress)))
    }
}

/// Actual 48×24 native SwiftUI toggle presentation with independently animated
/// 28×20 thumb, RTL-aware logical travel, and source spring.
private struct SpanSourceSwitchVisual: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.layoutDirection) private var direction
    @Environment(\.accessibilityReduceMotion) private var reducedMotion
    let isOn: Bool
    let pressed: Bool
    let animationEnabled: Bool
    var motion: Bool { animationEnabled && !reducedMotion }
    var body: some View {
        let p = SpanPalette(dark: scheme == .dark)
        let width=SpanCoreControlMotion.switchWidth, height=SpanCoreControlMotion.switchHeight
        let thumbWidth=SpanCoreControlMotion.switchThumbWidth, thumbHeight=SpanCoreControlMotion.switchThumbHeight
        let start=SpanCoreControlMotion.switchInset
        let center = (isOn ? width-start-thumbWidth/2 : start+thumbWidth/2)
        let physical = direction == .rightToLeft ? width-center : center
        return ZStack(alignment: .topLeading) {
            Capsule().fill(isOn ? p.accent : p.neutral)
                .animation(motion ? .timingCurve(0.25,0.1,0.25,1,duration: SpanCoreControlMotion.switchColorDuration) : nil, value: isOn)
            Capsule().fill(isOn ? p.snow : .white)
                .animation(motion ? .timingCurve(0.25,0.1,0.25,1,duration: SpanCoreControlMotion.switchColorDuration) : nil, value: isOn)
                .frame(width: thumbWidth,height: thumbHeight)
                .shadow(color:.black.opacity(scheme == .dark ? 0.4 : 0.04),radius:1,x:0,y:1)
                .position(x:physical,y:height/2)
                .animation(motion ? SpanCoreControlMotion.switchTravel : nil,value:isOn)
        }.frame(width:width,height:height).clipShape(Capsule())
         .modifier(SpanSwitchPress(progress: motion && pressed ? 1 : 0))
         .animation(motion ? .linear(duration:SpanCoreControlMotion.switchPressDuration) : nil,value:pressed)
    }
}

struct SpanSourceToggleStyle: ToggleStyle {
    @Environment(\.isEnabled) private var enabled
    let showLabel: Bool
    let animationEnabled: Bool
    let accessibilityTitle: String?
    init(showLabel:Bool,animationEnabled:Bool,accessibilityTitle:String?) {
        self.showLabel=showLabel; self.animationEnabled=animationEnabled; self.accessibilityTitle=accessibilityTitle
    }
    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            configuration.label
        }
        .buttonStyle(SpanSourceToggleButtonStyle(isOn:configuration.isOn,showLabel:showLabel,
                    animationEnabled:animationEnabled))
        .opacity(enabled ? 1 : 0.5)
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) {
                if let accessibilityTitle { Text(accessibilityTitle) } else { configuration.label }
            }.toggleStyle(.switch).disabled(!enabled)
        }
    }
}
private struct SpanSourceToggleButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) var enabled
    let isOn: Bool
    let showLabel: Bool
    let animationEnabled: Bool
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 12) {
            if showLabel { configuration.label; Spacer(minLength: 0) }
            SpanSourceSwitchVisual(isOn:isOn,pressed:enabled && configuration.isPressed,animationEnabled:animationEnabled)
        }.contentShape(Rectangle().inset(by: -6))
    }
}

/// Native single-value slider matching the source's 20pt track and 28pt
/// effective thumb width. Gesture mapping uses effective track width and
/// actual pointer position; no visual playback or state simulation.
struct SpanSourceSlider: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.layoutDirection) private var direction
    @Environment(\.accessibilityReduceMotion) private var reducedMotion
    @Environment(\.isEnabled) private var enabled
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let animationEnabled: Bool
    let accessibilityTitle: String
    @State private var dragging = false
    @State private var startValue = 0.0
    @State private var dragFromThumb = false

    init(value:Binding<Double>,range:ClosedRange<Double>,step:Double,animationEnabled:Bool,accessibilityTitle:String) {
        self._value=value; self.range=range; self.step=step
        self.animationEnabled=animationEnabled; self.accessibilityTitle=accessibilityTitle
    }
    var motion: Bool { animationEnabled && !reducedMotion }
    private func fraction(_ value: Double) -> CGFloat {
        guard range.upperBound>range.lowerBound else { return 0 }
        return CGFloat(min(1,max(0,(value-range.lowerBound)/(range.upperBound-range.lowerBound))))
    }
    private func update(_ value: DragGesture.Value,width:CGFloat) {
        let logicalStart = direction == .rightToLeft ? width-value.startLocation.x : value.startLocation.x
        let logicalPosition = direction == .rightToLeft ? width-value.location.x : value.location.x
        let half=SpanCoreControlMotion.sliderThumbWidth/2
        let effective=max(1,width-SpanCoreControlMotion.sliderThumbWidth)
        if !dragging {
            startValue=self.value
            dragFromThumb=abs(logicalStart-(half+fraction(startValue)*effective))<=half+4
            dragging=true
        }
        let logicalTarget=dragFromThumb ? half+fraction(startValue)*effective+(logicalPosition-logicalStart) : logicalPosition
        self.value=SpanCoreControlMotion.normalizedSliderValue(at:logicalTarget,width:width,
                     minimum:range.lowerBound,maximum:range.upperBound,step:step)
    }
    var body:some View {
        let p=SpanPalette(dark:scheme == .dark)
        return GeometryReader { geo in
            let width=geo.size.width, thumb=SpanCoreControlMotion.sliderThumbWidth
            let track=SpanCoreControlMotion.sliderTrackHeight, effective=max(0,width-thumb)
            let center=thumb/2+fraction(value)*effective
            let fillWidth=thumb+fraction(value)*effective
            ZStack(alignment:.topLeading) {
                RoundedRectangle(cornerRadius:12,style:.continuous).fill(p.neutral)
                RoundedRectangle(cornerRadius:12,style:.continuous).fill(p.accent)
                    .frame(width:fillWidth,height:track).position(x:direction == .rightToLeft ? width-fillWidth/2 : fillWidth/2,y:track/2)
                RoundedRectangle(cornerRadius:12,style:.continuous).fill(p.accent)
                    .overlay {
                        RoundedRectangle(cornerRadius:12,style:.continuous).fill(p.snow)
                            .padding(2).shadow(color:.black.opacity(scheme == .dark ? 0.4 : 0.04),radius:1,x:0,y:1)
                            .scaleEffect(dragging ? 0.9 : 1)
                            .animation(motion ? SpanCoreControlMotion.sliderScale : nil,value:dragging)
                    }
                    .frame(width:thumb,height:track).position(x:direction == .rightToLeft ? width-center : center,y:track/2)
            }.contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance:0)
                .onChanged { event in if enabled { update(event,width:width) } }
                .onEnded { _ in dragging=false })
        }.frame(height:SpanCoreControlMotion.sliderTrackHeight)
         .opacity(enabled ? 1 : 0.5)
         .accessibilityRepresentation {
             Slider(value:$value,in:range,step:max(step,0.000001)) { Text(accessibilityTitle) }.disabled(!enabled)
         }
    }
}

private struct SpanTabFrames: PreferenceKey {
    static var defaultValue:[String:CGRect]=[:]
    static func reduce(value:inout [String:CGRect],nextValue:()->[String:CGRect]) { value.merge(nextValue(),uniquingKeysWith:{_,new in new}) }
}

/// Native measured, unequal-width tab trigger row. The active indicator
/// moves and resizes independently of the static button layout.
struct SpanSourceTabs: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reducedMotion
    @Binding var selected:String
    let tabs:[String]
    let animationEnabled:Bool
    let accessibilityTitles:[String:String]
    @Namespace private var space
    @State private var frames:[String:CGRect]=[:]

    init(selected:Binding<String>,tabs:[String],animationEnabled:Bool,accessibilityTitles:[String:String]) {
        self._selected=selected; self.tabs=tabs; self.animationEnabled=animationEnabled
        self.accessibilityTitles=accessibilityTitles
    }
    var body:some View {
        let p=SpanPalette(dark:scheme == .dark), motion=animationEnabled && !reducedMotion
        let segment=Color(spanRGB:scheme == .dark ? 0x46464C : 0xFFFFFF)
        return HStack(spacing:4) {
            ForEach(tabs,id:\.self) { name in
                Button { selected=name } label: {
                    Text(name).font(.system(size:16,weight:.medium))
                        .foregroundStyle(selected == name ? p.foreground : p.muted)
                        .padding(.horizontal,12).padding(.vertical,6)
                        .background(GeometryReader { geo in
                            Color.clear.preference(key:SpanTabFrames.self,value:[name:geo.frame(in:.named(space))])
                        })
                }.buttonStyle(.plain)
                 .accessibilityLabel(accessibilityTitles[name] ?? name)
                 .accessibilityAddTraits(selected == name ? .isSelected : [])
            }
        }.padding(3)
         .background(alignment:.topLeading) {
             ZStack(alignment:.topLeading) {
                 RoundedRectangle(cornerRadius:24,style:.continuous).fill(p.fill)
                 if let rect=frames[selected] {
                     RoundedRectangle(cornerRadius:24,style:.continuous).fill(segment)
                         .frame(width:rect.width,height:rect.height)
                         .shadow(color:p.surface.opacity(0.25),radius:1,x:0,y:1)
                         .offset(x:rect.minX,y:rect.minY)
                         .animation(motion ? SpanCoreControlMotion.tabsIndicator : nil,value:selected)
                 }
             }.allowsHitTesting(false)
         }
         .coordinateSpace(name:space).onPreferenceChange(SpanTabFrames.self) { frames=$0 }
         .frame(maxWidth:.infinity,alignment:.leading)
    }
}

private struct SpanSourceSelectChevron: Shape {
    func path(in rect:CGRect)->Path {
        let w=rect.width/24,h=rect.height/24
        var p=Path()
        p.move(to:CGPoint(x:5.25*w,y:9*h)); p.addLine(to:CGPoint(x:12*w,y:15.75*h)); p.addLine(to:CGPoint(x:18.75*w,y:9*h))
        return p
    }
}

/// Uses SwiftUI's actual accessible native popover presentation with a
/// source-backed animated trigger chevron. Compact older iOS can adapt the
/// native popover to a sheet; the native chrome can differ from the RN portal.
struct SpanSourceSelect: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reducedMotion
    @Environment(\.isEnabled) private var enabled
    @Binding var selection:String
    @Binding var isOpen:Bool
    let options:[String]
    let placeholder:String
    let animationEnabled:Bool
    let accessibilityTitle:String?
    let optionAccessibilityTitles:[String:String]
    @State private var triggerWidth:CGFloat=0

    init(selection:Binding<String>,isOpen:Binding<Bool>,options:[String],placeholder:String,
         animationEnabled:Bool,accessibilityTitle:String?,optionAccessibilityTitles:[String:String]) {
        self._selection=selection; self._isOpen=isOpen; self.options=options; self.placeholder=placeholder
        self.animationEnabled=animationEnabled; self.accessibilityTitle=accessibilityTitle
        self.optionAccessibilityTitles=optionAccessibilityTitles
    }
    private var choices: some View {
        let p=SpanPalette(dark:scheme == .dark)
        return VStack(alignment:.leading,spacing:0) {
            ForEach(options,id:\.self) { option in
                Button { selection=option; isOpen=false } label: {
                    HStack(spacing:8) {
                        Text(option).font(.system(size:16,weight:.medium)).foregroundStyle(p.foreground)
                        Spacer(minLength:0)
                        if selection==option { Image(systemName:"checkmark").font(.system(size:16)).foregroundStyle(p.foreground) }
                    }.padding(.horizontal,8).padding(.vertical,12).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityLabel(optionAccessibilityTitles[option] ?? option)
                 .accessibilityAddTraits(option==selection ? .isSelected : [])
            }
        }.padding(12).frame(width:max(160,triggerWidth-24))
    }
    @ViewBuilder private var nativePopover: some View {
        #if os(iOS)
        if #available(iOS 16.4,*) { choices.presentationCompactAdaptation(.popover) }
        else { choices }
        #else
        choices
        #endif
    }
    var body: some View {
        let p=SpanPalette(dark:scheme == .dark)
        let text=selection.isEmpty ? placeholder : selection
        return Button { isOpen.toggle() } label: {
            HStack(spacing:12) {
                Text(text).font(.system(size:16)).foregroundStyle(selection.isEmpty ? p.muted : p.foreground)
                Spacer(minLength:0)
                SpanSourceSelectChevron().stroke(p.foreground,style:StrokeStyle(lineWidth:1.5,lineCap:.round,lineJoin:.round))
                    .frame(width:16,height:16).rotationEffect(.degrees(isOpen ? -180 : 0))
                    .animation(animationEnabled && !reducedMotion ? SpanCoreControlMotion.selectIndicator : nil,value:isOpen)
            }.padding(.horizontal,16).padding(.vertical,12).frame(maxWidth:.infinity)
             .background(p.surface,in:RoundedRectangle(cornerRadius:14,style:.continuous))
             .shadow(color:.black.opacity(scheme == .dark ? 0.4 : 0.04),radius:1,x:0,y:1)
             .background(GeometryReader{ geo in Color.clear.preference(key:SpanMeasuredControlWidth.self,value:geo.size.width) })
             .contentShape(Rectangle())
        }.buttonStyle(.plain).opacity(enabled ? 1 : 0.5)
         .accessibilityLabel(accessibilityTitle ?? text)
         .accessibilityValue(isOpen ? "Open " + text : "Closed " + text)
         .onPreferenceChange(SpanMeasuredControlWidth.self) { triggerWidth=$0 }
         .popover(isPresented:$isOpen,attachmentAnchor:.rect(.bounds),arrowEdge:.top) { nativePopover }
    }
}
