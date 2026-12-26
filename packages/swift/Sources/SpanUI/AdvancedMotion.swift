import SwiftUI
import Foundation

// Original native advanced motion controls. Unlike the existing swipe deck,
// sortable stack, and card families, these expose distinct interaction models.

private struct SpanFlipPresentation<Front:View,Back:View>:View,Animatable {
    var degrees:Double
    let front:Front
    let back:Back
    var animatableData:Double {
        get{degrees}
        set{degrees=newValue}
    }
    var body:some View {
        ZStack {
            front.opacity(degrees<90 ? 1:0).accessibilityHidden(degrees>=90)
            back.rotation3DEffect(.degrees(180),axis:(x:0,y:1,z:0))
                .opacity(degrees>=90 ? 1:0).accessibilityHidden(degrees<90)
        }.rotation3DEffect(.degrees(degrees),axis:(x:0,y:1,z:0),perspective:0.55)
    }
}

/// Real native 3D flip with controlled visible face and reduced-motion support.
public struct SpanFlipCard<Front:View,Back:View>:View {
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Binding var flipped:Bool
    let front:Front
    let back:Back
    public init(flipped:Binding<Bool>,@ViewBuilder front:()->Front,@ViewBuilder back:()->Back){
        self._flipped=flipped;self.front=front();self.back=back()
    }
    public var body:some View {
        Button{
            if reduced{flipped.toggle()}
            else{withAnimation(.easeInOut(duration:0.56)){flipped.toggle()}}
        }label:{
            if reduced {
                if flipped{back}else{front}
            }else{
                SpanFlipPresentation(degrees:flipped ? 180:0,front:front,back:back)
            }
        }.buttonStyle(.plain)
         // Keep the actual native Button accessibility role. An artificial
         // wrapper Other can otherwise expose the hidden faces instead.
         .accessibilityLabel("Flip card").accessibilityValue(flipped ? "Back":"Front")
         .accessibilityIdentifier("span-flip-card")
    }
}

public struct SpanCarouselItem:Identifiable {
    public let id:String
    public let title:String
    public let detail:String
    public let icon:String
    public let colors:[Color]
    public init(id:String,title:String,detail:String,icon:String,colors:[Color]){
        self.id=id;self.title=title;self.detail=detail;self.icon=icon;self.colors=colors
    }
}
private struct SpanCarouselArt:View {
    let item:SpanCarouselItem
    let parallax:CGFloat
    var body:some View {
        GeometryReader{ geo in
            ZStack(alignment:.bottomLeading){
                LinearGradient(colors:item.colors.isEmpty ? [.indigo,.blue]:item.colors,startPoint:.topLeading,endPoint:.bottomTrailing)
                Image(systemName:item.icon)
                    .font(.system(size:min(100,geo.size.height*0.55),weight:.light))
                    .foregroundStyle(.white.opacity(0.55))
                    .frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.topTrailing)
                    .padding(22).offset(x:parallax,y:-4)
                    .accessibilityHidden(true)
                Circle().stroke(.white.opacity(0.17),lineWidth:1)
                    .frame(width:geo.size.width*0.68).offset(x:geo.size.width*0.48+parallax,y:-geo.size.height*0.32)
                    .accessibilityHidden(true)
                VStack(alignment:.leading,spacing:5){
                    Text(item.title).font(.system(size:24,weight:.bold,design:.rounded))
                    Text(item.detail).font(.subheadline).opacity(0.8)
                }.foregroundStyle(.white).padding(20)
            }.clipShape(RoundedRectangle(cornerRadius:24,style:.continuous))
        }
    }
}

private struct SpanCarouselButtons:View {
    @Environment(\.colorScheme) private var scheme
    let index:Int
    let total:Int
    let previous:()->Void
    let next:()->Void
    var body:some View{
        let p=SpanPalette(dark:scheme == .dark)
        HStack(spacing:12){
            Button(action:previous){Image(systemName:"chevron.left").font(.system(size:15,weight:.semibold)).frame(width:40,height:40)}
                .buttonStyle(.plain).background(p.fill,in:Circle()).accessibilityLabel("Previous slide")
            Spacer(minLength:0)
            HStack(spacing:5){
                ForEach(0..<total,id:\.self){i in
                    Capsule().fill(i==index ? p.accent:p.border).frame(width:i==index ? 18:6,height:6)
                }
            }.accessibilityHidden(true)
            Spacer(minLength:0)
            Button(action:next){Image(systemName:"chevron.right").font(.system(size:15,weight:.semibold)).frame(width:40,height:40)}
                .buttonStyle(.plain).background(p.fill,in:Circle()).accessibilityLabel("Next slide")
        }.foregroundStyle(p.foreground)
    }
}

/// Native paged carousel with genuine geometric parallax as the user drags.
/// iOS uses the SDK page-style TabView; macOS uses the same original cards
/// and actual controlled navigation buttons.
public struct SpanParallaxCarousel:View {
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Binding var selectedIndex:Int
    let items:[SpanCarouselItem]
    public init(items:[SpanCarouselItem],selectedIndex:Binding<Int>){self.items=items;self._selectedIndex=selectedIndex}
    private var index:Int {items.isEmpty ? 0:min(items.count-1,max(0,selectedIndex))}
    private func change(_ increment:Int){
        guard !items.isEmpty else{return}
        let next=(index+increment+items.count)%items.count
        if reduced{selectedIndex=next}
        else{withAnimation(.spring(response:0.4,dampingFraction:0.82)){selectedIndex=next}}
    }
    @ViewBuilder private var actualPager:some View {
        #if os(iOS)
        GeometryReader{ viewport in
            TabView(selection:Binding(get:{index},set:{selectedIndex=$0})){
                ForEach(items.indices,id:\.self){i in
                    GeometryReader{ page in
                        let delta=page.frame(in:.global).midX-viewport.frame(in:.global).midX
                        SpanCarouselArt(item:items[i],parallax:reduced ? 0:-delta*0.22)
                            .padding(.horizontal,4)
                    }.tag(i)
                }
            }.tabViewStyle(.page(indexDisplayMode:.never))
        }.frame(height:220)
        #else
        SpanCarouselArt(item:items[index],parallax:0).frame(height:220)
        #endif
    }
    public var body:some View {
        VStack(spacing:12){
            if items.isEmpty {Text("No slides")}
            else{
                actualPager
                SpanCarouselButtons(index:index,total:items.count,previous:{change(-1)},next:{change(1)})
            }
        }
    }
}

/// A continuous, cyclic stack carousel: drag the top card to rotate through
/// an actual stack rather than deleting cards like a swipe deck.
public struct SpanStackCarousel:View {
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Binding var selectedIndex:Int
    @GestureState private var drag:CGFloat=0
    let items:[SpanCarouselItem]
    public init(items:[SpanCarouselItem],selectedIndex:Binding<Int>){self.items=items;self._selectedIndex=selectedIndex}
    private var index:Int{items.isEmpty ? 0:min(items.count-1,max(0,selectedIndex))}
    private func change(_ amount:Int){
        guard !items.isEmpty else{return}
        let next=(index+amount+items.count)%items.count
        if reduced{selectedIndex=next}
        else{withAnimation(.spring(response:0.42,dampingFraction:0.78)){selectedIndex=next}}
    }
    public var body:some View {
        VStack(spacing:14){
            if items.isEmpty{Text("No cards")}
            else{
                ZStack{
                    ForEach(Array((0..<min(3,items.count)).reversed()),id:\.self){depth in
                        let itemIndex=(index+depth)%items.count
                        SpanCarouselArt(item:items[itemIndex],parallax:0).frame(height:186)
                            .scaleEffect(1-CGFloat(depth)*0.06)
                            .offset(x:depth==0 ? drag:0,y:-CGFloat(depth)*13)
                            .rotationEffect(.degrees(depth==0 && !reduced ? Double(drag/24):0))
                            .accessibilityHidden(depth != 0)
                    }
                }.padding(.top,28).frame(height:222)
                 .contentShape(Rectangle())
                 .gesture(DragGesture(minimumDistance:3).updating($drag){change,state,_ in state=change.translation.width}
                    .onEnded{event in
                        let distance=event.predictedEndTranslation.width
                        if distance < -65{change(1)}
                        else if distance > 65{change(-1)}
                    })
                 .animation(reduced ? nil:.spring(response:0.38,dampingFraction:0.8),value:index)
                 .animation(reduced ? nil:.spring(response:0.34,dampingFraction:0.82),value:drag==0)
                SpanCarouselButtons(index:index,total:items.count,previous:{change(-1)},next:{change(1)})
            }
        }
    }
}

public struct SpanSwipeActionItem:Identifiable,Hashable {
    public let id:String
    public let title:String
    public let detail:String
    public var archived:Bool
    public var favorite:Bool
    public init(id:String,title:String,detail:String,archived:Bool=false,favorite:Bool=false){
        self.id=id;self.title=title;self.detail=detail;self.archived=archived;self.favorite=favorite
    }
}

/// Uses the platform's actual native list swipe actions, distinct from the
/// existing dismissible swipeable-list. Archive and favorite update caller
/// state; delete removes the selected item.
public struct SpanSwipeActions:View {
    @Environment(\.colorScheme) private var scheme
    @Binding var items:[SpanSwipeActionItem]
    public init(items:Binding<[SpanSwipeActionItem]>){self._items=items}
    private func archive(_ id:String){if let i=items.firstIndex(where:{$0.id==id}){items[i].archived.toggle()}}
    private func favorite(_ id:String){if let i=items.firstIndex(where:{$0.id==id}){items[i].favorite.toggle()}}
    private func remove(_ id:String){items.removeAll{$0.id==id}}
    private func row(_ item:SpanSwipeActionItem)->some View{
        let p=SpanPalette(dark:scheme == .dark)
        return HStack(spacing:12){
            Image(systemName:item.archived ? "archivebox":item.favorite ? "star.fill":"doc")
                .font(.system(size:18)).foregroundStyle(item.favorite ? .orange:p.accent)
                .frame(width:34,height:34).background(p.fill,in:RoundedRectangle(cornerRadius:11))
                .accessibilityHidden(true)
            VStack(alignment:.leading,spacing:4){
                Text(item.title).font(.system(size:15,weight:.semibold)).foregroundStyle(p.foreground)
                Text(item.archived ? "Archived":item.detail).font(.caption).foregroundStyle(p.muted)
            }
            Spacer()
        }.contentShape(Rectangle())
    }
    public var body:some View {
        List {
            ForEach(items){item in
                #if os(iOS)
                row(item)
                    .swipeActions(edge:.trailing,allowsFullSwipe:false){
                        Button(role:.destructive){remove(item.id)}label:{Label("Delete",systemImage:"trash")}
                        Button{archive(item.id)}label:{Label(item.archived ? "Restore":"Archive",systemImage:"archivebox")}.tint(.indigo)
                    }
                    .swipeActions(edge:.leading,allowsFullSwipe:false){
                        Button{favorite(item.id)}label:{Label(item.favorite ? "Unfavorite":"Favorite",systemImage:"star")}.tint(.orange)
                    }
                #else
                row(item).contextMenu {
                    Button(item.archived ? "Restore":"Archive"){archive(item.id)}
                    Button(item.favorite ? "Unfavorite":"Favorite"){favorite(item.id)}
                    Button("Delete",role:.destructive){remove(item.id)}
                }
                #endif
            }
        }.listStyle(.plain).scrollContentBackground(.hidden)
    }
}

enum SpanDragGrid {
    static func snap(_ input:CGFloat, limit:CGFloat,step:CGFloat)->CGFloat {
        let bounded=min(max(0,limit),max(-max(0,limit),input))
        let snapped=(bounded/max(1,step)).rounded()*max(1,step)
        return min(max(0,limit),max(-max(0,limit),snapped))
    }
}

/// A real native free-drag surface with bounded grid snapping. Unlike a
/// sortable stack, it moves a free card relative to the host surface.
public struct SpanDraggableCard<Card:View>:View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduced
    @GestureState private var translation:CGSize = .zero
    @Binding var offset:CGSize
    let snapStep:CGFloat
    let content:Card
    public init(offset:Binding<CGSize>,snapStep:CGFloat=24,@ViewBuilder content:()->Card){
        self._offset=offset;self.snapStep=max(1,snapStep);self.content=content()
    }
    private func clamp(_ value:CGFloat,_ limit:CGFloat)->CGFloat {min(max(0,limit),max(-max(0,limit),value))}
    public var body:some View {
        let p=SpanPalette(dark:scheme == .dark)
        GeometryReader{geo in
            let cardWidth=min(148,geo.size.width*0.55),cardHeight:CGFloat=76
            let xLimit=max(0,(geo.size.width-cardWidth)/2-4),yLimit=max(0,(geo.size.height-cardHeight)/2-4)
            ZStack {
                RoundedRectangle(cornerRadius:20,style:.continuous).fill(p.fill)
                Canvas{context,size in
                    var lines=Path()
                    for x in stride(from:(size.width/2).truncatingRemainder(dividingBy:snapStep),through:size.width,by:snapStep){
                        lines.move(to:CGPoint(x:x,y:0));lines.addLine(to:CGPoint(x:x,y:size.height))
                    }
                    for y in stride(from:(size.height/2).truncatingRemainder(dividingBy:snapStep),through:size.height,by:snapStep){
                        lines.move(to:CGPoint(x:0,y:y));lines.addLine(to:CGPoint(x:size.width,y:y))
                    }
                    context.stroke(lines,with:.color(p.border.opacity(0.5)),lineWidth:0.5)
                }.clipShape(RoundedRectangle(cornerRadius:20,style:.continuous)).allowsHitTesting(false).accessibilityHidden(true)
                content.frame(width:cardWidth,height:cardHeight)
                    .background(p.surface,in:RoundedRectangle(cornerRadius:16,style:.continuous))
                    .shadow(color:.black.opacity(0.1),radius:7,x:0,y:3)
                    .offset(x:clamp(offset.width+translation.width,xLimit),y:clamp(offset.height+translation.height,yLimit))
                    .gesture(DragGesture(minimumDistance:2).updating($translation){event,value,_ in value=event.translation}
                        .onEnded{event in
                            let next=CGSize(width:SpanDragGrid.snap(offset.width+event.translation.width,limit:xLimit,step:snapStep),
                                            height:SpanDragGrid.snap(offset.height+event.translation.height,limit:yLimit,step:snapStep))
                            if reduced{offset=next}
                            else{withAnimation(.spring(response:0.4,dampingFraction:0.78)){offset=next}}
                        })
                    .accessibilityElement(children:.combine)
                    .accessibilityLabel("Move this card")
                    .accessibilityValue("Offset: \(Int(offset.width)), \(Int(offset.height))")
                    .accessibilityAdjustableAction{direction in
                        switch direction{
                        case .increment:offset.width=SpanDragGrid.snap(offset.width+snapStep,limit:xLimit,step:snapStep)
                        case .decrement:offset.width=SpanDragGrid.snap(offset.width-snapStep,limit:xLimit,step:snapStep)
                        @unknown default:break
                        }
                    }
            }
        }.frame(height:240)
    }
}
