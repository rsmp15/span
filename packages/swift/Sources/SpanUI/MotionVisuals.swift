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
    public enum Style: String, CaseIterable {
        case spinner, dots, bars, dotMatrix = "dot-matrix", dither, morph, comet, scramble, metaballs, newton, helix, percent, ascii, asciiLine = "ascii-line", asciiBraille = "ascii-braille", asciiBlocks = "ascii-blocks", asciiBounce = "ascii-bounce"
    }
    let style:Style, size:CGFloat, speed:Double
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(_ style:Style = .spinner,size:CGFloat = 32,speed:Double = 1) { self.style = style; self.size = max(16,size);self.speed = max(0.1,speed) }
    public var body:some View {
        TimelineView(.animation(paused:reduced)) { timeline in
            let t = reduced ? 0 : timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy:60)/speed
            if style == .percent {
                Text("\(Int(t.truncatingRemainder(dividingBy:1)*100))%").font(.system(size:size*0.34,design:.monospaced)).foregroundStyle(.primary)
            } else if [.ascii,.asciiLine,.asciiBraille,.asciiBlocks,.asciiBounce,.scramble].contains(style) {
                Text(glyph(t)).font(.system(size:size*0.42,design:.monospaced)).foregroundStyle(.primary)
            } else {
                Canvas { ctx,geometry in
                    let center = CGPoint(x:geometry.width/2,y:geometry.height/2)
                    let u = min(geometry.width,geometry.height)/32
                    switch style {
                    case .spinner,.comet:
                        for i in 0..<12 {
                            let angle = Double(i)*Double.pi/6+t*2*Double.pi
                            let x = center.x+CGFloat(cos(angle))*11*u, y = center.y+CGFloat(sin(angle))*11*u
                            let opacity = 0.15+Double(i)/12*0.85
                            if style == .spinner {
                                var p=Path();p.move(to:CGPoint(x:x,y:y));p.addLine(to:CGPoint(x:center.x+CGFloat(cos(angle))*7*u,y:center.y+CGFloat(sin(angle))*7*u))
                                ctx.stroke(p,with:.color(.primary.opacity(opacity)),style:StrokeStyle(lineWidth:2*u,lineCap:.round))
                            } else { dot(ctx,x,y,(1+CGFloat(i)/12*2)*u,opacity) }
                        }
                    case .bars:
                        for i in 0..<5 {
                            let h=CGFloat(6+17*(0.5+0.5*sin(t*6.28+Double(i)*0.8)))*u
                            ctx.fill(Path(roundedRect:CGRect(x:center.x+CGFloat(i-2)*5*u-1.5*u,y:center.y-h/2,width:3*u,height:h),cornerRadius:1.5*u),with:.color(.primary))
                        }
                    case .dotMatrix,.dither:
                        for i in 0..<25 {
                            let phase = style == .dither ? sin(Double(i)*12.9898+t*6.28) : sin(t*6.28+Double(i%5+i/5)*0.8)
                            dot(ctx,center.x+CGFloat(i%5-2)*5*u,center.y+CGFloat(i/5-2)*5*u,1.6*u,0.15+0.85*(phase+1)/2)
                        }
                    case .morph:
                        let k = CGFloat(0.5+0.5*sin(t*6.28))
                        ctx.fill(Path(roundedRect:CGRect(x:center.x-10*u,y:center.y-10*u,width:20*u,height:20*u),cornerRadius:k*10*u),with:.color(.primary))
                    case .metaballs:
                        for i in 0..<3 { let angle=t*6.28+Double(i)*2.094;dot(ctx,center.x+CGFloat(cos(angle))*6*u,center.y+CGFloat(sin(angle))*6*u,6*u,0.85) }
                    case .newton:
                        for i in 0..<5 {
                            let x=CGFloat(i-2)*5*u
                            let shift=i==0 ? -CGFloat(max(0,sin(t*6.28)))*7*u : i==4 ? CGFloat(max(0,-sin(t*6.28)))*7*u : 0
                            dot(ctx,center.x+x+shift,center.y-abs(shift)*0.5,2.5*u,1)
                        }
                    case .helix:
                        for i in 0..<7 {
                            let wave=CGFloat(sin(t*6.28+Double(i)*0.7))*6*u
                            dot(ctx,center.x+CGFloat(i-3)*4*u,center.y+wave,2*u,0.9)
                            dot(ctx,center.x+CGFloat(i-3)*4*u,center.y-wave,1.5*u,0.4)
                        }
                    default:
                        for i in 0..<3 { let phase=sin(t*6.28+Double(i)*1.2);dot(ctx,center.x+CGFloat(i-1)*8*u,center.y,CGFloat(2+phase*0.9)*u,0.5+0.5*(phase+1)/2) }
                    }
                }
            }
        }.frame(width:size,height:size).accessibilityLabel("Loading")
    }
    private func dot(_ ctx:GraphicsContext,_ x:CGFloat,_ y:CGFloat,_ r:CGFloat,_ opacity:Double) {
        ctx.fill(Path(ellipseIn:CGRect(x:x-r,y:y-r,width:2*r,height:2*r)),with:.color(.primary.opacity(opacity)))
    }
    private func glyph(_ time:Double)->String {
        let frames:[String]
        switch style {
        case .asciiLine: frames=["|","/","—","\\\\"] 
        case .asciiBraille: frames=["⠋","⠙","⠹","⠸","⠼","⠴","⠦","⠧","⠇","⠏"]
        case .asciiBlocks: frames=["▁","▂","▃","▄","▅","▆","▇","█"]
        case .asciiBounce: frames=["[=   ]","[ =  ]","[  = ]","[   =]","[  = ]","[ =  ]"]
        case .scramble: frames=["%$","&*","!?","@#","⟡+"]
        default:frames=[".","..","...","·"]
        }
        return frames[Int(time*8)%frames.count]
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
