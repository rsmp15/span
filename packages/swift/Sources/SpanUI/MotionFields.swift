// MIT (c) 2026 beUI and Saurabh; SwiftUI adaptations.
import SwiftUI

public struct SpanMotionCheckbox: View {
    let label: String
    @Binding var checked: Bool
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(_ label: String, checked: Binding<Bool>) { self.label = label; _checked = checked }
    public var body: some View {
        Button { withAnimation(reduced ? nil : .easeOut(duration:0.3)) { checked.toggle() } } label: {
            HStack(spacing:12) {
                RoundedRectangle(cornerRadius:6).fill(checked ? Color.accentColor : .clear).overlay(RoundedRectangle(cornerRadius:6).stroke(Color.secondary.opacity(0.6)))
                    .frame(width:24,height:24).overlay(alignment:.center) {
                        Path { p in p.move(to:CGPoint(x:5,y:12)); p.addLine(to:CGPoint(x:10,y:17)); p.addLine(to:CGPoint(x:20,y:6)) }
                            .trim(from:0,to:checked ? 1 : 0).stroke(.white,style:StrokeStyle(lineWidth:2,lineCap:.round,lineJoin:.round))
                    }
                Text(label); Spacer()
            }.frame(minHeight:44).foregroundStyle(.primary).contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityAddTraits(checked ? .isSelected : [])
    }
}
public struct SpanMotionSwitch: View {
    let label: String
    @Binding var checked: Bool
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(_ label: String, checked: Binding<Bool>) { self.label = label; _checked = checked }
    public var body: some View {
        Button { withAnimation(reduced ? nil : .interpolatingSpring(mass:4,stiffness:800,damping:80)) { checked.toggle() } } label: {
            HStack {
                Text(label); Spacer()
                Capsule().fill(checked ? Color.accentColor : Color.secondary.opacity(0.28)).frame(width:52,height:32)
                    .overlay(alignment:checked ? .trailing : .leading) { Circle().fill(.white).frame(width:26,height:26).padding(3) }
            }.frame(minHeight:44).foregroundStyle(.primary).contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityValue(checked ? "On" : "Off")
    }
}
public struct SpanMotionRadio: View {
    let options: [String]
    @Binding var value: String
    @Namespace private var position
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(options:[String], value: Binding<String>) { self.options = options; _value = value }
    public var body: some View {
        VStack(alignment:.leading,spacing:4) { ForEach(options,id:\.self) { option in
            Button { withAnimation(reduced ? nil : SpanMotion.layout) { value = option } } label: {
                HStack {
                    Circle().stroke(value == option ? Color.accentColor : Color.secondary,lineWidth:1.5).frame(width:24,height:24)
                        .overlay { if value == option { Circle().fill(Color.accentColor).frame(width:12,height:12).matchedGeometryEffect(id:"dot",in:position) } }
                    Text(option); Spacer()
                }.frame(minHeight:44).foregroundStyle(.primary).contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityAddTraits(value == option ? .isSelected : [])
        } }
    }
}
public struct SpanMotionTabs: View {
    let tabs:[String]
    @Binding var selected:String
    @Namespace private var indicator
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(_ tabs:[String], selected:Binding<String>) { self.tabs = tabs; _selected = selected }
    public var body:some View {
        HStack(spacing:4) { ForEach(tabs,id:\.self) { name in
            Button { withAnimation(reduced ? nil : SpanMotion.layout) { selected = name } } label: {
                Text(name).font(.subheadline.weight(.medium)).foregroundStyle(.primary).padding(10).frame(maxWidth:.infinity)
                    .background { if selected == name { Capsule().fill(Color.accentColor.opacity(0.18)).matchedGeometryEffect(id:"selected",in:indicator) } }
                    .contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityAddTraits(selected == name ? .isSelected : [])
        } }.padding(4).background(.thinMaterial,in:Capsule())
    }
}
public struct SpanMotionRangeSlider: View {
    @Binding var value:Double
    let range:ClosedRange<Double>
    @State private var dragging = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(value:Binding<Double>, in range:ClosedRange<Double> = 0...100) { _value = value; self.range = range }
    public var body:some View {
        GeometryReader { proxy in
            let width = max(1,proxy.size.width-28)
            let x = CGFloat((value-range.lowerBound)/max(1,range.upperBound-range.lowerBound))*width
            ZStack(alignment:.leading) {
                Capsule().fill(Color.secondary.opacity(0.25)).frame(height:8)
                Capsule().fill(Color.accentColor).frame(width:x+14,height:8)
                Circle().fill(Color.accentColor).frame(width:28,height:28).scaleEffect(dragging && !reduced ? 1.35 : 1).offset(x:x)
            }.frame(maxHeight:.infinity).contentShape(Rectangle())
             .gesture(DragGesture(minimumDistance:0).onChanged { g in
                dragging = true; value = range.lowerBound + Double(min(max(0,g.location.x-14),width)/width)*(range.upperBound-range.lowerBound)
             }.onEnded { _ in withAnimation(reduced ? nil : SpanMotion.glide) { dragging = false } })
        }.frame(height:48).accessibilityLabel("Range").accessibilityValue(String(Int(value)))
         .accessibilityAdjustableAction { direction in
            if direction == .increment { value = min(range.upperBound,value+1) }
            if direction == .decrement { value = max(range.lowerBound,value-1) }
         }
    }
}
public struct SpanMotionInput: View {
    let label:String, error:Bool, success:Bool
    @Binding var text:String
    @FocusState private var focus:Bool
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var shift:CGFloat = 0
    public init(_ label:String,text:Binding<String>,error:Bool = false,success:Bool = false) { self.label = label; _text = text; self.error = error; self.success = success }
    public var body:some View {
        VStack(alignment:.leading,spacing:6) {
            Text(label).font(.subheadline.weight(.medium))
            HStack {
                TextField(label,text:$text).textFieldStyle(.plain).focused($focus)
                if success { Image(systemName:"checkmark.circle.fill").foregroundStyle(.green).transition(.scale.combined(with:.opacity)) }
            }.padding(12).background(.thinMaterial,in:RoundedRectangle(cornerRadius:12))
                .overlay(RoundedRectangle(cornerRadius:12).stroke(error ? .red : focus ? .accentColor : .secondary.opacity(0.25),lineWidth:focus ? 2 : 1))
                .offset(x:shift).animation(reduced ? nil : SpanMotion.fade,value:focus)
            if error { Text("Please check the value").font(.caption).foregroundStyle(.red) }
        }.onChange(of:error) { invalid in
            guard invalid && !reduced else { return }
            withAnimation(.linear(duration:0.06).repeatCount(3,autoreverses:true)) { shift = 6 }
            Task { try? await Task.sleep(nanoseconds:360_000_000); withAnimation(SpanMotion.press) { shift = 0 } }
        }
    }
}
public struct SpanMotionOTPInput: View {
    @Binding var text:String
    let length:Int
    @FocusState private var focused:Bool
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(text:Binding<String>,length:Int = 6) { _text = text; self.length = max(1,length) }
    public var body:some View {
        ZStack {
            TextField("Verification code",text:$text).focused($focused).opacity(0.025)
            #if os(iOS)
                .keyboardType(.numberPad).textContentType(.oneTimeCode)
            #endif
                .onChange(of:text) { text = String($0.filter(\.isNumber).prefix(length)) }
            HStack(spacing:6) {
                ForEach(0..<length,id:\.self) { i in
                    let digits = Array(text)
                    Text(i < digits.count ? String(digits[i]) : i == digits.count && focused ? "|" : " ")
                        .font(.title2.monospacedDigit()).id(i < digits.count ? String(digits[i]) : "-")
                        .transition(reduced ? .identity : .offset(y:12).combined(with:.opacity))
                        .frame(maxWidth:.infinity,minHeight:56).background(.thinMaterial,in:RoundedRectangle(cornerRadius:10))
                        .overlay(RoundedRectangle(cornerRadius:10).stroke(i == digits.count && focused ? Color.accentColor : Color.secondary.opacity(0.3)))
                }
            }.allowsHitTesting(false).accessibilityHidden(true)
        }.contentShape(Rectangle()).onTapGesture { focused = true }.animation(reduced ? nil : .easeOut(duration:0.22),value:text)
    }
}
public struct SpanMotionSelect: View {
    let options:[String]
    @Binding var selection:String
    @State private var opened = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(options:[String],selection:Binding<String>) { self.options = options; _selection = selection }
    public var body:some View {
        VStack(alignment:.leading,spacing:4) {
            Button { withAnimation(reduced ? nil : .spring(response:0.30,dampingFraction:0.88)) { opened.toggle() } } label: {
                HStack { Text(selection); Spacer(); Image(systemName:"chevron.down").rotationEffect(.degrees(opened ? 180 : 0)) }
                    .padding(12).background(.thinMaterial,in:RoundedRectangle(cornerRadius:12)).contentShape(Rectangle())
            }.buttonStyle(.plain)
            if opened {
                VStack(alignment:.leading,spacing:0) { ForEach(options,id:\.self) { item in
                    Button { selection = item; withAnimation(reduced ? nil : SpanMotion.easeOut) { opened = false } } label: {
                        HStack { Text(item); Spacer(); if item == selection { Image(systemName:"checkmark") } }.padding(12).contentShape(Rectangle())
                    }.buttonStyle(.plain)
                } }.background(.thinMaterial,in:RoundedRectangle(cornerRadius:12)).transition(reduced ? .identity : .scale(scale:0.9,anchor:.top).combined(with:.opacity))
            }
        }
    }
}
public struct SpanMotionMultiSelect: View {
    let options:[String]
    @Binding var selection:Set<String>
    @State private var query = ""
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(options:[String], selection:Binding<Set<String>>) { self.options = options; _selection = selection }
    public var body:some View {
        VStack(alignment:.leading) {
            SpanFlowLayout { ForEach(Array(selection).sorted(),id:\.self) { (item:String) in
                SpanMotionButton(item,icon:"xmark",variant:.outline) { withAnimation(reduced ? nil : SpanMotion.layout) { _ = selection.remove(item) } }
            } }
            TextField("Search options",text:$query).textFieldStyle(.roundedBorder)
            ForEach(options.filter { query.isEmpty || $0.localizedCaseInsensitiveContains(query) },id:\.self) { item in
                SpanMotionCheckbox(item,checked:Binding(get:{selection.contains(item)},set:{ selected in
                    if selected { selection.insert(item) } else { selection.remove(item) }
                }))
            }
        }
    }
}
public struct SpanMotionColorPicker: View {
    @Binding var color:Color
    @State private var opened = false
    @State private var hue = 0.6
    @State private var saturation = 0.7
    @State private var brightness = 0.8
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(color:Binding<Color>) { _color = color }
    public var body:some View {
        VStack(alignment:.leading) {
            Button { withAnimation(reduced ? nil : SpanMotion.layout) { opened.toggle() } } label: {
                HStack { Circle().fill(color).frame(width:32,height:32); Text("Pick color"); Spacer(); Image(systemName:"chevron.down") }.padding(12).background(.thinMaterial,in:Capsule()).contentShape(Rectangle())
            }.buttonStyle(.plain)
            if opened {
                VStack { LinearGradient(colors:[.red,.yellow,.green,.cyan,.blue,.purple,.red],startPoint:.leading,endPoint:.trailing).frame(height:14).clipShape(Capsule())
                    Slider(value:$hue,in:0...1).accessibilityLabel("Hue")
                    Slider(value:$saturation,in:0...1).accessibilityLabel("Saturation")
                    Slider(value:$brightness,in:0...1).accessibilityLabel("Brightness")
                    HStack { ForEach([Color.blue,.pink,.green,.orange],id:\.self) { c in Button { color = c } label: { Circle().fill(c).frame(width:32,height:32) }.buttonStyle(.plain) } }
                }.padding().background(.thinMaterial,in:RoundedRectangle(cornerRadius:12)).transition(.scale(scale:0.9,anchor:.top).combined(with:.opacity))
            }
        }.onChange(of:hue) { _ in update() }.onChange(of:saturation) { _ in update() }.onChange(of:brightness) { _ in update() }
    }
    private func update() { color = Color(hue:hue,saturation:saturation,brightness:brightness) }
}
public struct SpanMotionKeypad: View {
    @Binding var value:String
    public init(value:Binding<String>) { _value = value }
    public var body:some View {
        VStack {
            Text(value.isEmpty ? "Enter number" : value).font(.title.monospacedDigit())
            LazyVGrid(columns:Array(repeating:GridItem(.flexible()),count:3)) { ForEach(["1","2","3","4","5","6","7","8","9",".","0","⌫"],id:\.self) { digit in
                SpanMotionButton(digit,variant:.outline) { if digit == "⌫" { if !value.isEmpty { value.removeLast() } } else { value += digit } }
            } }
        }
    }
}
public struct SpanMotionWheelPicker: View {
    let options:[String]
    @Binding var value:String
    public init(options:[String],value:Binding<String>) { self.options = options; _value = value }
    public var body:some View {
        Picker("Options",selection:$value) { ForEach(options,id:\.self) { Text($0).tag($0) } }
        #if os(iOS)
            .pickerStyle(.wheel)
        #endif
    }
}
