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
public struct SpanCheckbox: View {
    @Environment(\.colorScheme) var scheme
    @Environment(\.isEnabled) var enabled
    @Binding var checked: Bool; let title: String; let indeterminate: Bool
    public init(_ title: String = "", checked: Binding<Bool>, indeterminate: Bool = false) { self.title = title; self._checked = checked; self.indeterminate = indeterminate }
    public var body: some View {
        let p = SpanPalette(dark:scheme == .dark); let active = checked || indeterminate
        Button { checked.toggle() } label: {
            HStack(spacing:8) { ZStack {
                RoundedRectangle(cornerRadius:6).fill(active ? p.accent : p.neutral)
                RoundedRectangle(cornerRadius:6).stroke(active ? p.accent : p.border,lineWidth:1)
                if active { Image(systemName:indeterminate ? "minus" : "checkmark").font(.system(size:12,weight:.bold)).foregroundStyle(p.snow) }
            }.frame(width:24,height:24); if !title.isEmpty { Text(title).foregroundStyle(p.foreground) } }
        }.buttonStyle(.plain).opacity(enabled ? 1 : 0.5).accessibilityLabel(title).accessibilityValue(indeterminate ? "Mixed" : checked ? "Checked" : "Unchecked")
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
    @Environment(\.colorScheme) var scheme
    @Binding var value: Bool; let title: String
    public init(_ title: String = "", value: Binding<Bool>) { self.title = title; self._value = value }
    public var body: some View { Toggle(title,isOn:$value).toggleStyle(.switch).tint(SpanPalette(dark:scheme == .dark).accent) }
}
public struct SpanSlider: View {
    @Environment(\.colorScheme) var scheme
    @Binding var value: Double; let range: ClosedRange<Double>; let step: Double
    public init(value: Binding<Double>, range: ClosedRange<Double> = 0...100, step: Double = 1) { self._value = value; self.range = range; self.step = step }
    public var body: some View { Slider(value:$value,in:range,step:step > 0 ? step : 1).tint(SpanPalette(dark:scheme == .dark).accent) }
}
public struct SpanSelect: View {
    @Environment(\.colorScheme) var scheme
    @Binding var selection: String; let options: [String]; let placeholder: String
    public init(options:[String],selection:Binding<String>,placeholder:String = "Select an option") { self.options = options; self._selection = selection; self.placeholder = placeholder }
    public var body: some View {
        let p = SpanPalette(dark:scheme == .dark)
        Menu {
            ForEach(options,id:\.self) { option in Button { selection = option } label: { if selection == option { Label(option,systemImage:"checkmark") } else { Text(option) } } }
        } label: {
            HStack { Text(selection.isEmpty ? placeholder : selection).foregroundStyle(selection.isEmpty ? p.muted : p.foreground); Spacer(); Image(systemName:"chevron.down").foregroundStyle(p.muted) }
                .padding(.horizontal,12).frame(minHeight:48).background(p.surface,in:RoundedRectangle(cornerRadius:14))
        }.buttonStyle(.plain)
    }
}
public struct SpanTabs: View {
    @Environment(\.colorScheme) var scheme
    @Binding var selected: String; let tabs: [String]
    public init(tabs:[String],selected:Binding<String>) { self.tabs = tabs; self._selected = selected }
    public var body: some View {
        let p = SpanPalette(dark:scheme == .dark)
        HStack(spacing:4) { ForEach(tabs,id:\.self) { tab in Button { selected = tab } label: { Text(tab).font(.system(size:14,weight:.medium)).foregroundStyle(selected == tab ? p.foreground : p.muted).padding(.vertical,8).frame(maxWidth:.infinity).background(selected == tab ? p.surface : .clear,in:RoundedRectangle(cornerRadius:12)) }.buttonStyle(.plain).accessibilityAddTraits(selected == tab ? .isSelected : []) } }
            .padding(4).background(p.fill,in:RoundedRectangle(cornerRadius:16))
    }
}
