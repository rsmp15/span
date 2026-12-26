// MIT (c) 2026 beUI and Saurabh; native SwiftUI adaptations.
import SwiftUI
public struct SpanMotionCard<Content:View>: View {
    let title:String, content:Content
    @Binding var selected:Bool
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(_ title:String,selected:Binding<Bool>,@ViewBuilder content:()->Content) { self.title = title; _selected = selected; self.content = content() }
    public var body:some View {
        Button { withAnimation(reduced ? nil : SpanMotion.press) { selected.toggle() } } label:{
            VStack(alignment:.leading,spacing:10) {
                HStack { Text(title).font(.headline); Spacer(); if selected { Image(systemName:"checkmark.circle.fill").foregroundStyle(Color.accentColor) } }
                content
            }.multilineTextAlignment(.leading).padding(18).frame(maxWidth:.infinity,alignment:.leading)
                .background(selected ? Color.accentColor.opacity(0.10) : Color.secondary.opacity(0.07),in:RoundedRectangle(cornerRadius:20))
                .overlay(RoundedRectangle(cornerRadius:20).stroke(selected ? Color.accentColor : .secondary.opacity(0.2))).contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
    }
}
public struct SpanMotionAvatarGroup: View {
    let names:[String], max:Int
    @State private var active:String? = nil
    @State private var showAll = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(_ names:[String],max:Int = 4) { self.names = names; self.max = max }
    public var body:some View {
        VStack(alignment:.leading) {
            Text(active ?? "Team").font(.subheadline.weight(.semibold))
            HStack(spacing:-9) {
                ForEach(Array(names.prefix(max)),id:\.self) { name in
                    Button { withAnimation(reduced ? nil : SpanMotion.layout) { active = name } } label: {
                        Circle().fill(Color.accentColor.opacity(0.24)).frame(width:44,height:44)
                            .overlay(Text(name.split(separator:" ").prefix(2).compactMap(\.first).map(String.init).joined()).font(.caption.weight(.semibold)))
                            .overlay(Circle().stroke(.background,lineWidth:2)).offset(y:active == name && !reduced ? -8 : 0)
                    }.buttonStyle(.plain).accessibilityLabel(name)
                }
                if names.count > max {
                    SpanMotionButton("+\(names.count-max)",variant:.ghost) { showAll = true }
                }
            }.padding(.top,8)
        }.sheet(isPresented:$showAll) { VStack(alignment:.leading) { Text("All members").font(.title2); ForEach(names,id:\.self) { Text($0) } }.padding(30) }
    }
}
public struct SpanMotionBeforeAfter<Before:View,After:View>: View {
    let before:Before, after:After
    @Binding var value:Double
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(value:Binding<Double>,@ViewBuilder before:()->Before,@ViewBuilder after:()->After) { _value = value;self.before = before();self.after = after() }
    public var body:some View {
        GeometryReader { proxy in
            let x = proxy.size.width*CGFloat(value)
            ZStack(alignment:.leading) {
                after.frame(width:proxy.size.width,height:proxy.size.height).clipped()
                before.frame(width:proxy.size.width,height:proxy.size.height).mask(alignment:.leading) { Rectangle().frame(width:x) }
                Rectangle().fill(.white).frame(width:2).offset(x:x)
                Circle().fill(.white).frame(width:38,height:38).overlay(Image(systemName:"arrow.left.and.right").foregroundStyle(.black)).offset(x:x-19)
            }.clipShape(RoundedRectangle(cornerRadius:16)).contentShape(Rectangle()).gesture(DragGesture(minimumDistance:0).onChanged { g in
                value = Double(min(1,max(0,g.location.x/max(1,proxy.size.width))))
            })
        }.frame(height:170).accessibilityLabel("Before and after").accessibilityValue("\(Int(value*100)) percent")
         .accessibilityAdjustableAction { direction in
            withAnimation(reduced ? nil : SpanMotion.glide) {
                if direction == .increment { value = min(1,value+0.05) }
                if direction == .decrement { value = max(0,value-0.05) }
            }
         }
    }
}
public struct SpanMotionBottomSheet<Content:View>: View {
    @Binding var open:Bool
    let content:Content
    public init(open:Binding<Bool>,@ViewBuilder content:()->Content) { _open = open; self.content = content() }
    public var body:some View {
        SpanMotionButton("Open sheet") { open = true }.sheet(isPresented:$open) {
            VStack(alignment:.leading,spacing:16) { Capsule().fill(.secondary.opacity(0.35)).frame(width:34,height:4).frame(maxWidth:.infinity); content; Spacer(minLength:0) }.padding(20)
            #if os(iOS)
                .presentationDetents([.medium,.large]).presentationDragIndicator(.visible)
            #endif
        }
    }
}
public struct SpanMotionBouncyAccordion: View {
    let titles:[String], descriptions:[String]
    @Binding var selected:Int?
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(titles:[String],descriptions:[String],selected:Binding<Int?>) { self.titles = titles;self.descriptions = descriptions;_selected = selected }
    public var body:some View {
        VStack(spacing:0) { ForEach(titles.indices,id:\.self) { i in
            VStack(alignment:.leading,spacing:10) {
                Button { withAnimation(reduced ? nil : .spring(response:0.55,dampingFraction:0.62)) { selected = selected == i ? nil : i } } label: {
                    HStack { Text(titles[i]).font(.headline); Spacer(); Image(systemName:"chevron.down").rotationEffect(.degrees(selected == i ? 180 : 0)) }.contentShape(Rectangle())
                }.buttonStyle(.plain)
                if selected == i && descriptions.indices.contains(i) { Text(descriptions[i]).font(.subheadline).foregroundStyle(.secondary).transition(.opacity.combined(with:.offset(y:-8))) }
            }.padding(16).background(Color.secondary.opacity(0.1),in:RoundedRectangle(cornerRadius:selected == i ? 28 : 12)).padding(.vertical,selected == i ? 12 : 1)
        } }
    }
}
public struct SpanMotionMenu: View {
    let options:[String]
    @Binding var selection:String
    public init(options:[String],selection:Binding<String>) { self.options = options;_selection = selection }
    public var body:some View {
        Menu { ForEach(options,id:\.self) { option in Button(option) { selection = option } }
            Menu("More") { Button("Archive") { selection = "Archive" }; Button("Settings") { selection = "Settings" } }
        } label: {
            HStack { Text("Actions"); Image(systemName:"chevron.down") }.padding(12).background(.thinMaterial,in:Capsule())
        }
    }
}
public struct SpanMotionMorphingModal<Content:View>: View {
    let title:String, content:Content
    @Binding var opened:Bool
    @Namespace private var shape
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(_ title:String,opened:Binding<Bool>,@ViewBuilder content:()->Content) { self.title = title;_opened = opened;self.content = content() }
    public var body:some View {
        VStack {
            if opened {
                VStack(alignment:.leading,spacing:16) {
                    HStack { Text(title).font(.headline);Spacer();Button { withAnimation(reduced ? nil : SpanMotion.layout) { opened = false } } label:{Image(systemName:"xmark")} }
                    content
                }.padding(20).frame(maxWidth:.infinity).background(.thinMaterial,in:RoundedRectangle(cornerRadius:22)).matchedGeometryEffect(id:"modal",in:shape)
            } else {
                Button { withAnimation(reduced ? nil : SpanMotion.layout) { opened = true } } label:{Text(title).padding(14).background(.thinMaterial,in:Capsule()).matchedGeometryEffect(id:"modal",in:shape)}.buttonStyle(.plain)
            }
        }
    }
}
public struct SpanMotionImageViewer<Content:View>: View {
    let content:Content
    @State private var open = false
    @State private var scale:CGFloat = 1
    public init(@ViewBuilder content:()->Content) { self.content = content() }
    public var body:some View {
        Button { open = true } label:{content.frame(height:140).clipped()}.buttonStyle(.plain)
            .sheet(isPresented:$open) {
                VStack { content.scaleEffect(scale).gesture(MagnificationGesture().onChanged { scale = min(4,max(1,$0)) }).onTapGesture(count:2) { scale = scale > 1 ? 1 : 2 }
                    SpanMotionButton("Close") { open = false; scale = 1 }
                }.padding()
            }
    }
}
public struct SpanMotionSortableStack: View {
    @Binding var items:[String]
    @State private var previous:[String] = []
    @State private var moving:String?
    @State private var offset:CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(items:Binding<[String]>) { _items = items }
    public var body:some View {
        VStack(spacing:6) {
            ForEach(items,id:\.self) { item in
                HStack { Image(systemName:"line.3.horizontal");Text(item);Spacer() }
                    .padding(12).frame(height:48).background(.thinMaterial,in:RoundedRectangle(cornerRadius:10)).contentShape(Rectangle()).offset(y:moving == item ? offset : 0).zIndex(moving == item ? 1 : 0)
                    .gesture(DragGesture().onChanged { g in moving = item;offset = g.translation.height }.onEnded { g in
                        if let index = items.firstIndex(of:item), !items.isEmpty {
                            previous = items; let end = min(items.count-1,max(0,index+Int((g.translation.height/54).rounded())))
                            withAnimation(reduced ? nil : SpanMotion.layout) { items.remove(at:index);items.insert(item,at:end);moving = nil;offset = 0 }
                        }
                    })
            }
            if !previous.isEmpty { SpanMotionButton("Undo",variant:.ghost) { withAnimation(reduced ? nil : SpanMotion.layout) { items = previous; previous = [] } } }
        }
    }
}
public struct SpanMotionSwipeDeck: View {
    @Binding var items:[String]
    @State private var removed:[String] = []
    @State private var drag:CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(items:Binding<[String]>) { _items = items }
    public var body:some View {
        VStack {
            ZStack {
                ForEach(Array(items.prefix(3).enumerated()).reversed(),id:\.element) { entry in
                    RoundedRectangle(cornerRadius:20).fill(Color.accentColor.opacity(0.12+Double(2-entry.offset)*0.12))
                        .overlay(Text(entry.element).font(.title2.weight(.semibold))).frame(height:160).offset(y:CGFloat(entry.offset*8)).scaleEffect(1-CGFloat(entry.offset)*0.05)
                        .offset(x:entry.offset == 0 ? drag : 0).rotationEffect(.degrees(entry.offset == 0 ? Double(drag/12) : 0))
                        .gesture(DragGesture().onChanged { drag = $0.translation.width }.onEnded { g in
                            withAnimation(reduced ? nil : SpanMotion.layout) { if abs(g.translation.width)>70 && !items.isEmpty { removed.append(items.removeFirst()) }; drag = 0 }
                        })
                }
                if items.isEmpty { Text("All cards reviewed") }
            }.frame(height:180)
            HStack { SpanMotionButton("Pass",variant:.outline) { swipe() };SpanMotionButton("Like") { swipe() };SpanMotionButton("Undo",variant:.ghost) { if let item = removed.popLast() { withAnimation(reduced ? nil : SpanMotion.layout) { items.insert(item,at:0) } } } }
        }
    }
    private func swipe() { if !items.isEmpty { withAnimation(reduced ? nil : SpanMotion.layout) { removed.append(items.removeFirst()) } } }
}
public struct SpanMotionSwipeableList: View {
    @Binding var items:[String]
    @State private var opened:String? = nil
    @State private var offset:CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(items:Binding<[String]>) { _items = items }
    public var body:some View {
        VStack(spacing:6) { ForEach(items,id:\.self) { item in
            ZStack(alignment:.trailing) {
                Button { withAnimation(reduced ? nil : SpanMotion.layout) { items.removeAll { $0 == item };opened = nil } } label:{Image(systemName:"trash").foregroundStyle(.white).frame(width:80,height:50).background(.red,in:RoundedRectangle(cornerRadius:10))}.buttonStyle(.plain).accessibilityLabel("Delete "+item)
                HStack { Text(item);Spacer();Image(systemName:"chevron.left") }.padding(12).frame(height:50).background(.regularMaterial,in:RoundedRectangle(cornerRadius:10))
                    .offset(x:opened == item ? offset : 0).gesture(DragGesture().onChanged { g in opened = item;offset = min(0,max(-160,g.translation.width)) }.onEnded { g in
                        withAnimation(reduced ? nil : SpanMotion.layout) { if g.translation.width < -130 { items.removeAll { $0 == item };opened = nil } else { offset = g.translation.width < -35 ? -80 : 0 } }
                    })
            }.clipped()
        } }
    }
}
