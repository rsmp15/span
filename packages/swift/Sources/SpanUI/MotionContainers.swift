// MIT (c) 2026 beUI and Saurabh; native SwiftUI adaptations.
import SwiftUI
public enum SpanMotionCardVariant { case outlined, muted }
public enum SpanMotionCardSize { case standard, compact }

private struct SpanMotionCardPressStyle:ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduced
    let disableAnimation:Bool
    func makeBody(configuration:Configuration)->some View{
        let motion = !reduced && !disableAnimation
        return configuration.label
            .scaleEffect(motion && configuration.isPressed ? 0.985:1)
            .opacity(!motion && configuration.isPressed ? 0.85:1)
            .animation(motion ? SpanMotion.press:nil,value:configuration.isPressed)
    }
}

/// MIT beUI Card behavior: source 16pt surface radius, 2pt selection ring
/// faded independently in 200ms, 0.985 physical press spring, original native content.
public struct SpanMotionCard<Content:View>: View {
    let title:String, content:Content
    @Binding var selected:Bool
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.colorScheme) private var scheme
    @Environment(\.isEnabled) private var enabled
    let variant:SpanMotionCardVariant
    let size:SpanMotionCardSize
    let disableAnimation:Bool
    public init(_ title:String,selected:Binding<Bool>,variant:SpanMotionCardVariant = .outlined,
                size:SpanMotionCardSize = .standard,disableAnimation:Bool=false,@ViewBuilder content:()->Content) {
        self.title=title;self._selected=selected;self.variant=variant;self.size=size
        self.disableAnimation=disableAnimation;self.content=content()
    }
    public var body:some View {
        let p=SpanPalette(dark:scheme == .dark)
        let pad:CGFloat=size == .standard ? 24:16
        return Button {
            selected.toggle()
        } label:{
            VStack(alignment:.leading,spacing:pad) {
                Text(title).font(.system(size:15,weight:.semibold)).foregroundStyle(p.foreground)
                content
            }.multilineTextAlignment(.leading).padding(pad).frame(maxWidth:.infinity,alignment:.leading)
                .background(variant == .outlined ? p.background : p.surface,in:RoundedRectangle(cornerRadius:16,style:.continuous))
                .overlay(RoundedRectangle(cornerRadius:16,style:.continuous)
                    .strokeBorder(variant == .outlined ? p.border:.clear,lineWidth:1))
                .overlay {RoundedRectangle(cornerRadius:17,style:.continuous).stroke(Color.accentColor,lineWidth:2)
                    .padding(-1).opacity(selected ? 1:0)
                    .animation(reduced || disableAnimation ? nil:.easeInOut(duration:0.2),value:selected).allowsHitTesting(false)}
                .contentShape(Rectangle())
        }.buttonStyle(SpanMotionCardPressStyle(disableAnimation:disableAnimation))
         .opacity(enabled ? 1:0.5).accessibilityLabel(title).accessibilityAddTraits(selected ? .isSelected:[])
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
private struct SpanMotionRowHeights:PreferenceKey {
    static var defaultValue:[String:CGFloat]=[:]
    static func reduce(value:inout [String:CGFloat],nextValue:()->[String:CGFloat]){
        value.merge(nextValue(),uniquingKeysWith:{_,new in new})
    }
}

/// MIT beUI SortableList behavior: measured row heights, live midpoint
/// permutation/reflow, handle drag and long-press body drag, undo and
/// native accessibility reorder actions.
public struct SpanMotionSortableStack: View {
    @Binding var items:[String]
    @State private var previous:[String]=[]
    @State private var preview:[String]=[]
    @State private var before:[String]=[]
    @State private var heights:[String:CGFloat]=[:]
    @State private var moving:String?
    @State private var dragStart:CGFloat=0
    @State private var dragTop:CGFloat=0
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.colorScheme) private var scheme
    let gap:CGFloat
    let disableAnimation:Bool
    let onPositionChange:((String,Int)->Void)?
    let renderRow:((String)->AnyView)?
    public init(items:Binding<[String]>,gap:CGFloat=8,disableAnimation:Bool=false,
                onPositionChange:((String,Int)->Void)?=nil,renderRow:((String)->AnyView)?=nil){
        self._items=items;self.gap=max(0,gap);self.disableAnimation=disableAnimation;self.onPositionChange=onPositionChange
        self.renderRow=renderRow
    }
    private var motion:Bool{!reduced && !disableAnimation}
    private var order:[String]{moving == nil ? items:preview}
    private var total:CGFloat {order.reduce(0){$0+(heights[$1] ?? 52)}+gap*CGFloat(max(0,order.count-1))}
    private func top(_ id:String)->CGFloat{SpanSortablePhysics.top(of:id,in:order,heights:heights,gap:gap)}
    private func update(id:String,translation:CGFloat){
        if moving == nil {
            guard items.contains(id) else{return}
            before=items;preview=items;dragStart=SpanSortablePhysics.top(of:id,in:items,heights:heights,gap:gap)
            moving=id
        }
        guard moving==id else{return}
        dragTop=min(total-(heights[id] ?? 52)+SpanSortablePhysics.overdrag,max(-SpanSortablePhysics.overdrag,dragStart+translation))
        let final=SpanSortablePhysics.target(top:dragTop,excluding:id,order:preview,heights:heights,gap:gap)
        if preview.firstIndex(of:id) != final {
            var next=preview.filter{$0 != id};next.insert(id,at:min(final,next.count))
            if motion {withAnimation(SpanSortablePhysics.reflow){preview=next}}else{preview=next}
            onPositionChange?(id,final)
        }
    }
    private func finish(_ id:String){
        guard moving==id else{return}
        let final=preview
        if final != before && Set(final)==Set(items){previous=before}
        let change={
            if Set(final)==Set(items){items=final}
            moving=nil;preview=[];dragTop=0
        }
        if motion{withAnimation(SpanSortablePhysics.reflow,change)}else{change()}
    }
    private func move(_ id:String,amount:Int){
        guard let i=items.firstIndex(of:id) else{return}
        let to=min(items.count-1,max(0,i+amount));guard to != i else{return}
        previous=items
        let change={items.remove(at:i);items.insert(id,at:to)}
        if motion{withAnimation(SpanSortablePhysics.reflow,change)}else{change()}
        onPositionChange?(id,to)
    }
    public var body:some View {
        let p=SpanPalette(dark:scheme == .dark)
        return VStack(alignment:.leading,spacing:12){
            ZStack(alignment:.topLeading){
                ForEach(items,id:\.self){ item in
                    HStack(spacing:6){
                        Image(systemName:"line.3.horizontal").font(.system(size:18))
                            .foregroundStyle(p.muted).frame(width:44,height:44).contentShape(Rectangle())
                            .gesture(DragGesture(minimumDistance:4,coordinateSpace:.global).onChanged{update(id:item,translation:$0.translation.height)}.onEnded{_ in finish(item)})
                            .accessibilityLabel("Drag handle "+item)
                        Group {
                            if let renderRow {renderRow(item)}
                            else {Text(item).font(.system(size:16,weight:.medium)).foregroundStyle(p.foreground)}
                        }.frame(maxWidth:.infinity,alignment:.leading).padding(.vertical,8).contentShape(Rectangle())
                            .gesture(LongPressGesture(minimumDuration:0.22).sequenced(before:DragGesture(minimumDistance:0,coordinateSpace:.global))
                                .onChanged{ value in
                                    if case .second(true,let drag?)=value {update(id:item,translation:drag.translation.height)}
                                }.onEnded{_ in finish(item)})
                    }.padding(.trailing,12).padding(.leading,4).padding(.vertical,4)
                     .frame(maxWidth:.infinity,alignment:.leading)
                     .background(p.surface,in:RoundedRectangle(cornerRadius:16,style:.continuous))
                     .overlay(RoundedRectangle(cornerRadius:16,style:.continuous).stroke(moving==item ? p.accent:p.border,lineWidth:moving==item ? 2:1))
                     .background(GeometryReader{geo in Color.clear.preference(key:SpanMotionRowHeights.self,value:[item:geo.size.height])})
                     .scaleEffect(moving==item && motion ? 1.03:1)
                     .offset(y:moving==item ? dragTop:top(item)).zIndex(moving==item ? 10:0)
                     .accessibilityElement(children:.contain)
                     .accessibilityAction(named:Text("Move up")){move(item,amount:-1)}
                     .accessibilityAction(named:Text("Move down")){move(item,amount:1)}
                     .accessibilityAction(named:Text("Move to top")){move(item,amount:-items.count)}
                     .accessibilityAction(named:Text("Move to bottom")){move(item,amount:items.count)}
                }
            }.frame(height:total,alignment:.topLeading).onPreferenceChange(SpanMotionRowHeights.self){heights=$0}
            if !previous.isEmpty{
                SpanMotionButton("Undo",variant:.ghost){
                    let old=previous
                    let change={if Set(old)==Set(items){items=old};previous=[]}
                    if motion{withAnimation(SpanSortablePhysics.reflow,change)}else{change()}
                }
            }
        }
    }
}

private struct SpanDeckFlight:Identifiable {
    let id=UUID()
    let item:String
    let direction:SpanMotionSwipeDirection
    var offset:CGSize
    var tilt:Double
    var opacity:Double
}

/// MIT source-backed swipe deck with two-dimensional rubber-band drag,
/// directional threshold/flick decisions, tilt, progress-based stack lean,
/// release flight/fade and explicit direction-aware undo. This preserves the
/// existing remaining-items binding; optional callbacks expose decisions.
public struct SpanMotionSwipeDeck: View {
    @Binding var items:[String]
    @State private var decisions:[SpanMotionSwipeDecision]=[]
    @State private var drag:CGSize = .zero
    @State private var velocity=SpanGestureVelocity()
    @State private var gestureActive=false
    @State private var grabbedTop=true
    @State private var armed:SpanMotionSwipeDirection?
    @State private var flights:[SpanDeckFlight]=[]
    @State private var width:CGFloat=300
    @State private var restore:CGSize = .zero
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.colorScheme) private var scheme
    let threshold:CGFloat
    let visible:Int
    let aspectRatio:CGFloat
    let disableAnimation:Bool
    let controls:Bool
    let renderCard:((String)->AnyView)?
    let onSwipe:((String,SpanMotionSwipeDirection)->Void)?
    let onUndo:((String,SpanMotionSwipeDirection)->Void)?
    let onThresholdChange:((SpanMotionSwipeDirection?)->Void)?
    public init(items:Binding<[String]>,threshold:CGFloat=110,visible:Int=3,aspectRatio:CGFloat=3.0/4,
                disableAnimation:Bool=false,controls:Bool=true,renderCard:((String)->AnyView)?=nil,onSwipe:((String,SpanMotionSwipeDirection)->Void)?=nil,
                onUndo:((String,SpanMotionSwipeDirection)->Void)?=nil,
                onThresholdChange:((SpanMotionSwipeDirection?)->Void)?=nil){
        self._items=items;self.threshold=max(1,threshold);self.visible=max(1,visible)
        self.aspectRatio=max(0.25,aspectRatio);self.disableAnimation=disableAnimation
        self.controls=controls;self.renderCard=renderCard
        self.onSwipe=onSwipe;self.onUndo=onUndo;self.onThresholdChange=onThresholdChange
    }
    private var motion:Bool{!reduced && !disableAnimation}
    private var progress:CGFloat {min(1,abs(drag.width)/threshold)}
    @ViewBuilder private func card(_ item:String,depth:Int)->some View {
        if let renderCard {renderCard(item).frame(maxWidth:.infinity,maxHeight:.infinity).clipShape(RoundedRectangle(cornerRadius:16,style:.continuous))}
        else {
            RoundedRectangle(cornerRadius:16,style:.continuous)
                .fill(LinearGradient(colors:[Color.accentColor.opacity(0.22+Double(min(depth,2))*0.05),Color.accentColor.opacity(0.45)],
                    startPoint:.topLeading,endPoint:.bottomTrailing))
                // A native default card is opaque; tinting the entire stack
                // must never expose text on cards behind the front card.
                .background(SpanPalette(dark:scheme == .dark).surface,
                            in:RoundedRectangle(cornerRadius:16,style:.continuous))
                .overlay(Text(item).font(.title.weight(.semibold)))
                .overlay(RoundedRectangle(cornerRadius:16).stroke(.primary.opacity(0.1),lineWidth:1))
        }
    }
    private func update(_ change:DragGesture.Value,midY:CGFloat){
        if !gestureActive{gestureActive=true;grabbedTop=change.startLocation.y<midY;velocity.reset()}
        velocity.observe(change)
        drag=CGSize(width:change.translation.width,height:motion ? SpanDeckPhysics.rubber(change.translation.height):0)
        let next:SpanMotionSwipeDirection?=drag.width>threshold ? .right:drag.width < -threshold ? .left:nil
        if next != armed {armed=next;onThresholdChange?(next)}
    }
    private func finish(_ change:DragGesture.Value) {
        let speed=velocity.value
        let direction=SpanDeckPhysics.release(x:change.translation.width,velocity:speed.width,threshold:threshold)
        gestureActive=false;velocity.reset()
        if armed != nil{armed=nil;onThresholdChange?(nil)}
        if let direction {swipe(direction,release:speed)}
        else if motion {withAnimation(SpanDeckPhysics.springBack){drag = .zero}}
        else {drag = .zero}
    }
    private func swipe(_ direction:SpanMotionSwipeDirection,release:CGSize = .zero){
        guard let item=items.first else{return}
        let sign:CGFloat=direction == .right ? 1:-1
        if motion {
            let flight=SpanDeckFlight(item:item,direction:direction,offset:drag,tilt:SpanDeckPhysics.tilt(drag.width,grabTop:grabbedTop),opacity:1)
            flights.append(flight)
            withAnimation(SpanMotion.layout){items.removeFirst();drag = .zero}
            decisions.append(.init(item:item,direction:direction))
            Task { @MainActor in
                await Task.yield()
                let target=sign*max(1,width)*2
                let distance=target-flight.offset.width
                let normalized=distance == 0 ? 0:release.width/distance
                withAnimation(.interpolatingSpring(mass:0.6,stiffness:180,damping:30,initialVelocity:Double(normalized))){
                    if let i=flights.firstIndex(where:{$0.id==flight.id}){
                        flights[i].offset=CGSize(width:target,height:flight.offset.height+(release.height == 0 ? -width*0.25:release.height*0.12))
                        flights[i].tilt=SpanDeckPhysics.tilt(target,grabTop:grabbedTop)
                    }
                }
                try? await Task.sleep(nanoseconds:140_000_000)
                withAnimation(.timingCurve(0.16,1,0.3,1,duration:0.16)){
                    if let i=flights.firstIndex(where:{$0.id==flight.id}){flights[i].opacity=0}
                }
                try? await Task.sleep(nanoseconds:180_000_000)
                flights.removeAll{$0.id==flight.id}
            }
        } else {items.removeFirst();decisions.append(.init(item:item,direction:direction));drag = .zero}
        onSwipe?(item,direction)
    }
    private func undo(){
        guard let decision=decisions.popLast() else{return}
        flights.removeAll{$0.item==decision.item}
        let sign:CGFloat=decision.direction == .right ? 1:-1
        restore=motion ? CGSize(width:sign*width*1.4,height:0):.zero
        items.insert(decision.item,at:0)
        if motion {
            Task { @MainActor in
                await Task.yield()
                withAnimation(SpanDeckPhysics.springBack){restore = .zero}
            }
        }
        onUndo?(decision.item,decision.direction)
    }
    private func badge(_ direction:SpanMotionSwipeDirection)->some View {
        let sign:CGFloat=direction == .right ? 1:-1
        let amount=gestureActive ? min(1,max(0,(drag.width*sign-threshold*0.25)/(threshold*0.75))):0
        return Text(direction == .right ? "LIKE":"PASS").font(.system(size:20,weight:.bold,design:.rounded))
            .foregroundStyle(direction == .right ? .green:.red).padding(8)
            .overlay(RoundedRectangle(cornerRadius:8).stroke(direction == .right ? Color.green:.red,lineWidth:2))
            .rotationEffect(.degrees(direction == .right ? -12:12)).opacity(amount)
    }
    public var body:some View {
        VStack(spacing:12){
            GeometryReader{geo in
                ZStack{
                    if items.isEmpty{Text("All cards reviewed").font(.subheadline).foregroundStyle(.secondary)}
                    ForEach(Array(items.prefix(visible).enumerated()).reversed(),id:\.element){entry in
                        let slot=max(0,CGFloat(entry.offset)-(entry.offset>0 ? progress:0))
                        let top=entry.offset==0
                        card(entry.element,depth:entry.offset)
                            .overlay(alignment:.topLeading){if top && motion{badge(.right).padding(22)}}
                            .overlay(alignment:.topTrailing){if top && motion{badge(.left).padding(22)}}
                            // MIT source stack transformOrigin is bottom, not center.
                            .scaleEffect(1-slot*SpanDeckPhysics.depthScale,anchor:.bottom)
                            .offset(y:slot*SpanDeckPhysics.depthOffset)
                            .offset(x:top ? drag.width+restore.width:0,y:top ? drag.height+restore.height:0)
                            .rotationEffect(.degrees(top && motion ? SpanDeckPhysics.tilt(drag.width,grabTop:grabbedTop):0))
                            .gesture(DragGesture(minimumDistance:5,coordinateSpace:.global).onChanged{if top{update($0,midY:geo.frame(in:.global).midY)}}.onEnded{if top{finish($0)}})
                            .allowsHitTesting(top)
                            .accessibilityHidden(!top)
                            .accessibilityElement(children:.ignore)
                            .accessibilityLabel(entry.element)
                            .accessibilityAction(named:Text("Pass")){swipe(.left)}
                            .accessibilityAction(named:Text("Like")){swipe(.right)}
                            .accessibilityAction(named:Text("Undo")){undo()}
                    }
                    ForEach(flights){flight in
                        card(flight.item,depth:0).offset(flight.offset).rotationEffect(.degrees(flight.tilt)).opacity(flight.opacity)
                            .allowsHitTesting(false).accessibilityHidden(true)
                    }
                }.onAppear{width=geo.size.width}.onChange(of:geo.size.width){width=$0}
            }.aspectRatio(aspectRatio,contentMode:.fit).padding(.bottom,CGFloat(visible-1)*SpanDeckPhysics.depthOffset)
            if controls { HStack(spacing:16){
                Button{swipe(.left)}label:{Image(systemName:"xmark").font(.system(size:22,weight:.semibold)).foregroundStyle(.red).frame(width:56,height:56).background(Color.red.opacity(0.12),in:Circle())}
                    .buttonStyle(.plain).disabled(items.isEmpty).accessibilityLabel("Pass")
                Button{undo()}label:{Image(systemName:"arrow.uturn.backward").font(.system(size:17,weight:.medium)).foregroundStyle(.secondary).frame(width:44,height:44).background(Color.secondary.opacity(0.12),in:Circle())}
                    .buttonStyle(.plain).disabled(decisions.isEmpty).accessibilityLabel("Undo")
                Button{swipe(.right)}label:{Image(systemName:"heart.fill").font(.system(size:22,weight:.semibold)).foregroundStyle(.green).frame(width:56,height:56).background(Color.green.opacity(0.12),in:Circle())}
                    .buttonStyle(.plain).disabled(items.isEmpty).accessibilityLabel("Like")
            } }
        }
    }
}

/// MIT beUI swipeable-list behavior: real two-sided native SwiftUI swipe
/// panels, source thresholds/settle spring, full-swipe outer action, and a
/// single open row. Unlike system-list swipe actions, this exposes the
/// source rubber-band and arming behavior to caller configuration.
public struct SpanMotionSwipeableList: View {
    @Binding var items:[String]
    @State private var opened:String?
    @State private var openSide:SpanMotionSwipeListSide?
    @State private var dragging:String?
    @State private var offset:CGFloat=0
    @State private var startOffset:CGFloat=0
    @State private var velocity=SpanGestureVelocity()
    @State private var armed=false
    @State private var width:CGFloat=300
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.colorScheme) private var scheme
    let leftActions:[SpanMotionListAction]
    let rightActions:[SpanMotionListAction]
    let actionWidth:CGFloat
    let fullSwipe:Bool
    let closeOnAction:Bool
    let disableAnimation:Bool
    let onAction:((String,SpanMotionListAction,SpanMotionSwipeListSide,Bool)->Void)?
    let onThresholdChange:((String,SpanMotionSwipeListSide,Bool)->Void)?
    public init(items:Binding<[String]>,leftActions:[SpanMotionListAction]=[.favorite],
                rightActions:[SpanMotionListAction]=[.delete],actionWidth:CGFloat=72,fullSwipe:Bool=true,
                closeOnAction:Bool=true,disableAnimation:Bool=false,
                onAction:((String,SpanMotionListAction,SpanMotionSwipeListSide,Bool)->Void)?=nil,
                onThresholdChange:((String,SpanMotionSwipeListSide,Bool)->Void)?=nil){
        self._items=items;self.leftActions=leftActions;self.rightActions=rightActions
        self.actionWidth=max(44,actionWidth);self.fullSwipe=fullSwipe;self.closeOnAction=closeOnAction
        self.disableAnimation=disableAnimation;self.onAction=onAction;self.onThresholdChange=onThresholdChange
    }
    private var motion:Bool{!reduced && !disableAnimation}
    private var leftWidth:CGFloat{CGFloat(leftActions.count)*actionWidth}
    private var rightWidth:CGFloat{CGFloat(rightActions.count)*actionWidth}
    private func animated(_ animation:Animation,_ changes:()->Void){
        if motion{withAnimation(animation,changes)}else{changes()}
    }
    private func update(_ item:String,event:DragGesture.Value){
        if dragging == nil {
            guard abs(event.translation.width)>abs(event.translation.height) else{return}
            if opened != item {opened=item;openSide=nil;offset=0}
            dragging=item;startOffset=offset;velocity.reset();armed=false
        }
        guard dragging==item else{return}
        velocity.observe(event)
        let raw=startOffset+event.translation.width
        let maxLeft=leftWidth>0 ? (fullSwipe ? width:leftWidth):0
        let maxRight=rightWidth>0 ? (fullSwipe ? width:rightWidth):0
        offset=raw>maxLeft ? maxLeft+SpanSwipeListPhysics.rubber(raw-maxLeft,dimension:width)
            : raw < -maxRight ? -maxRight+SpanSwipeListPhysics.rubber(raw+maxRight,dimension:width):raw
        let extent=offset>0 ? leftWidth:rightWidth
        let next=fullSwipe && extent>0 && abs(offset)>SpanSwipeListPhysics.threshold(actionExtent:extent,rowWidth:width)
        if next != armed {animated(SpanSwipeListPhysics.arm){armed=next};onThresholdChange?(item,offset>0 ? .left:.right,next)}
    }
    private func finish(_ item:String){
        guard dragging==item else{return}
        dragging=nil;let speed=velocity.value.width;velocity.reset()
        if armed {
            let side:SpanMotionSwipeListSide=offset>0 ? .left:.right
            let action=side == .left ? leftActions.first:rightActions.last
            if let action{run(item,action:action,side:side,full:true);return}
        }
        let side=SpanSwipeListPhysics.release(offset:offset,velocity:speed,open:openSide,leftWidth:leftWidth,rightWidth:rightWidth)
        animated(SpanSwipeListPhysics.settle){
            openSide=side;offset=side == .left ? leftWidth:side == .right ? -rightWidth:0
            armed=false;if side==nil{opened=nil}
        }
    }
    private func run(_ item:String,action:SpanMotionListAction,side:SpanMotionSwipeListSide,full:Bool){
        onAction?(item,action,side,full)
        if full {
            animated(SpanSwipeListPhysics.commit){offset=side == .left ? width:-width}
            Task{ @MainActor in
                try? await Task.sleep(nanoseconds:motion ? 220_000_000:0)
                if action.removesItem{animated(SpanSwipeListPhysics.commit){items.removeAll{$0==item}}}
                else{try? await Task.sleep(nanoseconds:320_000_000)}
                if opened==item{animated(SpanSwipeListPhysics.settle){opened=nil;openSide=nil;offset=0;armed=false}}
            }
        } else {
            animated(SpanSwipeListPhysics.settle){
                if action.removesItem{items.removeAll{$0==item}}
                if closeOnAction || action.removesItem{opened=nil;openSide=nil;offset=0;armed=false}
            }
        }
    }
    private func panel(_ item:String,side:SpanMotionSwipeListSide,actions:[SpanMotionListAction])->some View{
        HStack(spacing:0){
            ForEach(actions){action in
                let outer=side == .left ? action.id==actions.first?.id:action.id==actions.last?.id
                let isArmed=opened==item && armed && (side == .left ? offset>0:offset<0)
                Button{run(item,action:action,side:side,full:false)}label:{
                    VStack(spacing:4){Image(systemName:action.icon).font(.system(size:20));Text(action.label).font(.caption2)}
                        .foregroundStyle(.white).frame(width:isArmed && outer ? max(actionWidth,abs(offset)):actionWidth,height:60)
                        .background(action.tint)
                }.buttonStyle(.plain).accessibilityLabel(action.label+" "+item)
            }
        }.clipShape(RoundedRectangle(cornerRadius:16,style:.continuous))
         .accessibilityHidden(opened != item || (side == .left ? offset<=0:offset>=0))
    }
    public var body:some View{
        let p=SpanPalette(dark:scheme == .dark)
        return VStack(spacing:8){
            ForEach(items,id:\.self){item in
                GeometryReader { geo in
                ZStack{
                    HStack{panel(item,side:.left,actions:leftActions);Spacer(minLength:0)}
                    HStack{Spacer(minLength:0);panel(item,side:.right,actions:rightActions)}
                    HStack{
                        Text(item).font(.system(size:16,weight:.medium));Spacer();Image(systemName:"chevron.left.chevron.right").font(.caption).foregroundStyle(p.muted)
                    }.foregroundStyle(p.foreground).padding(12).frame(height:60)
                     .background(p.surface,in:RoundedRectangle(cornerRadius:16,style:.continuous))
                     .overlay(RoundedRectangle(cornerRadius:16).stroke(p.border.opacity(0.65),lineWidth:1))
                     .contentShape(Rectangle()).offset(x:opened==item ? offset:0)
                     .onTapGesture{if opened==item{animated(SpanSwipeListPhysics.settle){opened=nil;openSide=nil;offset=0;armed=false}}}
                     .simultaneousGesture(DragGesture(minimumDistance:10,coordinateSpace:.global).onChanged{update(item,event:$0)}.onEnded{_ in finish(item)})
                     .accessibilityAction(named:Text("Reveal left actions")){opened=item;openSide = .left;animated(SpanSwipeListPhysics.settle){offset=leftWidth}}
                     .accessibilityAction(named:Text("Reveal right actions")){opened=item;openSide = .right;animated(SpanSwipeListPhysics.settle){offset = -rightWidth}}
                }.frame(width:geo.size.width,height:60).clipped()
                 .onAppear{width=geo.size.width}.onChange(of:geo.size.width){width=$0}
                }.frame(height:60)
            }
        }
    }
}
