import SwiftUI

public struct SpanLabel: View {
    let value: String; let required: Bool
    public init(_ value: String, required: Bool = false) { self.value = value; self.required = required }
    public var body: some View { HStack(spacing: 3) { SpanText(value, type: .bodySm, weight: .medium); if required { Text("*").foregroundStyle(.red) } } }
}
public struct SpanFieldError: View {
    let value: String
    public init(_ value: String) { self.value = value }
    public var body: some View { if !value.isEmpty { SpanDescription(value, invalid: true).accessibilityLabel("Error: " + value) } }
}
public struct SpanControlField<Content: View>: View {
    let label: String; let description: String?; let content: Content
    public init(_ label: String, description: String? = nil, @ViewBuilder content: () -> Content) { self.label = label; self.description = description; self.content = content() }
    public var body: some View { HStack { VStack(alignment: .leading, spacing: 4) { SpanLabel(label); if let description { SpanDescription(description) } }; Spacer(); content } }
}
public struct SpanInput: View {
    @Environment(\.colorScheme) var scheme
    @Environment(\.isEnabled) var enabled
    @Binding var text: String
    let placeholder: String; let invalid: Bool; let secure: Bool
    public init(_ placeholder: String, text: Binding<String>, invalid: Bool = false, secure: Bool = false) { self.placeholder = placeholder; self._text = text; self.invalid = invalid; self.secure = secure }
    public var body: some View {
        let p = SpanPalette(dark: scheme == .dark)
        Group { if secure { SecureField(placeholder,text: $text) } else { TextField(placeholder,text: $text) } }
            .textFieldStyle(.plain).font(.system(size:16)).foregroundStyle(p.foreground)
            .padding(.horizontal,12).frame(minHeight:48)
            .background(p.surface,in: RoundedRectangle(cornerRadius:14))
            .overlay(RoundedRectangle(cornerRadius:14).stroke(invalid ? p.danger : p.border.opacity(0.5),lineWidth:1))
            .opacity(enabled ? 1 : 0.5)
    }
}
public struct SpanInputGroup<Prefix: View, Suffix: View>: View {
    @Environment(\.colorScheme) var scheme
    @Binding var text: String
    let placeholder: String; let prefix: Prefix; let suffix: Suffix
    public init(_ placeholder: String, text: Binding<String>, @ViewBuilder prefix: ()->Prefix, @ViewBuilder suffix: ()->Suffix) { self.placeholder = placeholder; self._text = text; self.prefix = prefix(); self.suffix = suffix() }
    public var body: some View {
        let p = SpanPalette(dark: scheme == .dark)
        HStack(spacing:8) { prefix.foregroundStyle(p.muted); TextField(placeholder,text:$text).textFieldStyle(.plain); suffix }
            .padding(.horizontal,12).frame(minHeight:48).background(p.surface,in: RoundedRectangle(cornerRadius:14))
            .overlay(RoundedRectangle(cornerRadius:14).stroke(p.border.opacity(0.5),lineWidth:1))
    }
}
public struct SpanTextField: View {
    @Binding var text: String
    let label: String; let placeholder: String; let description: String?; let error: String?; let required: Bool
    public init(_ label: String, placeholder: String = "", text: Binding<String>, description: String? = nil, error: String? = nil, required: Bool = false) { self.label = label; self.placeholder = placeholder; self._text = text; self.description = description; self.error = error; self.required = required }
    public var body: some View { VStack(alignment:.leading,spacing:6) { SpanLabel(label,required:required); SpanInput(placeholder,text:$text,invalid:error != nil); if let error { SpanFieldError(error) } else if let description { SpanDescription(description) } } }
}
public struct SpanTextArea: View {
    @Environment(\.colorScheme) var scheme
    @Binding var text: String
    let placeholder: String; let invalid: Bool
    public init(_ placeholder: String, text: Binding<String>, invalid: Bool = false) { self.placeholder = placeholder; self._text = text; self.invalid = invalid }
    public var body: some View {
        let p = SpanPalette(dark: scheme == .dark)
        ZStack(alignment:.topLeading) {
            if text.isEmpty { SpanDescription(placeholder).padding(12).allowsHitTesting(false) }
            TextEditor(text:$text).scrollContentBackground(.hidden).padding(7).frame(minHeight:120)
        }.background(p.surface,in: RoundedRectangle(cornerRadius:14)).overlay(RoundedRectangle(cornerRadius:14).stroke(invalid ? p.danger : p.border.opacity(0.5),lineWidth:1))
    }
}
public struct SpanSearchField: View {
    @Binding var text: String; let placeholder: String
    public init(_ placeholder: String = "Search", text: Binding<String>) { self.placeholder = placeholder; self._text = text }
    public var body: some View {
        SpanInputGroup(placeholder,text:$text) { Image(systemName:"magnifyingglass") } suffix: {
            if !text.isEmpty { SpanCloseButton { text = "" }.accessibilityLabel("Clear search") }
        }
    }
}
public enum SpanOTP {
    public static func normalize(_ text: String, length: Int) -> String { String(text.filter { $0.isASCII && $0.isNumber }.prefix(max(0,length))) }
}
public struct SpanInputOTP: View {
    @Environment(\.colorScheme) var scheme
    @FocusState private var focused: Bool
    @Binding var code: String; let length: Int
    public init(code: Binding<String>, length: Int = 6) { self._code = code; self.length = max(1,length) }
    public var body: some View {
        let p = SpanPalette(dark:scheme == .dark)
        ZStack {
            TextField("Verification code",text:$code).focused($focused).opacity(0.02)
                .onChange(of:code) { value in let next = SpanOTP.normalize(value,length:length); if next != code { code = next } }
                #if os(iOS)
                .keyboardType(.numberPad).textContentType(.oneTimeCode)
                #endif
            HStack(spacing:6) {
                ForEach(0..<length,id:\.self) { i in
                    let chars = Array(code)
                    Text(i < chars.count ? String(chars[i]) : "–").font(.system(size:20,weight:.medium,design:.monospaced))
                        .frame(minWidth:32,maxWidth:48,minHeight:48).background(p.surface,in:RoundedRectangle(cornerRadius:12))
                        .overlay(RoundedRectangle(cornerRadius:12).stroke(focused && i == chars.count ? p.accent : p.border,lineWidth:1))
                }
            }.allowsHitTesting(false)
        }.contentShape(Rectangle()).onTapGesture { focused = true }.accessibilityLabel("Verification code")
    }
}
public enum SpanCheckboxVariant: String, CaseIterable { case primary, secondary }

/// The actual upstream animated SVG is an 18-unit path with dash length 18.
/// Its visible length is shorter than the dash, so we convert progress to a
/// path-length fraction rather than drawing a generic system checkmark.
private struct SpanCheckboxCheckPath: Shape {
    func path(in rect: CGRect) -> Path {
        let x = rect.width / 18, y = rect.height / 18
        var p = Path()
        p.move(to: CGPoint(x: 4*x, y: 9.5*y))
        p.addLine(to: CGPoint(x: 8*x, y: 13*y))
        p.addLine(to: CGPoint(x: 14*x, y: 6*y))
        return p
    }
    static let length = sqrt(4.0*4.0 + 3.5*3.5) + sqrt(6.0*6.0 + 7.0*7.0)
}

/// Static 24-unit check outline for the animation-disabled presentation.
private struct SpanCheckboxStaticCheck: Shape {
    func path(in rect: CGRect) -> Path {
        let x = rect.width / 24, y = rect.height / 24
        var p = Path()
        p.move(to: CGPoint(x: 4.64*x, y: 10.91*y))
        p.addLine(to: CGPoint(x: 9.9*x, y: 16.16*y))
        p.addLine(to: CGPoint(x: 19.59*x, y: 5.82*y))
        return p
    }
}

private struct SpanCheckboxVisual: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.displayScale) private var displayScale
    let active: Bool
    let indeterminate: Bool
    let pressed: Bool
    let variant: SpanCheckboxVariant
    let invalid: Bool
    let animationEnabled: Bool
    @State private var model: SpanCheckboxMotion
    @State private var animating = false

    init(active: Bool, indeterminate: Bool, pressed: Bool, variant: SpanCheckboxVariant,
         invalid: Bool, animationEnabled: Bool) {
        self.active = active; self.indeterminate = indeterminate; self.pressed = pressed
        self.variant = variant; self.invalid = invalid; self.animationEnabled = animationEnabled
        self._model = State(initialValue: SpanCheckboxMotion(selected: active, pressed: pressed))
    }

    private var motion: Bool { animationEnabled && !reduceMotion }

    private func foreground(palette: SpanPalette, progress: Double) -> some View {
        let fraction = CGFloat(min(1, max(0, progress) * 18 / SpanCheckboxCheckPath.length))
        return Group {
            if indeterminate {
                Capsule().fill(palette.snow).frame(width: 12, height: 2.5)
            } else if motion {
                SpanCheckboxCheckPath()
                    .trim(from: 0, to: fraction)
                    .stroke(palette.snow, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                    .frame(width: 18, height: 18)
                    .opacity(fraction > 0 ? 1 : 0)
            } else {
                SpanCheckboxStaticCheck()
                    .stroke(palette.snow, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                    .frame(width: 16, height: 16)
                    .offset(y: 1 / max(1, displayScale))
            }
        }
        .accessibilityHidden(true)
    }

    private func visual(at time: Date) -> some View {
        let palette = SpanPalette(dark: scheme == .dark)
        let root = RoundedRectangle(cornerRadius: 8, style: .continuous)
        let selection = motion ? model.indicator.value(at: time) : (active ? 1.0 : 0.0)
        let radius = motion ? model.radius.value(at: time) : (active ? 0.0 : 8.0)
        let draw = motion ? model.check.value(at: time) : (active ? 1.0 : 0.0)
        let rootScale = motion ? model.press.value(at: time) : 1
        let rootFill: Color = (invalid && !active) ? .clear : (variant == .primary ? palette.surface : palette.neutral)
        return ZStack {
            root.fill(rootFill)
            ZStack {
                RoundedRectangle(cornerRadius: CGFloat(max(0, radius)), style: .continuous)
                    .fill(invalid ? palette.danger : palette.accent)
                foreground(palette: palette, progress: draw)
            }
            .frame(width: 24, height: 24)
            .scaleEffect(CGFloat(0.8 + 0.2 * selection))
            .offset(x: CGFloat(-4 + 4 * selection))
            .opacity(selection)
        }
        .frame(width: 24, height: 24)
        .clipShape(root)
        .overlay(root.strokeBorder(invalid ? palette.danger : Color.clear, lineWidth: invalid ? 1 : 0))
        .background {
            if variant == .primary {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder((scheme == .dark ? Color.white : Color.black)
                        .opacity(scheme == .dark ? 0.14 : 0.04), lineWidth: 1)
                    .padding(-1)
            }
        }
        .shadow(color: Color.black.opacity(variant == .primary ? (scheme == .dark ? 0.4 : 0.04) : 0),
                radius: 1, x: 0, y: 1)
        .scaleEffect(CGFloat(rootScale))
        .accessibilityHidden(true)
        .transaction { $0.animation = nil }
    }

    var body: some View {
        TimelineView(.animation(paused: !animating || !motion)) { timeline in
            visual(at: timeline.date)
        }
        .onChange(of: active) { value in
            if motion { model.select(value, at: Date()); animating = true }
            else { model = SpanCheckboxMotion(selected: value, pressed: pressed); animating = false }
        }
        .onChange(of: pressed) { value in
            if motion { model.setPressed(value, at: Date()); animating = true }
            else { model = SpanCheckboxMotion(selected: active, pressed: value); animating = false }
        }
        .onChange(of: motion) { _ in
            model = SpanCheckboxMotion(selected: active, pressed: pressed); animating = false
        }
        .task(id: model.revision) {
            guard motion && animating else { return }
            let seconds = max(0, model.deadline.timeIntervalSinceNow + 0.04)
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            if !Task.isCancelled { animating = false }
        }
    }
}

private struct SpanCheckboxButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    let active: Bool
    let indeterminate: Bool
    let title: String
    let variant: SpanCheckboxVariant
    let invalid: Bool
    let animationEnabled: Bool
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) {
            SpanCheckboxVisual(active: active, indeterminate: indeterminate,
                               pressed: enabled && configuration.isPressed, variant: variant,
                               invalid: invalid, animationEnabled: animationEnabled)
            if !title.isEmpty { configuration.label }
        }
        .contentShape(Rectangle().inset(by: -6))
        .opacity(enabled ? 1 : 0.5)
    }
}

public struct SpanCheckbox: View {
    @Environment(\.colorScheme) var scheme
    @Binding var checked: Bool
    let title: String
    let indeterminate: Bool
    let variant: SpanCheckboxVariant
    let invalid: Bool
    let animationEnabled: Bool
    let accessibilityTitle: String?

    public init(_ title: String = "", checked: Binding<Bool>, indeterminate: Bool = false,
                variant: SpanCheckboxVariant = .primary, invalid: Bool = false,
                animationEnabled: Bool = true, accessibilityTitle: String? = nil) {
        self.title = title; self._checked = checked; self.indeterminate = indeterminate
        self.variant = variant; self.invalid = invalid
        self.animationEnabled = animationEnabled; self.accessibilityTitle = accessibilityTitle
    }

    public var body: some View {
        let palette = SpanPalette(dark: scheme == .dark)
        Button { checked.toggle() } label: {
            Text(title).font(.system(size: 16)).foregroundStyle(palette.foreground)
        }
        .buttonStyle(SpanCheckboxButtonStyle(active: checked || indeterminate,
            indeterminate: indeterminate, title: title, variant: variant, invalid: invalid,
            animationEnabled: animationEnabled))
        .accessibilityLabel(accessibilityTitle ?? (title.isEmpty ? "Checkbox" : title))
        .accessibilityValue(indeterminate ? "Mixed" : checked ? "Checked" : "Unchecked")
        .accessibilityAddTraits(checked || indeterminate ? .isSelected : [])
    }
}
public struct SpanRadio: View {
    @Environment(\.colorScheme) var scheme
    @Environment(\.isEnabled) var enabled
    let title: String; let selected: Bool; let action: () -> Void
    public init(_ title: String, selected: Bool, action: @escaping ()->Void) { self.title = title; self.selected = selected; self.action = action }
    public var body: some View {
        let p = SpanPalette(dark:scheme == .dark)
        Button(action:action) { HStack(spacing:8) {
            Circle().stroke(selected ? p.accent : p.border,lineWidth:2).overlay { if selected { Circle().fill(p.accent).padding(5) } }.frame(width:24,height:24)
            Text(title).foregroundStyle(p.foreground)
        } }.buttonStyle(.plain).opacity(enabled ? 1 : 0.5).accessibilityAddTraits(selected ? .isSelected : [])
    }
}
public struct SpanRadioGroup: View {
    @Binding var selection: String; let options:[String]
    public init(options:[String],selection:Binding<String>) { self.options = options; self._selection = selection }
    public var body: some View { VStack(alignment:.leading,spacing:12) { ForEach(options,id:\.self) { option in SpanRadio(option,selected:selection == option) { selection = option } } } }
}
public struct SpanSwitch: View {
    @Binding var value: Bool
    let title: String
    let animationEnabled:Bool
    let accessibilityTitle:String?
    public init(_ title: String = "", value: Binding<Bool>, animationEnabled:Bool = true,
                accessibilityTitle:String? = nil) {
        self.title=title; self._value=value; self.animationEnabled=animationEnabled; self.accessibilityTitle=accessibilityTitle
    }
    public var body: some View {
        Toggle(title,isOn:$value).toggleStyle(SpanSourceToggleStyle(showLabel:!title.isEmpty,
            animationEnabled:animationEnabled,accessibilityTitle:accessibilityTitle ?? (title.isEmpty ? "Switch" : title)))
    }
}
public struct SpanSlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let animationEnabled:Bool
    let accessibilityTitle:String
    public init(value: Binding<Double>, range: ClosedRange<Double> = 0...100, step: Double = 1,
                animationEnabled:Bool = true, accessibilityTitle:String = "Slider") {
        self._value=value;self.range=range;self.step=step>0 ? step : 1
        self.animationEnabled=animationEnabled;self.accessibilityTitle=accessibilityTitle
    }
    public var body: some View {
        SpanSourceSlider(value:$value,range:range,step:step,animationEnabled:animationEnabled,accessibilityTitle:accessibilityTitle)
    }
}
public struct SpanSelect: View {
    @Binding var selection: String
    let options:[String]
    let placeholder:String
    let animationEnabled:Bool
    let accessibilityTitle:String?
    let optionAccessibilityTitles:[String:String]
    private let externalOpen:Binding<Bool>?
    @State private var internalOpen=false
    public init(options:[String],selection:Binding<String>,placeholder:String = "Select an option",
                isOpen:Binding<Bool>? = nil, animationEnabled:Bool = true,
                accessibilityTitle:String? = nil, optionAccessibilityTitles:[String:String] = [:]) {
        self.options=options; self._selection=selection; self.placeholder=placeholder
        self.externalOpen=isOpen; self.animationEnabled=animationEnabled
        self.accessibilityTitle=accessibilityTitle; self.optionAccessibilityTitles=optionAccessibilityTitles
    }
    public var body: some View {
        SpanSourceSelect(selection:$selection,isOpen:externalOpen ?? $internalOpen,options:options,placeholder:placeholder,
                   animationEnabled:animationEnabled,accessibilityTitle:accessibilityTitle,optionAccessibilityTitles:optionAccessibilityTitles)
    }
}
public struct SpanTabs: View {
    @Binding var selected:String
    let tabs:[String]
    let animationEnabled:Bool
    let accessibilityTitles:[String:String]
    public init(tabs:[String],selected:Binding<String>,animationEnabled:Bool = true,accessibilityTitles:[String:String] = [:]) {
        self.tabs=tabs;self._selected=selected;self.animationEnabled=animationEnabled;self.accessibilityTitles=accessibilityTitles
    }
    public var body: some View {
        SpanSourceTabs(selected:$selected,tabs:tabs,animationEnabled:animationEnabled,accessibilityTitles:accessibilityTitles)
    }
}
