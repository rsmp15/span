// MIT (c) 2026 beUI and Saurabh; native SwiftUI motion catalog.
import SwiftUI
public enum SpanMotionComponent: String, CaseIterable, Identifiable {
    case addToCart = "motion-add-to-cart", agentActivity = "motion-agent-activity", alert = "motion-alert", animatedBadge = "motion-animated-badge", approvalCard = "motion-approval-card", avatarGroup = "motion-avatar-group", beforeAfter = "motion-before-after", bookmarkButton = "motion-bookmark-button", bottomSheet = "motion-bottom-sheet", bouncyAccordion = "motion-bouncy-accordion", button = "motion-button", card = "motion-card", checkbox = "motion-checkbox", citations = "motion-citations", codeBlock = "motion-code-block", colorPicker = "motion-color-picker", confetti = "motion-confetti", copyButton = "motion-copy-button", donut = "motion-donut", expandableControl = "motion-expandable-control", fileDiff = "motion-file-diff", followButton = "motion-follow-button", imageGeneration = "motion-image-generation", imageViewer = "motion-image-viewer", input = "motion-input", keypad = "motion-keypad", likeButton = "motion-like-button", lineChart = "motion-line-chart", loader = "motion-loader", loadingStates = "motion-loading-states", lockToggle = "motion-lock-toggle", menu = "motion-menu", message = "motion-message", messageBubble = "motion-message-bubble", messageScroller = "motion-message-scroller", morphingModal = "motion-morphing-modal", multiSelect = "motion-multi-select", muteToggle = "motion-mute-toggle", notificationBell = "motion-notification-bell", number = "motion-number", otpInput = "motion-otp-input", promptInput = "motion-prompt-input", radio = "motion-radio", rangeSlider = "motion-range-slider", select = "motion-select", slideButton = "motion-slide-button", sortableStack = "motion-sortable-stack", sparkline = "motion-sparkline", starRating = "motion-star-rating", streamingResponse = "motion-streaming-response", swipeDeck = "motion-swipe-deck", swipeableList = "motion-swipeable-list", `switch` = "motion-switch", tabs = "motion-tabs", textAnimation = "motion-text-animation", toast = "motion-toast", todoList = "motion-todo-list", toolApproval = "motion-tool-approval", toolResult = "motion-tool-result", upvoteButton = "motion-upvote-button", voiceOrb = "motion-voice-orb", wheelPicker = "motion-wheel-picker"
    public var id: String { rawValue }
}
public struct SpanMotionComponentExample: View {
    let component:SpanMotionComponent
    @State private var count = 0
    @State private var selected = false
    @State private var show = false
    @State private var visible = true
    @State private var text = ""
    @State private var choice = "Design"
    @State private var choices:Set<String> = ["Design"]
    @State private var accordion:Int? = nil
    @State private var number = 0.5
    @State private var color:Color = .blue
    @State private var items = ["Design","Build","Review"]
    @State private var messages = ["Hello! Let's build the native catalog.","Great, we can start with the design."]
    @State private var seed = 0
    @State private var gestureOutcome = "No decision"
    @State private var buttonStatus:SpanMotionStatefulButton.Status = .idle
    @Environment(\.accessibilityReduceMotion) private var reduced
    public init(_ component:SpanMotionComponent) { self.component = component }
    public var body:some View {
        ScrollView {
            VStack(alignment:.leading,spacing:20) {
                SpanText(component.rawValue,type:.h2)
                SpanDescription("beUI-inspired native SwiftUI motion snippet")
                demonstration
                Text("Interaction count: \(count)").font(.caption).accessibilityIdentifier("motion-interaction-count")
            }.padding(20).frame(maxWidth:.infinity,alignment:.leading)
        }.navigationTitle(component.rawValue)
    }
    @ViewBuilder private var sampleImage:some View {
        ZStack { LinearGradient(colors:[.indigo,.cyan],startPoint:.topLeading,endPoint:.bottomTrailing); Image(systemName:"mountain.2.fill").font(.system(size:68)).foregroundStyle(.white.opacity(0.8)) }
            .frame(height:150).clipShape(RoundedRectangle(cornerRadius:16))
    }
    @ViewBuilder private var demonstration:some View {
        switch component {
        case .addToCart:
            SpanMotionAddToCart(quantity:$count)
        case .agentActivity:
            SpanMotionAgentActivity(steps:items,completed:count)
            SpanMotionButton("Next step") { count = min(items.count,count+1) }
        case .alert:
            SpanMotionAlert("Saved successfully",detail:"Your changes are ready.",color:.green,visible:$visible)
            SpanMotionButton("Show alert",variant:.outline) { withAnimation(reduced ? nil : SpanMotion.layout) { visible = true; count += 1 } }
        case .animatedBadge:
            SpanMotionAnimatedBadge(selected ? "Complete" : "Working",icon:selected ? "checkmark.circle" : "clock",color:selected ? .green : .blue)
            SpanMotionButton("Change status") { withAnimation(reduced ? nil : SpanMotion.swap) { selected.toggle();count += 1 } }
        case .approvalCard:
            SpanMotionApprovalCard(questions:["What should we build?","Ready to proceed?"],options:["Yes","No"]) { _ in count += 1 }
        case .avatarGroup:
            SpanMotionAvatarGroup(["Maya Chen","Kai Moreno","Sofia Lee","Alex Brown","Sam Quinn"])
        case .beforeAfter:
            SpanMotionBeforeAfter(value:$number) { Rectangle().fill(.orange).overlay(Text("Before").font(.headline)) } after:{ Rectangle().fill(.indigo).overlay(Text("After").font(.headline).foregroundStyle(.white)) }
            Text("\(Int(number*100)) percent")
        case .bookmarkButton:
            SpanMotionBookmarkButton(selected:$selected)
        case .bottomSheet:
            SpanMotionBottomSheet(open:$show) { Text("Nearby places").font(.title2);Text("Drag to change the sheet height.");SpanMotionButton("Done") { show = false;count += 1 } }
        case .bouncyAccordion:
            SpanMotionBouncyAccordion(titles:["What is motion?","How does it work?"],descriptions:["A spring-driven native component.","Tap a row to reveal more."],selected:$accordion)
        case .button:
            SpanMotionButton("Primary",icon:"arrow.right") { count += 1 }
            SpanMotionButton("Secondary",variant:.secondary) { count += 1 }
            SpanMotionButton("Outline",variant:.outline) { count += 1 }
            SpanMotionButton("Ghost",variant:.ghost) { count += 1 }
            SpanMotionStatefulButton("Save",status:buttonStatus) {
                buttonStatus = .loading
                Task { try? await Task.sleep(nanoseconds:650_000_000);buttonStatus = .success;count += 1 }
            }
        case .card:
            SpanMotionCard("Review order",selected:$selected) { Text("Choose this card to select it.") }
            Text(selected ? "Selected":"Not selected").font(.caption).accessibilityIdentifier("motion-card-state")
        case .checkbox:
            SpanMotionCheckbox("Accept terms",checked:$selected)
        case .citations:
            SpanMotionCitations(["Apple SwiftUI documentation","beUI Native motion tokens"])
        case .codeBlock:
            SpanMotionCodeBlock(filename:"main.swift",code:"let count = 42\nprint(count)")
        case .colorPicker:
            SpanMotionColorPicker(color:$color)
        case .confetti:
            ZStack { SpanMotionButton("Celebrate") { seed += 1;count += 1 };SpanMotionConfetti(trigger:seed) }.frame(height:200)
        case .copyButton:
            SpanMotionCopyButton("Span")
        case .donut:
            SpanMotionDonut([42,28,18,12])
        case .expandableControl:
            SpanMotionExpandableControl(expanded:$selected)
        case .fileDiff:
            SpanMotionFileDiff(filename:"main.swift",lines:[" let build = 1","-print(\"old\")","+print(\"new\")"])
        case .followButton:
            SpanMotionFollowButton(selected:$selected)
        case .imageGeneration:
            SpanMotionImageGeneration(prompt:"Sunset in the mountains",complete:selected) { sampleImage }
            SpanMotionButton("Complete preview") { selected.toggle();count += 1 }
        case .imageViewer:
            SpanMotionImageViewer { sampleImage }
        case .input:
            SpanMotionInput("Email",text:$text,error:selected,success:!text.isEmpty && !selected)
            SpanMotionButton("Toggle error",variant:.outline) { selected.toggle();count += 1 }
        case .keypad:
            SpanMotionKeypad(value:$text)
        case .likeButton:
            SpanMotionLikeButton(selected:$selected,count:128)
        case .lineChart:
            SpanMotionLineChart([4,7,5,12,8,14,10])
        case .loader:
            LazyVGrid(columns:[GridItem(.adaptive(minimum:80))]) { ForEach(SpanMotionLoader.Style.allCases,id:\.rawValue) { style in VStack { SpanMotionLoader(style,size:48);Text(style.rawValue).font(.caption) } } }
        case .loadingStates:
            SpanMotionLoadingStates(phases:["Reading brief","Analyzing","Preparing response"])
        case .lockToggle:
            SpanMotionLockToggle(locked:$selected)
        case .menu:
            SpanMotionMenu(options:["Edit","Share","Delete"],selection:$choice)
            Text(choice)
        case .message:
            SpanMotionMessage(sender:"Assistant",text:"A native motion message.")
            SpanMotionMessage(sender:"You",text:"Looks good!",outgoing:true)
        case .messageBubble:
            SpanMotionMessageBubble("Hello! This is an animated chat bubble.")
            SpanMotionMessageBubble("A reply from the other side.",outgoing:true)
        case .messageScroller:
            SpanMotionMessageScroller(messages:messages)
            SpanMotionButton("Add message") { messages.append("Message \(messages.count+1)");count += 1 }
        case .morphingModal:
            SpanMotionMorphingModal("Open details",opened:$show) { Text("The same surface morphs into a larger panel.") }
        case .multiSelect:
            SpanMotionMultiSelect(options:items,selection:$choices)
        case .muteToggle:
            SpanMotionMuteToggle(muted:$selected)
        case .notificationBell:
            SpanMotionNotificationBell(count:$count)
            SpanMotionButton("New notification") { count += 1 }
        case .number:
            SpanMotionNumber(100+count*73)
            SpanMotionButton("Increase") { count += 1 }
        case .otpInput:
            SpanMotionOTPInput(text:$text)
        case .promptInput:
            SpanMotionPromptInput(text:$text) { value in messages.append(value);count += 1 }
        case .radio:
            SpanMotionRadio(options:items,value:$choice)
        case .rangeSlider:
            SpanMotionRangeSlider(value:$number,in:0...1)
            Text("\(Int(number*100)) percent")
        case .select:
            SpanMotionSelect(options:items,selection:$choice)
        case .slideButton:
            SpanMotionSlideButton("Slide to confirm") { count += 1 }
        case .sortableStack:
            SpanMotionSortableStack(items:$items)
            Text("Order: "+items.joined(separator:", ")).font(.caption).accessibilityIdentifier("motion-sort-order")
        case .sparkline:
            SpanMotionSparkline([3,6,4,9,7,12,10])
        case .starRating:
            SpanMotionStarRating(value:$count)
        case .streamingResponse:
            SpanMotionStreamingResponse("This response streams text into the native SwiftUI view.",streaming:!selected).id(seed)
            SpanMotionButton("Replay") { seed += 1;count += 1 }
        case .swipeDeck:
            SpanMotionSwipeDeck(items:$items,onSwipe:{item,direction in
                gestureOutcome=(direction == .right ? "Liked ":"Passed ")+item
            },onUndo:{item,_ in gestureOutcome="Restored "+item})
            Text(gestureOutcome).font(.caption).accessibilityIdentifier("motion-deck-decision")
        case .swipeableList:
            SpanMotionSwipeableList(items:$items,leftActions:[.favorite],rightActions:[.archive,.delete],
                onAction:{item,action,_,full in
                    gestureOutcome=action.label+" "+item+(full ? " · Full swipe":" · Tap")
                })
            Text(gestureOutcome).font(.caption).accessibilityIdentifier("motion-list-action")
            Text("Rows: "+String(items.count)).font(.caption).accessibilityIdentifier("motion-list-rows")
        case .switch:
            SpanMotionSwitch("Notifications",checked:$selected)
        case .tabs:
            SpanMotionTabs(items,selected:$choice)
            Text(choice)
        case .textAnimation:
            SpanMotionTextAnimation("Motion should feel natural and alive.").id(seed)
            SpanMotionButton("Replay") { seed += 1;count += 1 }
        case .toast:
            SpanMotionToast("Changes saved",shown:$show)
            SpanMotionButton("Show toast") { withAnimation(reduced ? nil : SpanMotion.layout) { show = true;count += 1 } }
        case .todoList:
            SpanMotionTodoList(tasks:items,completed:$choices)
        case .toolApproval:
            SpanMotionToolApproval(title:"Run local checks?",command:"swift test") { count += 1 }
        case .toolResult:
            SpanMotionToolResult(tool:"terminal.run",output:"Build completed.\n4 checks passed.")
        case .upvoteButton:
            SpanMotionUpvoteButton(selected:$selected,count:412)
        case .voiceOrb:
            SpanMotionVoiceOrb(activity:number,active:!selected)
            Slider(value:$number,in:0...1).accessibilityLabel("Voice activity")
            SpanMotionButton(selected ? "Resume" : "Pause") { selected.toggle();count += 1 }
        case .wheelPicker:
            SpanMotionWheelPicker(options:items,value:$choice)
        }
    }
}
