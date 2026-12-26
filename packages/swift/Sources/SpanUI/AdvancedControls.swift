import SwiftUI
import Foundation
import UniformTypeIdentifiers

// Original Span controls. The behavior categories are common native UI
// patterns; no proprietary Pro example source or artwork is included.

private struct SpanAdvancedFieldSurface: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    func body(content: Content) -> some View {
        let p=SpanPalette(dark:scheme == .dark)
        content.padding(.horizontal,14).padding(.vertical,12)
            .background(p.surface,in:RoundedRectangle(cornerRadius:14,style:.continuous))
            .overlay(RoundedRectangle(cornerRadius:14,style:.continuous).stroke(p.border.opacity(0.65),lineWidth:1))
    }
}

/// Controlled native autocomplete. Editing invalidates a previously selected
/// value; choosing an actual filtered suggestion commits it and hides the keyboard.
public struct SpanAutocomplete: View {
    @Environment(\.colorScheme) private var scheme
    @FocusState private var focused:Bool
    @Binding var query:String
    @Binding var selection:String?
    let options:[String]
    let placeholder:String
    let accessibilityTitle:String
    public init(options:[String],query:Binding<String>,selection:Binding<String?>,
                placeholder:String="Search options",accessibilityTitle:String="Search options") {
        self.options=options;self._query=query;self._selection=selection
        self.placeholder=placeholder;self.accessibilityTitle=accessibilityTitle
    }
    private var matches:[String] {
        let q=query.trimmingCharacters(in:.whitespacesAndNewlines)
        return q.isEmpty ? Array(options.prefix(8)) : Array(options.filter{$0.localizedCaseInsensitiveContains(q)}.prefix(8))
    }
    public var body:some View {
        let p=SpanPalette(dark:scheme == .dark)
        VStack(alignment:.leading,spacing:8) {
            HStack(spacing:10) {
                Image(systemName:"magnifyingglass").foregroundStyle(p.muted).accessibilityHidden(true)
                TextField(placeholder,text:$query)
                    .font(.system(size:16)).focused($focused).textFieldStyle(.plain)
                    .autocorrectionDisabled()
                    .accessibilityLabel(accessibilityTitle)
                    .onChange(of:query){ next in if selection != next { selection=nil } }
                    .onSubmit {
                        if matches.count==1,let first=matches.first { choose(first) }
                    }
                if !query.isEmpty {
                    Button {query="";selection=nil;focused=true} label:{Image(systemName:"xmark.circle.fill").foregroundStyle(p.muted)}
                        .buttonStyle(.plain).accessibilityLabel("Clear search options")
                }
            }.modifier(SpanAdvancedFieldSurface())
            if focused {
                VStack(alignment:.leading,spacing:0) {
                    if matches.isEmpty {
                        Text("No matching options").font(.subheadline).foregroundStyle(p.muted).padding(12)
                    }
                    ForEach(matches,id:\.self) { option in
                        Button {choose(option)} label:{
                            HStack {
                                Text(option).foregroundStyle(p.foreground);Spacer()
                                if selection==option {Image(systemName:"checkmark").foregroundStyle(p.accent)}
                            }.padding(12).contentShape(Rectangle())
                        }.buttonStyle(.plain).accessibilityLabel(option)
                        if option != matches.last {Divider().padding(.horizontal,12)}
                    }
                }.background(p.surface,in:RoundedRectangle(cornerRadius:14,style:.continuous))
                 .overlay(RoundedRectangle(cornerRadius:14,style:.continuous).stroke(p.border.opacity(0.65),lineWidth:1))
            }
        }.frame(maxWidth:.infinity,alignment:.leading)
    }
    private func choose(_ option:String) {
        selection=option;query=option;focused=false
    }
}

/// An editable native combobox: unlike autocomplete, the draft is independent
/// of the committed value and can be explicitly accepted as a custom option.
public struct SpanComboBox: View {
    @Environment(\.colorScheme) private var scheme
    @FocusState private var focused:Bool
    @Binding var value:String
    @State private var draft:String
    @State private var expanded=false
    let options:[String]
    let allowsCustom:Bool
    let placeholder:String
    public init(options:[String],value:Binding<String>,allowsCustom:Bool=true,placeholder:String="Choose or type") {
        self.options=options;self._value=value;self.allowsCustom=allowsCustom;self.placeholder=placeholder
        self._draft=State(initialValue:value.wrappedValue)
    }
    private var trimmed:String {draft.trimmingCharacters(in:.whitespacesAndNewlines)}
    private var filtered:[String] {
        draft.isEmpty ? options : options.filter{$0.localizedCaseInsensitiveContains(draft)}
    }
    private var canAccept:Bool { !trimmed.isEmpty && (allowsCustom || options.contains(trimmed)) }
    private func accept(_ text:String) {
        value=text;draft=text;expanded=false;focused=false
    }
    public var body:some View {
        let p=SpanPalette(dark:scheme == .dark)
        VStack(alignment:.leading,spacing:8) {
            HStack(spacing:10) {
                TextField(placeholder,text:$draft).font(.system(size:16)).focused($focused)
                    .textFieldStyle(.plain).autocorrectionDisabled().accessibilityLabel("Combobox value")
                    .onChange(of:draft){ _ in if focused {expanded=true} }
                    .onSubmit{if canAccept {accept(trimmed)}}
                Button {
                    expanded.toggle()
                    if expanded {focused=false}
                }label:{
                    Image(systemName:"chevron.down")
                        .rotationEffect(.degrees(expanded ? 180:0)).foregroundStyle(p.muted)
                        .animation(.easeInOut(duration:0.2),value:expanded)
                }.buttonStyle(.plain).accessibilityLabel("Combobox options")
                 .accessibilityValue(expanded ? "Expanded":"Collapsed")
            }.modifier(SpanAdvancedFieldSurface())
            if expanded {
                VStack(alignment:.leading,spacing:0) {
                    ForEach(focused ? filtered : options,id:\.self) { option in
                        Button {accept(option)} label:{
                            HStack { Text(option);Spacer();if value==option {Image(systemName:"checkmark").foregroundStyle(p.accent)} }
                                .padding(12).contentShape(Rectangle())
                        }.buttonStyle(.plain)
                    }
                    if canAccept && (allowsCustom || options.contains(trimmed)) && !options.contains(trimmed) {
                        Button {accept(trimmed)} label:{Label("Use "+trimmed,systemImage:"plus.circle").padding(12)}
                            .buttonStyle(.plain).foregroundStyle(p.accent).accessibilityIdentifier("combo-commit-custom")
                    }
                }.background(p.surface,in:RoundedRectangle(cornerRadius:14,style:.continuous))
                 .overlay(RoundedRectangle(cornerRadius:14,style:.continuous).stroke(p.border.opacity(0.65),lineWidth:1))
            }
        }.onChange(of:value){next in if draft != next {draft=next}}
    }
}

public struct SpanMorphTabItem:Identifiable,Hashable {
    public let id:String
    public let title:String
    public let icon:String
    public init(id:String,title:String,icon:String){self.id=id;self.title=title;self.icon=icon}
}

/// Native morphing navigation: selected item expands to reveal its label,
/// neighboring labels collapse, and a real matched geometry indicator moves.
public struct SpanMorphTabs:View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Namespace private var animationSpace
    @Binding var selection:String
    let items:[SpanMorphTabItem]
    public init(items:[SpanMorphTabItem],selection:Binding<String>){self.items=items;self._selection=selection}
    public var body:some View {
        let p=SpanPalette(dark:scheme == .dark)
        HStack(spacing:6) {
            ForEach(items) { item in
                Button {
                    if reduced {selection=item.id}
                    else {withAnimation(.spring(response:0.38,dampingFraction:0.78)){selection=item.id}}
                } label:{
                    HStack(spacing:6) {
                        Image(systemName:item.icon).font(.system(size:17,weight:.medium))
                        if selection==item.id {
                            Text(item.title).font(.system(size:14,weight:.semibold)).transition(.opacity)
                        }
                    }.foregroundStyle(selection==item.id ? p.snow : p.muted)
                     .padding(.horizontal,14).frame(height:44)
                     .background {
                         if selection==item.id {
                             Capsule().fill(p.accent).matchedGeometryEffect(id:"selected-morph-tab",in:animationSpace)
                         }
                     }.contentShape(Capsule())
                }.buttonStyle(.plain)
                 .accessibilityLabel(item.title)
                 .accessibilityAddTraits(selection==item.id ? .isSelected : [])
            }
        }.padding(4).background(p.fill,in:Capsule()).frame(maxWidth:.infinity)
    }
}

/// A native, bounded editable number field with independent actual increment
/// and decrement buttons, clamped commits and accessibility labels.
public struct SpanNumberStepper:View {
    @Environment(\.colorScheme) private var scheme
    @Binding var value:Int
    let range:ClosedRange<Int>
    let step:Int
    let label:String
    public init(value:Binding<Int>,range:ClosedRange<Int> = 0...99,step:Int=1,label:String="Quantity"){
        self._value=value;self.range=range;self.step=max(1,step);self.label=label
    }
    private func clamp(_ value:Int)->Int {min(range.upperBound,max(range.lowerBound,value))}
    public var body:some View {
        let p=SpanPalette(dark:scheme == .dark)
        HStack(spacing:12) {
            Button {
                let (next,overflow)=value.subtractingReportingOverflow(step)
                value=overflow ? range.lowerBound : clamp(next)
            }label:{Image(systemName:"minus").font(.system(size:16,weight:.semibold)).frame(width:36,height:36)}
                .buttonStyle(.plain).foregroundStyle(p.foreground).background(p.fill,in:Circle())
                .disabled(value<=range.lowerBound).opacity(value<=range.lowerBound ? 0.45:1)
                .accessibilityLabel("Decrease value")
            TextField(label,value:Binding(get:{value},set:{value=clamp($0)}),format:.number)
                .textFieldStyle(.plain).multilineTextAlignment(.center).font(.system(size:20,weight:.semibold,design:.monospaced))
                .frame(minWidth:54,maxWidth:80).accessibilityLabel(label)
                #if os(iOS)
                .keyboardType(.numberPad)
                #endif
            Button {
                let (next,overflow)=value.addingReportingOverflow(step)
                value=overflow ? range.upperBound : clamp(next)
            }label:{Image(systemName:"plus").font(.system(size:16,weight:.semibold)).frame(width:36,height:36)}
                .buttonStyle(.plain).foregroundStyle(p.foreground).background(p.fill,in:Circle())
                .disabled(value>=range.upperBound).opacity(value>=range.upperBound ? 0.45:1)
                .accessibilityLabel("Increase value")
        }.padding(8).background(p.surface,in:RoundedRectangle(cornerRadius:20,style:.continuous))
         .overlay(RoundedRectangle(cornerRadius:20,style:.continuous).stroke(p.border.opacity(0.65),lineWidth:1))
    }
}

public struct SpanProgressBar:View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduced
    let value:Double
    let label:String
    public init(value:Double,label:String="Progress"){self.value=value;self.label=label}
    private var fraction:Double { value.isFinite ? min(1,max(0,value)) : 0 }
    public var body:some View {
        let p=SpanPalette(dark:scheme == .dark)
        VStack(alignment:.leading,spacing:10) {
            HStack {Text(label).font(.subheadline.weight(.medium));Spacer();Text("\(Int((fraction*100).rounded()))%").font(.subheadline.monospacedDigit()).foregroundStyle(p.muted)}
            ProgressView(value:fraction)
                .progressViewStyle(.linear).tint(p.accent)
                .animation(reduced ? nil : .easeInOut(duration:0.35),value:fraction)
                .accessibilityLabel(label).accessibilityValue("\(Int((fraction*100).rounded())) percent")
        }
    }
}

/// Determinate progress ring using a native Shape (some supported OS
/// versions don't provide a determinate circular ProgressView style).
public struct SpanProgressCircle:View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduced
    let value:Double
    let label:String
    let size:CGFloat
    public init(value:Double,label:String="Progress",size:CGFloat=116){self.value=value;self.label=label;self.size=max(44,size)}
    private var fraction:Double {value.isFinite ? min(1,max(0,value)) : 0}
    public var body:some View {
        let p=SpanPalette(dark:scheme == .dark)
        ZStack {
            Circle().stroke(p.neutral,lineWidth:9)
            Circle().trim(from:0,to:fraction)
                .stroke(p.accent,style:StrokeStyle(lineWidth:9,lineCap:.round))
                .rotationEffect(.degrees(-90))
                .animation(reduced ? nil : .easeInOut(duration:0.35),value:fraction)
            VStack(spacing:3) {
                Text("\(Int((fraction*100).rounded()))%").font(.system(size:23,weight:.semibold,design:.rounded)).monospacedDigit()
                Text(label).font(.caption).foregroundStyle(p.muted)
            }
        }.frame(width:size,height:size).padding(5)
         .accessibilityElement(children:.ignore).accessibilityLabel(label)
         .accessibilityValue("\(Int((fraction*100).rounded())) percent")
    }
}

/// Native calendar picker with platform date selection and accessibility.
public struct SpanDatePicker:View {
    @Binding var selection:Date
    let label:String
    let displayedComponents:DatePickerComponents
    public init(_ label:String="Date",selection:Binding<Date>,displayedComponents:DatePickerComponents=[.date]){
        self.label=label;self._selection=selection;self.displayedComponents=displayedComponents
    }
    public var body:some View {
        DatePicker(label,selection:$selection,displayedComponents:displayedComponents)
            .datePickerStyle(.graphical)
    }
}

public struct SpanTimelineEntry:Identifiable,Hashable {
    public let id:String
    public let title:String
    public let detail:String
    public init(id:String,title:String,detail:String){self.id=id;self.title=title;self.detail=detail}
}

/// Controlled native timeline that reveals actual step details, with explicit
/// completed and current visual states derived from the selected index.
public struct SpanTimeline:View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Binding var selectedID:String?
    let entries:[SpanTimelineEntry]
    public init(entries:[SpanTimelineEntry],selectedID:Binding<String?>){self.entries=entries;self._selectedID=selectedID}
    public var body:some View {
        let p=SpanPalette(dark:scheme == .dark)
        let active=entries.firstIndex{$0.id==selectedID}
        VStack(alignment:.leading,spacing:0) {
            ForEach(entries) { entry in
                let index=entries.firstIndex{$0.id==entry.id}!
                let current=entry.id==selectedID, completed=active.map{index<$0} ?? false
                HStack(alignment:.top,spacing:12) {
                    VStack(spacing:0) {
                        Circle().fill(current || completed ? p.accent : p.neutral)
                            .frame(width:20,height:20)
                            .overlay {
                                if completed {Image(systemName:"checkmark").font(.system(size:10,weight:.bold)).foregroundStyle(p.snow)}
                                else if current {Circle().fill(p.snow).frame(width:7,height:7)}
                            }
                        if index<entries.count-1 {Rectangle().fill(completed ? p.accent : p.border).frame(width:2).frame(minHeight:28)}
                    }.accessibilityHidden(true)
                    VStack(alignment:.leading,spacing:6) {
                        Button {
                            if reduced {selectedID=current ? nil:entry.id}
                            else {withAnimation(.easeInOut(duration:0.25)){selectedID=current ? nil:entry.id}}
                        }label:{
                            HStack {
                                Text(entry.title).font(.system(size:16,weight:.semibold)).foregroundStyle(p.foreground)
                                Spacer();Image(systemName:"chevron.down").font(.caption).rotationEffect(.degrees(current ? 180:0)).foregroundStyle(p.muted)
                            }.contentShape(Rectangle())
                        }.buttonStyle(.plain).accessibilityValue(current ? "Current":completed ? "Completed":"Upcoming")
                        if current {Text(entry.detail).font(.subheadline).foregroundStyle(p.muted).transition(.opacity)}
                    }.padding(.bottom,16)
                }
            }
        }
    }
}

public struct SpanModelOption:Identifiable,Hashable {
    public let id:String
    public let name:String
    public let group:String
    public let detail:String
    public init(id:String,name:String,group:String,detail:String){self.id=id;self.name=name;self.group=group;self.detail=detail}
}

/// Native model choice control; selecting a model updates a caller-owned ID.
/// It does not invoke a model, make a network request, or spend credits.
public struct SpanModelSelector:View {
    @Environment(\.colorScheme) private var scheme
    let options:[SpanModelOption]
    @Binding var selection:String
    public init(options:[SpanModelOption],selection:Binding<String>){self.options=options;self._selection=selection}
    private var groups:[String]{options.reduce(into:[]){if !$0.contains($1.group){$0.append($1.group)}}}
    public var body:some View {
        let p=SpanPalette(dark:scheme == .dark)
        let chosen=options.first{$0.id==selection}
        Menu {
            ForEach(groups,id:\.self){group in
                Section(group){
                    ForEach(options.filter{$0.group==group}){option in
                        Button {selection=option.id}label:{
                            if selection==option.id {Label(option.name,systemImage:"checkmark")}
                            else {Text(option.name)}
                        }
                    }
                }
            }
        }label:{
            HStack(spacing:12){
                Image(systemName:"cpu").font(.system(size:19)).foregroundStyle(p.accent).accessibilityHidden(true)
                VStack(alignment:.leading,spacing:4){
                    Text(chosen?.name ?? "Choose model").font(.system(size:16,weight:.semibold)).foregroundStyle(p.foreground)
                    if let chosen {Text(chosen.detail).font(.caption).foregroundStyle(p.muted)}
                }
                Spacer();Image(systemName:"chevron.up.chevron.down").font(.caption).foregroundStyle(p.muted)
            }.modifier(SpanAdvancedFieldSurface())
        }.accessibilityLabel("Choose model").accessibilityValue(chosen?.name ?? "None")
    }
}

public struct SpanChatAttachmentItem:Identifiable,Hashable {
    public let id:UUID
    public let url:URL
    public var name:String {url.lastPathComponent}
    public init(url:URL,id:UUID=UUID()){self.url=url;self.id=id}
}

/// Actual native file-importer presentation. The caller owns local URL
/// handling and any later upload; no file bytes are read or transmitted here.
public struct SpanChatAttachments:View {
    @Environment(\.colorScheme) private var scheme
    @State private var showImporter=false
    @State private var error:String?
    @Binding var items:[SpanChatAttachmentItem]
    let allowedTypes:[UTType]
    public init(items:Binding<[SpanChatAttachmentItem]>,allowedTypes:[UTType]=[.image,.pdf,.plainText]){
        self._items=items;self.allowedTypes=allowedTypes
    }
    public var body:some View {
        let p=SpanPalette(dark:scheme == .dark)
        VStack(alignment:.leading,spacing:12) {
            HStack{
                Text("Attachments").font(.system(size:15,weight:.medium)).foregroundStyle(p.foreground)
                Spacer()
                Button {showImporter=true}label:{Label("Add attachment",systemImage:"paperclip").font(.subheadline.weight(.medium))}
                    .buttonStyle(.plain).foregroundStyle(p.accent)
            }
            ForEach(items){item in
                HStack(spacing:8){
                    Image(systemName:"doc").foregroundStyle(p.muted).accessibilityHidden(true)
                    Text(item.name).font(.subheadline).lineLimit(1).foregroundStyle(p.foreground)
                    Spacer()
                    Button{items.removeAll{$0.id==item.id}}label:{Image(systemName:"xmark.circle.fill").foregroundStyle(p.muted)}
                        .buttonStyle(.plain).accessibilityLabel("Remove "+item.name)
                }.padding(10).background(p.fill,in:RoundedRectangle(cornerRadius:12,style:.continuous))
            }
            if items.isEmpty{Text("No attachments yet").font(.caption).foregroundStyle(p.muted)}
            if let error{Text(error).font(.caption).foregroundStyle(p.danger)}
        }.padding(16).background(p.surface,in:RoundedRectangle(cornerRadius:18,style:.continuous))
         .fileImporter(isPresented:$showImporter,allowedContentTypes:allowedTypes,allowsMultipleSelection:true){result in
             switch result {
             case .success(let urls):
                 error=nil
                 for url in urls where !items.contains(where:{$0.url==url}){items.append(.init(url:url))}
             case .failure:
                 error="Could not select the requested file."
             }
         }
    }
}
