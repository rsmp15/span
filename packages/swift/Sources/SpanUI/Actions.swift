import SwiftUI

/// Default HeroUI Native semantic colors at 13a45304, converted to sRGB.
/// This SwiftUI implementation is independent; system fonts and animation differ.
public struct SpanPalette {
    public let dark: Bool
    public init(dark: Bool = false) { self.dark = dark }
    public var background: Color { Color(spanRGB: dark ? 0x060607 : 0xf5f5f5) }
    public var foreground: Color { Color(spanRGB: dark ? 0xfcfcfc : 0x18181b) }
    public var surface: Color { Color(spanRGB: dark ? 0x18181b : 0xffffff) }
    public var secondary: Color { Color(spanRGB: dark ? 0x232325 : 0xefeff0) }
    public var tertiary: Color { Color(spanRGB: dark ? 0x262728 : 0xeaeaeb) }
    public var neutral: Color { Color(spanRGB: dark ? 0x27272a : 0xebebec) }
    public var border: Color { Color(spanRGB: dark ? 0x28282c : 0xdedee0) }
    public var muted: Color { Color(spanRGB: dark ? 0x9f9fa9 : 0x71717a) }
    public var separator: Color { Color(spanRGB: dark ? 0x47474b : 0xaaaaad) }
    public var accent: Color { Color(spanRGB: 0x0485f7) }
    public var success: Color { Color(spanRGB: 0x17c964) }
    public var warning: Color { Color(spanRGB: dark ? 0xf7b750 : 0xf5a524) }
    public var danger: Color { Color(spanRGB: dark ? 0xdb3b3e : 0xff383c) }
    public var snow: Color { Color(spanRGB: 0xfcfcfc) }
    public var fill: Color { foreground.opacity(dark ? 0.09 : 0.045) }
}
public extension Color {
    init(spanRGB rgb: UInt32) { self.init(red: Double((rgb >> 16) & 255) / 255, green: Double((rgb >> 8) & 255) / 255, blue: Double(rgb & 255) / 255) }
}
public enum SpanSize: String, CaseIterable {
    case sm, md, lg
    public func choose(_ small: CGFloat, _ medium: CGFloat, _ large: CGFloat) -> CGFloat {
        switch self { case .sm: return small; case .md: return medium; case .lg: return large }
    }
    public var buttonHeight: CGFloat { choose(40,48,56) }
}
public enum SpanColor: String, CaseIterable {
    case accent, neutral, success, warning, danger
    public func value(_ p: SpanPalette) -> Color {
        switch self { case .accent: return p.accent; case .neutral: return p.neutral; case .success: return p.success; case .warning: return p.warning; case .danger: return p.danger }
    }
    public func label(_ p: SpanPalette, strong: Bool = false) -> Color {
        if self == .neutral { return p.foreground }
        if strong { return (self == .accent || self == .danger) ? p.snow : Color(spanRGB: 0x18181b) }
        return value(p)
    }
}
public enum SpanButtonVariant: String, CaseIterable { case primary, secondary, tertiary, outline, ghost, danger, dangerSoft }
public enum SpanFeedback: String, CaseIterable { case scaleHighlight, scaleRipple, scale, none }

public struct SpanPressStyle: ButtonStyle {
    let feedback: SpanFeedback
    let radius: CGFloat
    let surface: Color?
    let border: Color?
    let highlight: Color?
    public init(feedback: SpanFeedback = .scaleHighlight, radius: CGFloat = 24,
                surface: Color? = nil, border: Color? = nil, highlight: Color? = nil) {
        self.feedback = feedback; self.radius = radius
        self.surface=surface; self.border=border; self.highlight=highlight
    }
    public func makeBody(configuration: Configuration) -> some View {
        SpanSourcePressPresentation(pressed:configuration.isPressed,feedback:feedback,radius:radius,
                                    surface:surface,border:border,highlight:highlight,label:configuration.label)
    }
}
public struct SpanPressableFeedback<Content: View>: View {
    let feedback: SpanFeedback; let action: () -> Void; let content: Content
    public init(feedback: SpanFeedback = .scaleHighlight, action: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.feedback = feedback; self.action = action; self.content = content()
    }
    public var body: some View { Button(action: action) { content }.buttonStyle(SpanPressStyle(feedback: feedback)) }
}
public struct SpanButton<Label: View>: View {
    @Environment(\.colorScheme) var scheme
    @Environment(\.isEnabled) var enabled
    let variant: SpanButtonVariant; let size: SpanSize; let iconOnly: Bool; let fullWidth: Bool
    let feedback: SpanFeedback; let action: () -> Void; let label: Label
    public init(variant: SpanButtonVariant = .primary, size: SpanSize = .md, iconOnly: Bool = false, fullWidth: Bool = false, feedback: SpanFeedback = .scaleHighlight, action: @escaping () -> Void, @ViewBuilder label: () -> Label) {
        self.variant = variant; self.size = size; self.iconOnly = iconOnly; self.fullWidth = fullWidth; self.feedback = feedback; self.action = action; self.label = label()
    }
    var palette: SpanPalette { SpanPalette(dark: scheme == .dark) }
    var background: Color {
        switch variant { case .primary: return palette.accent; case .secondary, .tertiary: return palette.neutral; case .danger: return palette.danger; case .dangerSoft: return palette.danger.opacity(0.15); default: return .clear }
    }
    var foreground: Color {
        switch variant { case .primary, .danger: return palette.snow; case .secondary: return Color(spanRGB:scheme == .dark ? 0x509FFA : 0x1A6EC6); case .dangerSoft: return palette.danger; default: return palette.foreground }
    }
    private var hoverColor: Color {
        let defaultHover=Color(spanRGB:scheme == .dark ? 0x2E2E31 : 0xE1E1E2)
        switch variant {
        case .primary: return Color(spanRGB:0x3592F9)
        case .secondary,.tertiary: return defaultHover
        case .outline,.ghost: return defaultHover.opacity(0.3)
        case .danger: return Color(spanRGB:scheme == .dark ? 0xE15451 : 0xFF5551)
        case .dangerSoft: return palette.danger.opacity(0.2)
        }
    }
    public var body: some View {
        let radius = size.choose(24,24,32)
        Button(action: action) {
            label.font(.system(size: size.choose(14,16,18), weight: .medium)).foregroundStyle(foreground)
                .padding(.horizontal, iconOnly ? 0 : size.choose(14,16,20))
                .frame(width: iconOnly ? size.buttonHeight : nil, height: size.buttonHeight)
                .frame(maxWidth: fullWidth ? .infinity : nil)
                .contentShape(Rectangle())
        }.buttonStyle(SpanPressStyle(feedback:feedback,radius:radius,surface:background,
                       border:variant == .outline ? palette.border : nil,highlight:hoverColor)).opacity(enabled ? 1 : 0.5)
    }
}
public extension SpanButton where Label == Text {
    init(_ title: String, variant: SpanButtonVariant = .primary, size: SpanSize = .md, fullWidth: Bool = false, feedback: SpanFeedback = .scaleHighlight, action: @escaping () -> Void) {
        self.init(variant: variant, size: size, fullWidth: fullWidth, feedback: feedback, action: action) { Text(title) }
    }
}
public struct SpanCloseButton: View {
    @Environment(\.colorScheme) var scheme
    let action: () -> Void
    public init(action: @escaping () -> Void) { self.action = action }
    public var body: some View {
        Button(action: action) { Image(systemName: "xmark").font(.system(size: 18)).foregroundStyle(SpanPalette(dark: scheme == .dark).muted).frame(width: 32, height: 32).background(SpanPalette(dark: scheme == .dark).neutral, in: Circle()) }
            .buttonStyle(SpanPressStyle()).accessibilityLabel("Close")
    }
}
public struct SpanLinkButton: View {
    @Environment(\.colorScheme) var scheme
    let title: String; let underline: Bool; let action: () -> Void
    public init(_ title: String, underline: Bool = false, action: @escaping () -> Void) { self.title = title; self.underline = underline; self.action = action }
    public var body: some View { Button(action: action) { Text(title).font(.system(size: 16, weight: .medium)).underline(underline).foregroundStyle(SpanPalette(dark: scheme == .dark).foreground) }.buttonStyle(SpanPressStyle(feedback: .scale)) }
}
public enum SpanTextType: String, CaseIterable {
    case h1,h2,h3,h4,h5,h6,body,bodySm,bodyXs,code
    public var size: CGFloat { switch self { case .h1: return 36; case .h2: return 30; case .h3: return 24; case .h4: return 20; case .h5: return 18; case .h6, .body: return 16; case .bodySm, .code: return 14; case .bodyXs: return 12 } }
    public var heading: Bool { [.h1,.h2,.h3,.h4,.h5,.h6].contains(self) }
}
public struct SpanText: View {
    @Environment(\.colorScheme) var scheme
    let value: String; let type: SpanTextType; let muted: Bool; let weight: Font.Weight?
    public init(_ value: String, type: SpanTextType = .body, muted: Bool = false, weight: Font.Weight? = nil) { self.value = value; self.type = type; self.muted = muted; self.weight = weight }
    public var body: some View {
        let p = SpanPalette(dark: scheme == .dark)
        Text(value).font(.system(size: type.size, weight: weight ?? (type.heading ? .semibold : .regular), design: type == .code ? .monospaced : .default))
            .foregroundStyle(muted ? p.muted : p.foreground)
            .padding(.horizontal, type == .code ? 6 : 0).padding(.vertical, type == .code ? 2 : 0)
            .background(type == .code ? p.neutral : .clear, in: RoundedRectangle(cornerRadius: 6))
            .accessibilityAddTraits(type.heading ? .isHeader : [])
    }
}
public struct SpanDescription: View {
    @Environment(\.colorScheme) var scheme
    let value: String; let invalid: Bool; let disabled: Bool
    public init(_ value: String, invalid: Bool = false, disabled: Bool = false) { self.value = value; self.invalid = invalid; self.disabled = disabled }
    public var body: some View { let p = SpanPalette(dark: scheme == .dark); Text(value).font(.system(size: 14)).foregroundStyle(invalid ? p.danger : p.muted).opacity(disabled ? 0.5 : 1) }
}
public struct SpanAvatar: View {
    @Environment(\.colorScheme) var scheme
    let initials: String?; let url: URL?; let size: SpanSize; let color: SpanColor; let soft: Bool
    public init(initials: String? = nil, url: URL? = nil, size: SpanSize = .md, color: SpanColor = .accent, soft: Bool = false) { self.initials = initials; self.url = url; self.size = size; self.color = color; self.soft = soft }
    var fallback: some View {
        Group { if let initials { Text(initials).font(.system(size: size.choose(12,14,16), weight: .medium)) } else { Image(systemName: "person").font(.system(size: size.choose(20,24,32))) } }
            .foregroundStyle(color.label(SpanPalette(dark: scheme == .dark)))
    }
    public var body: some View {
        let p = SpanPalette(dark: scheme == .dark)
        Group { if let url { AsyncImage(url: url) { phase in if let image = phase.image { image.resizable().scaledToFill() } else { fallback } } } else { fallback } }
            .frame(width: size.choose(40,48,64), height: size.choose(40,48,64))
            .background(soft && color != .neutral ? color.value(p).opacity(0.15) : p.neutral).clipShape(Circle())
    }
}
public enum SpanChipVariant: String, CaseIterable { case primary, secondary, tertiary, soft }
public struct SpanChip: View {
    @Environment(\.colorScheme) var scheme
    let title: String; let size: SpanSize; let variant: SpanChipVariant; let color: SpanColor; let icon: String?
    public init(_ title: String, size: SpanSize = .md, variant: SpanChipVariant = .primary, color: SpanColor = .accent, icon: String? = nil) {
        self.title = title; self.size = size; self.variant = variant; self.color = color; self.icon = icon
    }
    public var body: some View {
        let p = SpanPalette(dark: scheme == .dark)
        let bg: Color = variant == .primary ? color.value(p) : variant == .secondary ? p.neutral : variant == .soft ? (color == .neutral ? p.neutral : color.value(p).opacity(0.15)) : .clear
        HStack(spacing: 4) { if let icon { Image(systemName: icon) }; Text(title) }
            .font(.system(size: size.choose(12,14,16), weight: .medium)).foregroundStyle(color.label(p, strong: variant == .primary))
            .padding(.horizontal, size.choose(8,12,16)).padding(.vertical,size.choose(2,4,6))
            .background(bg,in: RoundedRectangle(cornerRadius: size.choose(12,16,24)))
    }
}
public struct SpanTag: Identifiable, Equatable {
    public let id: String; public let title: String; public let disabled: Bool
    public init(_ id: String, title: String, disabled: Bool = false) { self.id = id; self.title = title; self.disabled = disabled }
}
public enum SpanSelectionMode { case none, single, multiple }
public enum SpanSelection {
    public static func toggled(_ id: String, in selected: Set<String>, mode: SpanSelectionMode, allowEmpty: Bool = true) -> Set<String> {
        var next = selected
        if mode == .none { return selected }
        if next.contains(id) { if allowEmpty || next.count > 1 { next.remove(id) } }
        else if mode == .single { next = [id] } else { next.insert(id) }
        return next
    }
}
public struct SpanTagGroup: View {
    @Environment(\.colorScheme) var scheme
    @Binding var selected: Set<String>
    let tags: [SpanTag]; let mode: SpanSelectionMode; let removable: ((String)->Void)?
    let size: SpanSize; let allowEmpty: Bool
    public init(tags: [SpanTag], selected: Binding<Set<String>>, mode: SpanSelectionMode = .multiple, size: SpanSize = .md, allowEmpty: Bool = true, onRemove: ((String)->Void)? = nil) {
        self.tags = tags; self._selected = selected; self.mode = mode; self.size = size; self.allowEmpty = allowEmpty; self.removable = onRemove
    }
    public var body: some View {
        let p = SpanPalette(dark: scheme == .dark)
        SpanFlowLayout(spacing: 8) {
            ForEach(tags) { tag in
                HStack(spacing: 4) {
                    Button(tag.title) { selected = SpanSelection.toggled(tag.id, in: selected, mode: mode, allowEmpty: allowEmpty) }
                        .buttonStyle(.plain).disabled(tag.disabled || mode == .none)
                        .accessibilityAddTraits(selected.contains(tag.id) ? .isSelected : [])
                    if let removable { Button { removable(tag.id) } label: { Image(systemName: "xmark").font(.system(size: 11)) }.buttonStyle(.plain).accessibilityLabel("Remove " + tag.title).disabled(tag.disabled) }
                }
                .font(.system(size: size.choose(12,14,16), weight: .medium)).foregroundStyle(selected.contains(tag.id) ? p.accent : p.foreground)
                .padding(.horizontal,size.choose(8,10,12)).padding(.vertical,size.choose(2,4,6))
                .background(selected.contains(tag.id) ? p.accent.opacity(0.15) : p.neutral, in: RoundedRectangle(cornerRadius: size.choose(12,16,24)))
                .opacity(tag.disabled ? 0.5 : 1)
            }
        }
    }
}
public struct SpanFlowLayout: Layout {
    public var spacing: CGFloat
    public init(spacing: CGFloat = 8) { self.spacing = spacing }
    private func positions(_ subviews: Subviews, width: CGFloat) -> ([CGPoint], CGSize) {
        var points: [CGPoint] = []; var x: CGFloat = 0; var y: CGFloat = 0; var line: CGFloat = 0; var maxX: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > width { x = 0; y += line + spacing; line = 0 }
            points.append(CGPoint(x: x, y: y)); maxX = max(maxX, x + size.width); x += size.width + spacing; line = max(line, size.height)
        }
        return (points, CGSize(width: maxX, height: y + line))
    }
    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { positions(subviews,width: proposal.width ?? .greatestFiniteMagnitude).1 }
    public func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let points = positions(subviews,width: bounds.width).0
        for (index, subview) in subviews.enumerated() { subview.place(at: CGPoint(x: bounds.minX + points[index].x, y: bounds.minY + points[index].y), anchor: .topLeading, proposal: .unspecified) }
    }
}
