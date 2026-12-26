// MIT (c) 2026 beUI and Saurabh; native SwiftUI adaptations.
import SwiftUI

public struct SpanMotionMessageBubble: View {
    let text:String, outgoing:Bool
    @State private var shown = false
    @State private var expanded = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(_ text:String,outgoing:Bool = false) { self.text = text;self.outgoing = outgoing }
    public var body:some View {
        HStack {
            if outgoing { Spacer(minLength:20) }
            VStack(alignment:.leading,spacing:6) {
                Text(text).lineLimit(expanded ? nil : 4)
                if text.count > 180 { Button(expanded ? "Show less" : "Show more") { withAnimation(reduced ? nil : SpanMotion.layout) { expanded.toggle() } }.font(.caption) }
            }.padding(14).background(outgoing ? Color.accentColor.opacity(0.17) : Color.secondary.opacity(0.10),in:RoundedRectangle(cornerRadius:20))
                .scaleEffect(shown || reduced ? 1 : 0.8,anchor:outgoing ? .bottomTrailing : .bottomLeading).opacity(shown || reduced ? 1 : 0)
            if !outgoing { Spacer(minLength:20) }
        }.onAppear { withAnimation(reduced ? nil : SpanMotion.swap) { shown = true } }
    }
}
public struct SpanMotionMessage: View {
    let sender:String, text:String, outgoing:Bool
    public init(sender:String,text:String,outgoing:Bool = false) { self.sender = sender;self.text = text;self.outgoing = outgoing }
    public var body:some View {
        HStack(alignment:.bottom,spacing:8) {
            if !outgoing { SpanAvatar(initials:String(sender.prefix(2)).uppercased(),size:.sm) }
            VStack(alignment:outgoing ? .trailing : .leading,spacing:4) { Text(sender).font(.caption).foregroundStyle(.secondary);SpanMotionMessageBubble(text,outgoing:outgoing) }
            if outgoing { SpanAvatar(initials:String(sender.prefix(2)).uppercased(),size:.sm) }
        }
    }
}
public struct SpanMotionMessageScroller: View {
    let messages:[String]
    @State private var follow = true
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(messages:[String]) { self.messages = messages }
    public var body:some View {
        VStack {
            ScrollViewReader { proxy in
                ScrollView { VStack { ForEach(Array(messages.enumerated()),id:\.offset) { item in SpanMotionMessageBubble(item.element,outgoing:item.offset%2 == 0).id(item.offset) } } }
                    .frame(maxHeight:220).onChange(of:messages.count) { count in if follow && count > 0 { withAnimation(reduced ? nil : SpanMotion.layout) { proxy.scrollTo(count-1,anchor:.bottom) } } }
                if !follow { SpanMotionButton("Jump to latest",variant:.ghost) { follow = true; if !messages.isEmpty { proxy.scrollTo(messages.count-1,anchor:.bottom) } } }
            }
            Toggle("Follow latest",isOn:$follow)
        }
    }
}
public struct SpanMotionPromptInput: View {
    @Binding var text:String
    let send:(String)->Void
    @State private var attached = false
    @State private var recording = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(text:Binding<String>,send:@escaping(String)->Void) { _text = text;self.send = send }
    public var body:some View {
        VStack(alignment:.leading) {
            if attached { SpanMotionButton("Attachment",icon:"xmark",variant:.outline) { withAnimation(reduced ? nil : SpanMotion.layout) { attached = false } } }
            TextField("Ask anything",text:$text,axis:.vertical).lineLimit(1...4).textFieldStyle(.plain)
            HStack {
                SpanMotionButton(attached ? "×" : "+",variant:.ghost) { withAnimation(reduced ? nil : SpanMotion.swap) { attached.toggle() } }.accessibilityLabel("Attachment")
                Spacer()
                if text.isEmpty {
                    SpanMotionButton(recording ? "Stop" : "Voice",icon:recording ? "stop.fill" : "mic",variant:.outline) { withAnimation(reduced ? nil : SpanMotion.swap) { recording.toggle() } }
                } else { SpanMotionButton("Send",icon:"arrow.up",action:{ let value = text;text = "";send(value) }) }
            }
        }.padding(14).background(.thinMaterial,in:RoundedRectangle(cornerRadius:22))
    }
}
public struct SpanMotionStreamingResponse: View {
    let text:String, streaming:Bool
    @State private var count:Int = 0
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(_ text:String,streaming:Bool) { self.text = text;self.streaming = streaming }
    public var body:some View {
        VStack(alignment:.leading,spacing:10) {
            Text(String(text.prefix(reduced || !streaming ? text.count : count))).frame(maxWidth:.infinity,alignment:.leading)
            if !streaming || count >= text.count {
                HStack { SpanMotionCopyButton(text); Image(systemName:"checkmark.circle.fill").foregroundStyle(.green) }.transition(.opacity.combined(with:.offset(y:4)))
            }
        }.task(id:text) {
            count = 0
            if streaming && !reduced {
                while count < text.count && !Task.isCancelled { count = min(text.count,count+3);try? await Task.sleep(nanoseconds:30_000_000) }
            }
        }
    }
}
public struct SpanMotionLoadingStates: View {
    let phases:[String]
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(phases:[String]) { self.phases = phases }
    public var body:some View {
        TimelineView(.periodic(from:.now,by:1.6)) { timeline in
            let index = reduced || phases.isEmpty ? 0 : Int(timeline.date.timeIntervalSinceReferenceDate/1.6)%phases.count
            VStack(alignment:.leading) { HStack { SpanMotionLoader(.dots); Text(phases.isEmpty ? "Working" : phases[index]).id(index).transition(.opacity.combined(with:.offset(y:5))) };ProgressView() }
                .animation(reduced ? nil : SpanMotion.swap,value:index)
        }
    }
}
public struct SpanMotionAgentActivity: View {
    let steps:[String], completed:Int
    public init(steps:[String],completed:Int) { self.steps = steps;self.completed = completed }
    public var body:some View {
        VStack(alignment:.leading,spacing:12) {
            HStack { Text("Agent activity").font(.headline); Spacer();SpanMotionAnimatedBadge(completed>=steps.count ? "Complete" : "Working",icon:completed>=steps.count ? "checkmark.circle" : "clock",color:completed>=steps.count ? .green : .blue) }
            ForEach(steps.indices,id:\.self) { i in
                HStack { Image(systemName:i<completed ? "checkmark.circle.fill" : i==completed ? "circle.dotted" : "circle").foregroundStyle(i<completed ? .green : .secondary);Text(steps[i]).fontWeight(i==completed ? .semibold : .regular);Spacer() }.transition(.opacity.combined(with:.move(edge:.top)))
            }
        }.padding().background(.thinMaterial,in:RoundedRectangle(cornerRadius:16))
    }
}
public struct SpanMotionTodoList: View {
    let tasks:[String]
    @Binding var completed:Set<String>
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(tasks:[String],completed:Binding<Set<String>>) { self.tasks = tasks;_completed = completed }
    public var body:some View {
        VStack(alignment:.leading,spacing:8) {
            HStack { Text("Implementation plan").font(.headline); Spacer();Text("\(completed.count)/\(tasks.count)").monospacedDigit() }
            ForEach(tasks,id:\.self) { item in
                Button { withAnimation(reduced ? nil : SpanMotion.layout) { if completed.contains(item) { completed.remove(item) } else { completed.insert(item) } } } label:{
                    HStack { Image(systemName:completed.contains(item) ? "checkmark.circle.fill" : "circle.dashed").foregroundStyle(completed.contains(item) ? .green : .secondary);Text(item).strikethrough(completed.contains(item));Spacer() }.frame(minHeight:40).contentShape(Rectangle())
                }.buttonStyle(.plain)
            }
        }.padding().background(.thinMaterial,in:RoundedRectangle(cornerRadius:14))
    }
}
public struct SpanMotionApprovalCard: View {
    let questions:[String], options:[String], onSubmit:([String])->Void
    @State private var step = 0
    @State private var answers:[String] = []
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(questions:[String],options:[String],onSubmit:@escaping([String])->Void) { self.questions = questions;self.options = options;self.onSubmit = onSubmit }
    public var body:some View {
        VStack(alignment:.leading) {
            if questions.indices.contains(step) {
                Text("Question \(step+1) of \(questions.count)").font(.caption).foregroundStyle(.secondary)
                Text(questions[step]).font(.headline).id(step)
                ForEach(options,id:\.self) { option in SpanMotionButton(option,variant:.outline) {
                    answers.append(option)
                    withAnimation(reduced ? nil : .easeOut(duration:0.24)) { step += 1 }
                    if step == questions.count { onSubmit(answers) }
                } }
            } else { SpanMotionAnimatedBadge("Submitted") }
        }.padding().frame(maxWidth:.infinity,alignment:.leading).background(.thinMaterial,in:RoundedRectangle(cornerRadius:16))
    }
}
public struct SpanMotionToolApproval: View {
    let title:String, command:String, onApprove:()->Void
    @State private var details = false
    @State private var status = "Approval required"
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(title:String,command:String,onApprove:@escaping()->Void) { self.title = title;self.command = command;self.onApprove = onApprove }
    public var body:some View {
        VStack(alignment:.leading,spacing:10) {
            SpanMotionAnimatedBadge(status,icon:"terminal",color:status == "Approved" ? .green : .orange)
            Text(title).font(.headline)
            Button(details ? "Hide details" : "View details") { withAnimation(reduced ? nil : SpanMotion.layout) { details.toggle() } }
            if details { Text(command).font(.caption.monospaced()).padding(8).background(.thinMaterial,in:RoundedRectangle(cornerRadius:7)) }
            if status == "Approval required" {
                HStack { SpanMotionButton("Deny",variant:.outline) { status = "Denied" };Text("Hold to approve").font(.subheadline.weight(.semibold)).padding(12).background(.thinMaterial,in:Capsule()).onLongPressGesture(minimumDuration:0.7) { status = "Approved";onApprove() }.accessibilityAddTraits(.isButton).accessibilityAction { status = "Approved";onApprove() } }
            }
        }.padding().background(.thinMaterial,in:RoundedRectangle(cornerRadius:16))
    }
}
public struct SpanMotionToolResult: View {
    let tool:String, output:String
    @State private var open = true
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(tool:String,output:String) { self.tool = tool;self.output = output }
    public var body:some View {
        VStack(alignment:.leading,spacing:8) {
            Button { withAnimation(reduced ? nil : SpanMotion.layout) { open.toggle() } } label:{
                HStack { Image(systemName:"terminal");Text(tool).font(.headline);Spacer();SpanMotionAnimatedBadge("Complete");Image(systemName:"chevron.down").rotationEffect(.degrees(open ? 180 : 0)) }.contentShape(Rectangle())
            }.buttonStyle(.plain)
            if open { Text(output).font(.caption.monospaced()).frame(maxWidth:.infinity,alignment:.leading).textSelection(.enabled);SpanMotionCopyButton(output) }
        }.padding().background(.thinMaterial,in:RoundedRectangle(cornerRadius:16))
    }
}
public struct SpanMotionCitations: View {
    let items:[String]
    @State private var open = false
    @State private var selected:String?
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(_ items:[String]) { self.items = items }
    public var body:some View {
        VStack(alignment:.leading) {
            SpanMotionButton("Sources (\(items.count))",icon:"book",variant:.outline) { withAnimation(reduced ? nil : SpanMotion.layout) { open.toggle() } }
            if open { ForEach(Array(items.enumerated()),id:\.offset) { entry in SpanMotionButton("\(entry.offset+1). \(entry.element)",variant:.ghost) { selected = entry.element } } }
            if let selected { Text(selected).font(.caption).padding(8).background(.thinMaterial,in:RoundedRectangle(cornerRadius:8)) }
        }
    }
}
public struct SpanMotionCodeBlock: View {
    let filename:String, code:String
    public init(filename:String,code:String) { self.filename = filename;self.code = code }
    public var body:some View {
        VStack(alignment:.leading,spacing:8) {
            HStack { Text(filename).font(.caption.monospaced());Spacer();SpanMotionCopyButton(code) }
            ScrollView(.horizontal) { VStack(alignment:.leading,spacing:5) {
                ForEach(Array(code.components(separatedBy:"\n").enumerated()),id:\.offset) { entry in
                    HStack { Text(String(entry.offset+1)).foregroundStyle(.secondary).frame(width:24,alignment:.trailing);Text(entry.element).foregroundStyle(entry.element.contains("let") ? Color.blue : .primary) }.font(.caption.monospaced())
                }
            } }.textSelection(.enabled)
        }.padding().background(.thinMaterial,in:RoundedRectangle(cornerRadius:12))
    }
}
public struct SpanMotionFileDiff: View {
    let filename:String, lines:[String]
    @State private var expanded = true
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(filename:String,lines:[String]) { self.filename = filename;self.lines = lines }
    public var body:some View {
        VStack(alignment:.leading,spacing:8) {
            Button { withAnimation(reduced ? nil : SpanMotion.layout) { expanded.toggle() } } label:{
                HStack { Text(filename).font(.caption.monospaced());Spacer();Text("+\(lines.filter{$0.hasPrefix("+")}.count)").foregroundStyle(.green);Text("−\(lines.filter{$0.hasPrefix("-")}.count)").foregroundStyle(.red);Image(systemName:"chevron.down") }.contentShape(Rectangle())
            }.buttonStyle(.plain)
            if expanded { ForEach(Array(lines.enumerated()),id:\.offset) { entry in
                Text(entry.element).font(.caption.monospaced()).frame(maxWidth:.infinity,alignment:.leading).padding(4).background(entry.element.hasPrefix("+") ? Color.green.opacity(0.16) : entry.element.hasPrefix("-") ? Color.red.opacity(0.15) : Color.clear)
            } }
        }.padding().background(.thinMaterial,in:RoundedRectangle(cornerRadius:12))
    }
}
public struct SpanMotionImageGeneration<Content:View>: View {
    let prompt:String, complete:Bool, content:Content
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(prompt:String,complete:Bool,@ViewBuilder content:()->Content) { self.prompt = prompt;self.complete = complete;self.content = content() }
    public var body:some View {
        VStack(alignment:.leading) {
            Text(prompt).font(.subheadline)
            if complete { content.transition(.opacity) }
            else {
                TimelineView(.animation(paused:reduced)) { timeline in
                    let t = reduced ? 0 : timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy:60)
                    Canvas { ctx, size in
                        for i in 0..<220 {
                            let x = CGFloat(i%20)*size.width/20+5
                            let y = CGFloat(i/20)*size.height/11+5
                            let r = CGFloat(2.0+1.6*abs(sin(t*3+Double(i)*0.17)))
                            ctx.fill(Path(ellipseIn:CGRect(x:x,y:y,width:r*2,height:r*2)),with:.color(Color.accentColor.opacity(0.25+0.5*abs(sin(t+Double(i)*0.2)))))
                        }
                    }
                }.frame(height:150).background(.thinMaterial,in:RoundedRectangle(cornerRadius:14))
                Text("Generating…").font(.caption).foregroundStyle(.secondary)
            }
        }.animation(reduced ? nil : .easeOut(duration:0.26),value:complete)
    }
}
