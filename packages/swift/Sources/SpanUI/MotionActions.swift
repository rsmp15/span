// Motion adaptations of beUI Native, MIT (c) 2026 beUI and Saurabh.
// Upstream: https://github.com/starc007/beui-native/tree/2398ef944a08417486b57e2882cb7d887a8b1c3e
import SwiftUI
#if os(iOS)
import UIKit
#else
import AppKit
#endif

/// Reanimated spring constants expressed in SwiftUI's physical spring API.
public enum SpanMotion {
    public static let press = Animation.interpolatingSpring(mass: 0.6, stiffness: 500, damping: 30)
    public static let swap = Animation.interpolatingSpring(mass: 0.55, stiffness: 460, damping: 30)
    public static let layout = Animation.interpolatingSpring(mass: 0.6, stiffness: 360, damping: 32)
    public static let glide = Animation.interpolatingSpring(mass: 0.5, stiffness: 700, damping: 50)
    public static let easeOut = Animation.timingCurve(0.16, 1, 0.3, 1, duration: 0.16)
    public static let fade = Animation.easeOut(duration: 0.15)
}
private struct MotionPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduced
    let disabledAnimation: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed && !reduced && !disabledAnimation ? 0.96 : 1)
            .animation(reduced || disabledAnimation ? nil : SpanMotion.press, value: configuration.isPressed)
    }
}
public struct SpanMotionButton: View {
    public enum Variant: CaseIterable { case filled, secondary, outline, ghost, destructive }
    let title: String, icon: String?, variant: Variant, disabledAnimation: Bool, action: () -> Void
    @Environment(\.colorScheme) private var scheme
    @Environment(\.isEnabled) private var enabled
    public init(_ title: String, icon: String? = nil, variant: Variant = .filled, disableAnimation: Bool = false, action: @escaping () -> Void) {
        self.title = title; self.icon = icon; self.variant = variant; self.disabledAnimation = disableAnimation; self.action = action
    }
    public var body: some View {
        let foreground: Color = variant == .filled || variant == .destructive ? .white : .primary
        let fill: Color = variant == .filled ? .primary : variant == .destructive ? .red : variant == .secondary ? .secondary.opacity(0.15) : .clear
        Button(action: action) {
            HStack(spacing: 8) { if let icon { Image(systemName: icon) }; Text(title).fontWeight(.semibold) }
                .foregroundStyle(variant == .filled && scheme == .dark ? .black : foreground)
                .padding(.horizontal, 16).frame(minHeight: 44)
                .background(fill, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(variant == .outline ? Color.secondary.opacity(0.35) : .clear))
                .contentShape(Rectangle())
        }.buttonStyle(MotionPressStyle(disabledAnimation: disabledAnimation)).opacity(enabled ? 1 : 0.45)
    }
}
public struct SpanMotionStatefulButton: View {
    public enum Status: String { case idle, loading, success, error }
    let title:String
    let status:Status
    let action:()->Void
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(_ title:String,status:Status,action:@escaping()->Void) { self.title = title;self.status = status;self.action = action }
    public var body:some View {
        Button(action:action) {
            HStack(spacing:8) {
                switch status {
                case .idle: Image(systemName:"arrow.right")
                case .loading: ProgressView().controlSize(.small).tint(.white)
                case .success: Image(systemName:"checkmark")
                case .error: Image(systemName:"xmark")
                }
                Text(status == .idle ? title : status == .loading ? "Saving" : status == .success ? "Saved" : "Try again").fontWeight(.semibold)
            }.id(status).transition(reduced ? .identity : .opacity.combined(with:.offset(y:8)))
                .foregroundStyle(.white).padding(.horizontal,16).frame(minHeight:44)
                .background(status == .success ? Color.green : status == .error ? .red : Color.accentColor,in:RoundedRectangle(cornerRadius:12))
        }.buttonStyle(MotionPressStyle(disabledAnimation:false)).disabled(status == .loading)
         .animation(reduced ? nil : SpanMotion.swap,value:status)
    }
}
public struct SpanMotionToggle: View {
    let off: String, on: String, offIcon: String, onIcon: String, tint: Color, disableAnimation: Bool
    @Binding var selected: Bool
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(_ off: String, on: String, offIcon: String, onIcon: String, selected: Binding<Bool>, tint: Color = .accentColor, disableAnimation: Bool = false) {
        self.off = off; self.on = on; self.offIcon = offIcon; self.onIcon = onIcon; self._selected = selected; self.tint = tint; self.disableAnimation = disableAnimation
    }
    public var body: some View {
        Button {
            withAnimation(reduced || disableAnimation ? nil : SpanMotion.swap) { selected.toggle() }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: selected ? onIcon : offIcon).scaleEffect(selected ? 1.12 : 1)
                Text(selected ? on : off).fontWeight(.semibold).id(selected)
                    .transition(reduced || disableAnimation ? .identity : .opacity.combined(with: .offset(y: selected ? 8 : -8)))
            }.foregroundStyle(selected ? tint : Color.primary)
             .padding(.horizontal, 16).frame(minHeight: 44).background(.thinMaterial, in: Capsule()).contentShape(Rectangle())
        }.buttonStyle(MotionPressStyle(disabledAnimation: disableAnimation))
         .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
public struct SpanMotionAddToCart: View {
    @Binding var quantity: Int
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(quantity: Binding<Int>) { _quantity = quantity }
    public var body: some View {
        HStack {
            if quantity == 0 {
                SpanMotionButton("Add to cart", icon: "cart.badge.plus") { withAnimation(reduced ? nil : SpanMotion.layout) { quantity = 1 } }
            } else {
                SpanMotionButton(quantity == 1 ? "Remove" : "−", icon: quantity == 1 ? "trash" : nil, variant: .outline) { withAnimation(reduced ? nil : SpanMotion.layout) { quantity = max(0, quantity - 1) } }.accessibilityLabel("Remove one")
                Text(String(quantity)).monospacedDigit().font(.headline).accessibilityIdentifier("motion-quantity")
                SpanMotionButton("+", variant: .outline) { withAnimation(reduced ? nil : SpanMotion.layout) { quantity += 1 } }.accessibilityLabel("Add one")
            }
        }.animation(reduced ? nil : SpanMotion.layout, value: quantity == 0)
    }
}
public struct SpanMotionBookmarkButton: View {
    @Binding var selected: Bool
    public init(selected: Binding<Bool>) { _selected = selected }
    public var body: some View { SpanMotionToggle("Save", on:"Saved", offIcon:"bookmark", onIcon:"bookmark.fill", selected:$selected) }
}
public struct SpanMotionFollowButton: View {
    @Binding var selected: Bool
    @State private var phase = 0
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(selected: Binding<Bool>) { _selected = selected }
    public var body: some View {
        Button {
            if selected { withAnimation(reduced ? nil : SpanMotion.layout) { selected=false;phase=0 } }
            else if reduced { selected=true }
            else if phase == 0 {
                withAnimation(SpanMotion.swap) { phase=1 }
                Task {
                    try? await Task.sleep(nanoseconds:350_000_000)
                    withAnimation(SpanMotion.swap) { phase=2 }
                    try? await Task.sleep(nanoseconds:250_000_000)
                    withAnimation(SpanMotion.layout) { selected=true;phase=0 }
                }
            }
        } label: {
            Group {
                if phase == 1 { ProgressView().frame(width:44,height:44) }
                else if phase == 2 { Image(systemName:"checkmark").frame(width:44,height:44) }
                else { Text(selected ? "Following" : "Follow").fontWeight(.semibold).padding(.horizontal,16).frame(minHeight:44) }
            }.foregroundStyle(.primary).background(.thinMaterial,in:Capsule()).contentShape(Rectangle())
        }.buttonStyle(MotionPressStyle(disabledAnimation:false)).accessibilityLabel("Follow").accessibilityAddTraits(selected ? .isSelected : [])
    }
}
public struct SpanMotionLikeButton: View {
    @Binding var selected: Bool
    let count:Int?
    @State private var burst=false
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(selected: Binding<Bool>,count:Int? = nil) { _selected = selected;self.count = count }
    public var body: some View {
        Button {
            withAnimation(reduced ? nil : SpanMotion.swap) { selected.toggle();burst = selected && !reduced }
            if burst { Task { try? await Task.sleep(nanoseconds:420_000_000);withAnimation(SpanMotion.fade) { burst=false } } }
        } label: {
            HStack {
                ZStack {
                    Image(systemName:selected ? "heart.fill" : "heart").font(.title2).foregroundStyle(selected ? Color.pink : .primary).scaleEffect(selected ? 1.1 : 1)
                    if burst { ForEach(0..<8,id:\.self) { i in Circle().fill(Color.pink).frame(width:3,height:3).offset(x:CGFloat(cos(Double(i)*Double.pi/4))*19,y:CGFloat(sin(Double(i)*Double.pi/4))*19) } }
                }
                if let count { Text(String(count+(selected ? 1 : 0))).monospacedDigit().id(selected).transition(.opacity.combined(with:.offset(y:8))) }
            }.padding(12).frame(minHeight:44).contentShape(Rectangle())
        }.buttonStyle(MotionPressStyle(disabledAnimation:false)).accessibilityLabel("Like").accessibilityAddTraits(selected ? .isSelected : [])
    }
}
public struct SpanMotionLockToggle: View {
    @Binding var selected: Bool
    public init(locked: Binding<Bool>) { _selected = locked }
    public var body: some View { SpanMotionToggle("Unlocked", on:"Locked", offIcon:"lock.open", onIcon:"lock.fill", selected:$selected) }
}
public struct SpanMotionMuteToggle: View {
    @Binding var selected: Bool
    public init(muted: Binding<Bool>) { _selected = muted }
    public var body: some View { SpanMotionToggle("Sound on", on:"Muted", offIcon:"speaker.wave.2", onIcon:"speaker.slash.fill", selected:$selected) }
}
public struct SpanMotionNotificationBell: View {
    @Binding var count:Int
    @State private var rotation = 0.0
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(count:Binding<Int>) { _count = count }
    public var body:some View {
        Button { count = 0 } label: {
            ZStack(alignment:.topTrailing) {
                Image(systemName:"bell").font(.system(size:30)).rotationEffect(.degrees(rotation),anchor:.top)
                    .frame(width:52,height:52)
                if count > 0 { Text(count > 9 ? "9+" : String(count)).font(.caption2.weight(.bold)).foregroundStyle(.white).padding(5).background(.red,in:Circle()).transition(.scale) }
            }.contentShape(Rectangle())
        }.buttonStyle(MotionPressStyle(disabledAnimation:false)).accessibilityLabel("Notifications").accessibilityValue("\(count) unread")
            .animation(reduced ? nil : SpanMotion.swap,value:count)
            .onChange(of:count) { _ in
                guard count > 0 && !reduced else { return }
                withAnimation(.easeInOut(duration:0.07).repeatCount(5,autoreverses:true)) { rotation = 15 }
                Task { try? await Task.sleep(nanoseconds:700_000_000);withAnimation(SpanMotion.press) { rotation = 0 } }
            }
    }
}
public struct SpanMotionUpvoteButton: View {
    @Binding var selected: Bool
    let count: Int
    public init(selected: Binding<Bool>, count:Int) { _selected = selected; self.count = count }
    public var body: some View { SpanMotionToggle("\(count)", on:"\(count + 1)", offIcon:"arrow.up", onIcon:"arrow.up.circle.fill", selected:$selected) }
}
public struct SpanMotionCopyButton: View {
    let value: String
    @State private var copied = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(_ value: String) { self.value = value }
    public var body: some View {
        SpanMotionButton(copied ? "Copied" : "Copy", icon: copied ? "checkmark" : "doc.on.doc", variant:.outline) {
            #if os(iOS)
            UIPasteboard.general.string = value
            #else
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(value, forType:.string)
            #endif
            withAnimation(reduced ? nil : SpanMotion.swap) { copied = true }
            Task { try? await Task.sleep(nanoseconds:1_600_000_000); withAnimation(reduced ? nil : SpanMotion.swap) { copied = false } }
        }
    }
}
public struct SpanMotionExpandableControl: View {
    @Binding var expanded: Bool
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(expanded: Binding<Bool>) { _expanded = expanded }
    public var body: some View {
        Button { withAnimation(reduced ? nil : SpanMotion.layout) { expanded.toggle() } } label: {
            HStack(spacing:8) { Image(systemName:"plus").rotationEffect(.degrees(expanded ? 45 : 0)); if expanded { Text("New item").transition(.opacity.combined(with:.move(edge:.leading))) } }
                .font(.headline).padding(14).foregroundStyle(.primary).background(.thinMaterial,in:Capsule())
        }.buttonStyle(MotionPressStyle(disabledAnimation:false)).accessibilityLabel("New item").accessibilityValue(expanded ? "Expanded" : "Collapsed")
    }
}
public struct SpanMotionStarRating: View {
    @Binding var value: Int
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(value: Binding<Int>) { _value = value }
    public var body: some View {
        HStack(spacing:6) { ForEach(1...5,id:\.self) { i in
            Button { withAnimation(reduced ? nil : SpanMotion.swap) { value = i } } label: {
                Image(systemName:i <= value ? "star.fill" : "star").foregroundStyle(i <= value ? Color.orange : .secondary)
                    .font(.title2).frame(minWidth:44,minHeight:44).scaleEffect(i == value && !reduced ? 1.12 : 1)
            }.buttonStyle(MotionPressStyle(disabledAnimation:false)).accessibilityLabel("\(i) stars")
        } }.accessibilityValue("\(value) of 5")
    }
}
public struct SpanMotionSlideButton: View {
    let title: String, action: () -> Void
    @State private var x: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(_ title: String, action: @escaping () -> Void) { self.title = title; self.action = action }
    public var body: some View {
        GeometryReader { proxy in
            let limit = max(1, proxy.size.width - 52)
            ZStack(alignment:.leading) {
                Capsule().fill(.thinMaterial)
                Text(title).font(.subheadline.weight(.semibold)).frame(maxWidth:.infinity)
                Circle().fill(Color.accentColor).frame(width:44,height:44).overlay(Image(systemName:"chevron.right").foregroundStyle(.white)).offset(x:x + 4)
                    .gesture(DragGesture().onChanged { x = min(max(0,$0.translation.width),limit) }.onEnded { _ in
                        if x >= limit * 0.8 { action() }
                        withAnimation(reduced ? nil : SpanMotion.glide) { x = 0 }
                    })
            }
        }.frame(height:52).accessibilityElement(children:.ignore).accessibilityLabel(title).accessibilityAddTraits(.isButton).accessibilityAction { action() }
    }
}
