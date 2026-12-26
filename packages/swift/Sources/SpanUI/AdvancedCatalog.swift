import SwiftUI
import Foundation

/// Original advanced native families, shared with Flutter/Kotlin in Span.
public enum SpanAdvancedComponent:String,CaseIterable,Identifiable {
    case autocomplete
    case comboBox="combo-box"
    case morphTabs="morph-tabs"
    case numberStepper="number-stepper"
    case progressBar="progress-bar"
    case progressCircle="progress-circle"
    case datePicker="date-picker"
    case flipCard="flip-card"
    case timeline
    case modelSelector="model-selector"
    case chatAttachment="chat-attachment"
    case parallaxCarousel="motion-parallax-carousel"
    case stackCarousel="motion-stack-carousel"
    case swipeActions="motion-swipe-actions"
    case draggableCard="motion-draggable-card"
    public var id:String{rawValue}
}

public struct SpanAdvancedComponentExample:View {
    @Environment(\.colorScheme) private var scheme
    let component:SpanAdvancedComponent
    @State private var query=""
    @State private var autocompleteSelection:String?
    @State private var combo="Draft"
    @State private var tab="home"
    @State private var quantity=2
    @State private var progress=0.35
    @State private var date=Calendar(identifier:.gregorian).date(from:DateComponents(year:2027,month:1,day:15))!
    @State private var flipped=false
    @State private var timelineSelection:String?="processing"
    @State private var model="quick"
    @State private var attachments:[SpanChatAttachmentItem]=[]
    @State private var sampleError:String?
    @State private var carousel=0
    @State private var swipeItems=[
        SpanSwipeActionItem(id:"proposal",title:"Draft proposal",detail:"Today"),
        SpanSwipeActionItem(id:"assets",title:"Brand assets",detail:"Yesterday"),
        SpanSwipeActionItem(id:"review",title:"Design review",detail:"Monday")
    ]
    @State private var dragOffset=CGSize.zero

    private let countries=["California","Colorado","Florida","New York","Tennessee","Texas","Washington"]
    private let morphItems=[
        SpanMorphTabItem(id:"home",title:"Home",icon:"house"),
        SpanMorphTabItem(id:"search",title:"Search",icon:"magnifyingglass"),
        SpanMorphTabItem(id:"saved",title:"Saved",icon:"bookmark")
    ]
    private let timelineEntries=[
        SpanTimelineEntry(id:"queued",title:"Queued",detail:"The request was received."),
        SpanTimelineEntry(id:"processing",title:"Processing",detail:"The files are being prepared."),
        SpanTimelineEntry(id:"ready",title:"Ready",detail:"Your files are ready to review.")
    ]
    private let models=[
        SpanModelOption(id:"quick",name:"Quick",group:"General",detail:"Fast everyday tasks"),
        SpanModelOption(id:"deep",name:"Deep",group:"General",detail:"Detailed analysis"),
        SpanModelOption(id:"vision",name:"Vision",group:"Multimodal",detail:"Image-oriented tasks")
    ]
    private let slides=[
        SpanCarouselItem(id:"alpine",title:"Alpine morning",detail:"Explore a quiet ridge.",icon:"mountain.2.fill",colors:[Color(spanRGB:0x334155),Color(spanRGB:0x0EA5E9)]),
        SpanCarouselItem(id:"coast",title:"Coastal light",detail:"Follow the ocean breeze.",icon:"water.waves",colors:[Color(spanRGB:0x0F766E),Color(spanRGB:0x38BDF8)]),
        SpanCarouselItem(id:"forest",title:"Forest path",detail:"Take the scenic route.",icon:"tree.fill",colors:[Color(spanRGB:0x166534),Color(spanRGB:0x84CC16)])
    ]
    public init(_ component:SpanAdvancedComponent){self.component=component}

    private var selectedDateString:String{
        let format=DateFormatter()
        format.locale=Locale(identifier:"en_US_POSIX")
        format.calendar=Calendar(identifier:.gregorian)
        format.dateFormat="yyyy-MM-dd"
        return format.string(from:date)
    }
    private func amount(_ text:String)->some View {
        SpanText(text,type:.bodySm,muted:true).accessibilityIdentifier("advanced-state")
    }
    private func advance(){progress=min(1,progress+0.15)}
    private func addGeneratedSample(){
        do {
            let url=FileManager.default.temporaryDirectory.appendingPathComponent("Span sample.txt")
            try Data("Original Span attachment example. Local file only.".utf8).write(to:url,options:.atomic)
            if !attachments.contains(where:{$0.url==url}){attachments.append(.init(url:url))}
            sampleError=nil
        }catch{sampleError="Could not create the local sample."}
    }
    private func flipFace(_ back:Bool)->some View {
        ZStack(alignment:.bottomLeading){
            LinearGradient(colors:back ? [Color(spanRGB:0x155E75),Color(spanRGB:0x0891B2)] : [Color(spanRGB:0x3730A3),Color(spanRGB:0x6366F1)],
                           startPoint:.topLeading,endPoint:.bottomTrailing)
            Image(systemName:back ? "checkmark.seal.fill":"sparkles").font(.system(size:65))
                .foregroundStyle(.white.opacity(0.5)).frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.topTrailing).padding(18)
            VStack(alignment:.leading,spacing:6){
                Text(back ? "Details":"A little surprise").font(.system(size:24,weight:.bold,design:.rounded))
                Text(back ? "A real native second face.":"Tap to reveal the other side.").font(.subheadline)
            }.foregroundStyle(.white).padding(20)
        }.frame(height:172).clipShape(RoundedRectangle(cornerRadius:24,style:.continuous))
    }

    public var body:some View {
        let p=SpanPalette(dark:scheme == .dark)
        ScrollView {
            VStack(alignment:.leading,spacing:20){
                SpanText(component.rawValue,type:.h2)
                SpanDescription("Original native SwiftUI component")
                demo
            }.padding(20).frame(maxWidth:.infinity,alignment:.leading)
        }.scrollDismissesKeyboard(.interactively).background(p.background).navigationTitle(component.rawValue)
    }

    @ViewBuilder private var demo:some View {
        let p=SpanPalette(dark:scheme == .dark)
        switch component {
        case .autocomplete:
            SpanAutocomplete(options:countries,query:$query,selection:$autocompleteSelection,
                             placeholder:"Search a location",accessibilityTitle:"Search options")
            amount("Selected: "+(autocompleteSelection ?? "None"))
        case .comboBox:
            SpanComboBox(options:["Draft","In review","Ready"],value:$combo)
            amount("Selected: "+combo)
        case .morphTabs:
            SpanMorphTabs(items:morphItems,selection:$tab)
            amount("Selected: "+tab)
        case .numberStepper:
            SpanNumberStepper(value:$quantity,range:1...10)
            amount("Quantity: "+String(quantity))
        case .progressBar:
            SpanProgressBar(value:progress,label:"Upload progress")
            SpanButton("Advance progress"){advance()}
            amount("Progress: "+String(Int((progress*100).rounded()))+"%")
        case .progressCircle:
            SpanProgressCircle(value:progress,label:"Complete").frame(maxWidth:.infinity)
            SpanButton("Advance progress"){advance()}
            amount("Progress: "+String(Int((progress*100).rounded()))+"%")
        case .datePicker:
            SpanSurface {
                SpanDatePicker("Select a date",selection:$date)
            }
            amount("Date: "+selectedDateString)
        case .flipCard:
            SpanFlipCard(flipped:$flipped) { flipFace(false) } back: { flipFace(true) }
            amount(flipped ? "Back":"Front")
        case .timeline:
            SpanSurface {SpanTimeline(entries:timelineEntries,selectedID:$timelineSelection)}
            amount("Selected: "+(timelineSelection ?? "None"))
        case .modelSelector:
            SpanModelSelector(options:models,selection:$model)
            amount("Selected: "+model)
            SpanDescription("Local selection only. No model is invoked.")
        case .chatAttachment:
            SpanChatAttachments(items:$attachments)
            SpanButton("Attach generated sample",variant:.secondary){addGeneratedSample()}
            if let sampleError{SpanFieldError(sampleError)}
            amount("Attachments: "+String(attachments.count))
            SpanDescription("Files stay local. The importer does not upload.")
        case .parallaxCarousel:
            SpanParallaxCarousel(items:slides,selectedIndex:$carousel)
            amount("Slide: "+slides[min(max(0,carousel),slides.count-1)].title)
        case .stackCarousel:
            SpanStackCarousel(items:slides,selectedIndex:$carousel)
            amount("Card: "+slides[min(max(0,carousel),slides.count-1)].title)
        case .swipeActions:
            SpanSwipeActions(items:$swipeItems).frame(height:240)
            amount("Archived: "+String(swipeItems.filter{$0.archived}.count)+" · Rows: "+String(swipeItems.count))
            SpanDescription("Swipe left for archive and delete; swipe right for favorite.")
        case .draggableCard:
            SpanDraggableCard(offset:$dragOffset){
                VStack(spacing:6){
                    Image(systemName:"hand.draw").foregroundStyle(p.accent)
                    Text("Drag me").font(.subheadline.weight(.semibold))
                }.foregroundStyle(p.foreground)
            }
            SpanButton("Reset position",variant:.secondary){ dragOffset = .zero }
            amount("Offset: "+String(Int(dragOffset.width))+", "+String(Int(dragOffset.height)))
        }
    }
}
