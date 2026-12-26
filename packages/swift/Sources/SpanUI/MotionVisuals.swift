// MIT (c) 2026 beUI and Saurabh; SwiftUI motion adaptations.
import SwiftUI

public struct SpanMotionNumber: View {
    let value:Int
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(_ value:Int) { self.value = value }
    public var body:some View {
        HStack(spacing:0) { ForEach(Array(String(value).enumerated()),id:\.offset) { entry in
            Text(String(entry.element)).id(entry.element).transition(reduced ? .identity : .offset(y:18).combined(with:.opacity)).font(.largeTitle.monospacedDigit().weight(.semibold))
        } }.clipped().animation(reduced ? nil : .timingCurve(0.16,1,0.3,1,duration:0.9),value:value)
         .accessibilityElement(children:.ignore).accessibilityLabel(String(value))
    }
}
public struct SpanMotionTextAnimation: View {
    let text:String
    @State private var visible = 0
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(_ text:String) { self.text = text }
    public var body:some View {
        let words = text.split(separator:" ").map(String.init)
        SpanFlowLayout { ForEach(words.indices,id:\.self) { i in
            Text(words[i]).font(.title2.weight(.medium)).opacity(reduced || visible > i ? 1 : 0).offset(y: reduced || visible > i ? 0 : 12)
        } }.task(id:text) {
            visible = reduced ? words.count : 0
            for i in words.indices {
                guard !Task.isCancelled else { return }
                withAnimation(.interpolatingSpring(mass:1.2,stiffness:140,damping:26)) { visible = i+1 }
                try? await Task.sleep(nanoseconds:90_000_000)
            }
        }.accessibilityElement(children:.ignore).accessibilityLabel(text)
    }
}
public struct SpanMotionAnimatedBadge: View {
    let status:String, icon:String, color:Color
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(_ status:String, icon:String = "checkmark.circle.fill",color:Color = .green) { self.status = status; self.icon = icon; self.color = color }
    public var body:some View {
        HStack(spacing:6) { Image(systemName:icon); Text(status).font(.caption.weight(.semibold)) }.id(status)
            .transition(reduced ? .identity : .opacity.combined(with:.offset(y:8))).foregroundStyle(color)
            .padding(.horizontal,12).padding(.vertical,7).background(color.opacity(0.12),in:Capsule())
            .animation(reduced ? nil : SpanMotion.swap,value:status)
    }
}
public struct SpanMotionAlert: View {
    let title:String, detail:String, color:Color
    @Binding var visible:Bool
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(_ title:String, detail:String, color:Color = .blue, visible:Binding<Bool>) { self.title = title; self.detail = detail; self.color = color; _visible = visible }
    public var body:some View {
        if visible {
            HStack(alignment:.top) {
                Image(systemName:"info.circle.fill").foregroundStyle(color)
                VStack(alignment:.leading,spacing:4) { Text(title).font(.headline); Text(detail).font(.subheadline).foregroundStyle(.secondary) }
                Spacer()
                Button { withAnimation(reduced ? nil : .timingCurve(0.16,1,0.3,1,duration:0.22)) { visible = false } } label:{ Image(systemName:"xmark") }.buttonStyle(.plain).accessibilityLabel("Dismiss")
            }.padding(14).background(color.opacity(0.1),in:RoundedRectangle(cornerRadius:12))
            .transition(reduced ? .opacity : .opacity.combined(with:.offset(y:-6)).combined(with:.scale(scale:0.98,anchor:.top)))
        }
    }
}
public struct SpanMotionToast: View {
    let title:String
    @Binding var shown:Bool
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(_ title:String,shown:Binding<Bool>) { self.title = title; _shown = shown }
    public var body:some View {
        if shown {
            Button { withAnimation(reduced ? nil : SpanMotion.easeOut) { shown = false } } label: {
                HStack { Image(systemName:"checkmark.circle.fill").foregroundStyle(.green); Text(title); Image(systemName:"xmark").font(.caption) }.padding(14).background(.regularMaterial,in:Capsule())
            }.buttonStyle(.plain).transition(reduced ? .opacity : .scale(scale:0.45,anchor:.topLeading).combined(with:.offset(y:-12)).combined(with:.opacity))
        }
    }
}
public struct SpanMotionLoader: View {
    public enum Style: String, CaseIterable { case dots, bars, ring, pulse, orbit, wave, bounce, grid, arc, ripple, fade, line, squares, rotate, typing, spinner, shimmer }
    let style:Style
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(_ style:Style = .dots) { self.style = style }
    public var body:some View {
        TimelineView(.animation(paused:reduced)) { timeline in
            let t = reduced ? 0 : timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy:60)
            Canvas { ctx,size in
                let center = CGPoint(x:size.width/2,y:size.height/2)
                let count = style == .grid || style == .squares ? 9 : 3
                if [.ring,.arc,.orbit,.rotate,.spinner].contains(style) {
                    let r:CGFloat = 15
                    var p = Path()
                    p.addArc(center:center,radius:r,startAngle:.degrees(t*360),endAngle:.degrees(t*360+250),clockwise:false)
                    ctx.stroke(p,with:.color(.accentColor),style:StrokeStyle(lineWidth:3,lineCap:.round))
                } else if style == .bars || style == .wave || style == .line || style == .shimmer {
                    for i in 0..<5 {
                        let h = CGFloat(8 + 18*(0.5+0.5*sin(t*7+Double(i)*0.8)))
                        let x = center.x-24+CGFloat(i)*10
                        ctx.fill(Path(roundedRect:CGRect(x:x,y:center.y-h/2,width:6,height:h),cornerRadius:3),with:.color(.accentColor))
                    }
                } else {
                    for i in 0..<count {
                        let phase = sin(t*6+Double(i)*1.2), radius = CGFloat(4 + 3*(phase+1)/2)
                        let x = center.x+CGFloat(i%3-1)*14
                        let y = center.y+(count == 9 ? CGFloat(i/3-1)*14 : style == .bounce ? CGFloat(phase*7) : 0)
                        let box = CGRect(x:x-radius,y:y-radius,width:2*radius,height:2*radius)
                        ctx.fill(style == .squares ? Path(box) : Path(ellipseIn:box),with:.color(.accentColor.opacity(0.65+0.35*(phase+1)/2)))
                    }
                }
            }
        }.frame(width:70,height:52).accessibilityLabel("Loading")
    }
}
private struct MotionLineShape: Shape {
    let values:[Double]
    func path(in rect:CGRect) -> Path {
        guard let min = values.min(),let max = values.max(),values.count > 1 else { return Path() }
        return Path { p in
            for (i,v) in values.enumerated() {
                let point = CGPoint(x:rect.width*CGFloat(i)/CGFloat(values.count-1),y:rect.height*(1-CGFloat((v-min)/Swift.max(1,max-min))))
                if i == 0 { p.move(to:point) } else { p.addLine(to:point) }
            }
        }
    }
}
public struct SpanMotionLineChart: View {
    let values:[Double]
    @State private var appeared = false
    @State private var cursor:Int? = nil
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(_ values:[Double]) { self.values = values }
    public var body:some View {
        VStack(alignment:.leading) {
            Text(cursor.map { String(format:"%.1f",values[$0]) } ?? "Trend").font(.headline.monospacedDigit())
            GeometryReader { proxy in
                ZStack(alignment:.leading) {
                    MotionLineShape(values:values).trim(from:0,to:appeared ? 1 : 0).stroke(Color.accentColor,style:StrokeStyle(lineWidth:3,lineCap:.round,lineJoin:.round))
                    if let cursor, values.count > 1 {
                        Rectangle().fill(.secondary.opacity(0.35)).frame(width:1).offset(x:proxy.size.width*CGFloat(cursor)/CGFloat(values.count-1))
                    }
                }.contentShape(Rectangle()).gesture(DragGesture(minimumDistance:0).onChanged { g in
                    guard !values.isEmpty else { return }
                    cursor = min(values.count-1,max(0,Int((g.location.x/max(1,proxy.size.width)*CGFloat(values.count-1)).rounded())))
                }).onAppear { withAnimation(reduced ? nil : .timingCurve(0.16,1,0.3,1,duration:0.7)) { appeared = true } }
            }.frame(height:120).padding(.vertical,8)
        }.accessibilityLabel("Trend chart")
    }
}
public struct SpanMotionSparkline: View {
    let values:[Double]
    @State private var visible = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(_ values:[Double]) { self.values = values }
    public var body:some View {
        MotionLineShape(values:values).trim(from:0,to:visible ? 1 : 0).stroke(Color.accentColor,style:StrokeStyle(lineWidth:2,lineCap:.round,lineJoin:.round))
            .frame(height:32).padding(.vertical,6).onAppear { withAnimation(reduced ? nil : .easeOut(duration:0.65)) { visible = true } }
            .accessibilityLabel("Trend from \(values.first ?? 0) to \(values.last ?? 0)")
    }
}
public struct SpanMotionDonut: View {
    let values:[Double], colors:[Color] = [.blue,.green,.orange,.purple,.pink]
    @State private var shown = false
    @State private var selected:Int? = nil
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(_ values:[Double]) { self.values = values }
    public var body:some View {
        let total = max(1,values.reduce(0,+))
        ZStack {
            ForEach(values.indices,id:\.self) { i in
                let start = values.prefix(i).reduce(0,+)/total
                let end = start+values[i]/total
                Circle().trim(from:shown ? start+0.008 : 0,to:shown ? max(start+0.008,end-0.008) : 0)
                    .stroke(colors[i%colors.count].opacity(selected == nil || selected == i ? 1 : 0.25),style:StrokeStyle(lineWidth:selected == i ? 22 : 15,lineCap:.round))
                    .rotationEffect(.degrees(-90)).onTapGesture { withAnimation(reduced ? nil : SpanMotion.layout) { selected = selected == i ? nil : i } }
            }
            Text(String(Int(selected.map { values[$0] } ?? total))).font(.title.monospacedDigit().weight(.semibold))
        }.frame(width:140,height:140).onAppear { withAnimation(reduced ? nil : .easeOut(duration:0.7)) { shown = true } }
    }
}
public struct SpanMotionConfetti: View {
    let trigger:Int
    @State private var start:Date?
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(trigger:Int) { self.trigger = trigger }
    public var body:some View {
        TimelineView(.animation(paused:reduced || start == nil)) { timeline in
            Canvas { ctx,size in
                guard let start,reduced == false else { return }
                let t = timeline.date.timeIntervalSince(start)
                guard t < 2.3 else { return }
                for i in 0..<80 {
                    let angle = Double(i%23)/23*Double.pi
                    let speed = Double(80+i%15*8)
                    let x = size.width/2 + CGFloat(cos(angle)*speed*t)
                    let y = size.height/2 + CGFloat(-sin(angle)*speed*t+110*t*t)
                    let color:[Color] = [.blue,.green,.pink,.orange,.yellow,.purple]
                    ctx.fill(Path(roundedRect:CGRect(x:x,y:y,width:5,height:9),cornerRadius:1),with:.color(color[i%6].opacity(max(0,1-t/2.3))))
                }
            }
        }.allowsHitTesting(false).onChange(of:trigger) { _ in start = Date() }
    }
}
public struct SpanMotionVoiceOrb: View {
    let activity:Double, active:Bool
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(activity:Double, active:Bool = true) { self.activity = min(1,max(0,activity)); self.active = active }
    public var body:some View {
        TimelineView(.animation(paused:reduced || !active)) { timeline in
            let phase = reduced || !active ? 0 : timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy:60)
            ZStack {
                Circle().fill(RadialGradient(colors:[.cyan,.blue,.indigo],center:.topLeading,startRadius:10,endRadius:100))
                ForEach(0..<5,id:\.self) { i in
                    Ellipse().stroke(Color.white.opacity(0.25),lineWidth:7).frame(width:80+CGFloat(i*8),height:45+CGFloat(i*15))
                        .rotationEffect(.degrees(Double(i)*38+phase*(20+activity*12))).offset(x:CGFloat(sin(phase+Double(i))*activity*8))
                }
            }.clipShape(Circle()).scaleEffect(x:1+activity*0.04,y:1-activity*0.018).offset(y:-activity*2)
        }.frame(width:150,height:150).accessibilityLabel(active ? "Voice activity" : "Paused")
    }
}
