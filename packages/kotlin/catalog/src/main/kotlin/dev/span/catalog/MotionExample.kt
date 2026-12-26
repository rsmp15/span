package dev.span.catalog

import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalClipboardManager
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.unit.dp
import dev.span.ui.motion.*
import kotlinx.coroutines.delay

val motionComponentIds=listOf(
    "motion-add-to-cart",
    "motion-agent-activity",
    "motion-alert",
    "motion-animated-badge",
    "motion-approval-card",
    "motion-avatar-group",
    "motion-before-after",
    "motion-bookmark-button",
    "motion-bottom-sheet",
    "motion-bouncy-accordion",
    "motion-button",
    "motion-card",
    "motion-checkbox",
    "motion-citations",
    "motion-code-block",
    "motion-color-picker",
    "motion-confetti",
    "motion-copy-button",
    "motion-donut",
    "motion-expandable-control",
    "motion-file-diff",
    "motion-follow-button",
    "motion-image-generation",
    "motion-image-viewer",
    "motion-input",
    "motion-keypad",
    "motion-like-button",
    "motion-line-chart",
    "motion-loader",
    "motion-loading-states",
    "motion-lock-toggle",
    "motion-menu",
    "motion-message",
    "motion-message-bubble",
    "motion-message-scroller",
    "motion-morphing-modal",
    "motion-multi-select",
    "motion-mute-toggle",
    "motion-notification-bell",
    "motion-number",
    "motion-otp-input",
    "motion-prompt-input",
    "motion-radio",
    "motion-range-slider",
    "motion-select",
    "motion-slide-button",
    "motion-sortable-stack",
    "motion-sparkline",
    "motion-star-rating",
    "motion-streaming-response",
    "motion-swipe-deck",
    "motion-swipeable-list",
    "motion-switch",
    "motion-tabs",
    "motion-text-animation",
    "motion-toast",
    "motion-todo-list",
    "motion-tool-approval",
    "motion-tool-result",
    "motion-upvote-button",
    "motion-voice-orb",
    "motion-wheel-picker",
)
private val demoOptions=listOf(MotionOption("expo","Expo"),MotionOption("flutter","Flutter"),MotionOption("compose","Compose"),MotionOption("legacy","Legacy",true))
@Composable fun MotionExample(id:String){
    var checked by remember{mutableStateOf(false)}
    var open by remember{mutableStateOf(false)}
    var number by remember{mutableIntStateOf(0)}
    var amount by remember{mutableFloatStateOf(40f)}
    var text by remember{mutableStateOf("")}
    var status by remember{mutableStateOf("approval")}
    var selected by remember{mutableStateOf("expo")}
    var choices by remember{mutableStateOf(setOf<String>())}
    var color by remember{mutableStateOf(Color(0xFF0285F7))}
    var items by remember{mutableStateOf(listOf("First","Second","Third","Fourth"))}
    val clipboard=LocalClipboardManager.current
    when(id){
        "add-to-cart"->MotionAddToCart(number,{number=it})
        "agent-activity"->{MotionAgentActivity(listOf(MotionActivityItem("1","step","Reading brief","complete"),MotionActivityItem("2","search","Searching sources",if(checked)"complete"else"active","3 results"),MotionActivityItem("3","tool","Editing draft","pending")),if(checked)"complete"else"working");MotionButton("Finish",{checked=!checked})}
        "alert"->{MotionAlert(!checked,{checked=!it},"Changes saved","Your changes are now available.",status="success");MotionButton("Show alert",{checked=false})}
        "animated-badge"->{MotionAnimatedBadge(if(checked)"Synced"else"Syncing",if(checked)"success"else"loading");MotionButton("Change status",{checked=!checked})}
        "approval-card"->{MotionApprovalCard("Publish update?","Review your changes before continuing.",onApprove={status="approved"},onReject={status="rejected"},status=if(status=="approval")"pending"else status);MotionApprovalQuestions(listOf(MotionQuestion("a","Select scope",listOf("Full","Limited")),MotionQuestion("b","Checks",listOf("Compile","Device"),true)),{text=it.toString()});Text(text)}
        "avatar-group"->MotionAvatarGroup(listOf("Maya Chen","Kai Moreno","Saurabh","Ritesh","Alex","Sam"))
        "before-after"->MotionBeforeAfter(amount,{amount=it},before={drawRect(Color(0xFF7783AC));drawCircle(Color(0xFFFADFA9),size.minDimension*.26f)},after={drawRect(Color(0xFF435F52));drawCircle(Color(0xFFFFC36C),size.minDimension*.26f)})
        "bookmark-button"->{MotionBookmarkButton(checked,{checked=it});Text(if(checked)"Saved: Yes"else"Saved: No")}
        "bottom-sheet"->{MotionButton("Open sheet",{open=true});MotionBottomSheet(open,{open=false},"Nearby places"){Text("Choose a destination");MotionButton("Done",{open=false})}}
        "bouncy-accordion"->{
            var groupSelected by remember{mutableStateOf<String?>(null)}
            MotionBouncyAccordionGroup(listOf(
                MotionAccordionEntry("about","What is Span?"){Text("A native, reusable component library.")},
                MotionAccordionEntry("theme","Can I theme it?"){Text("Switch between light and dark from the catalog.")}),groupSelected,{groupSelected=it})
        }
        "button"->{MotionVariant.entries.forEach{v->MotionButton(v.name,{number++},variant=v)};MotionStatefulButton(if(checked)MotionState.Success else MotionState.Idle,{checked=!checked});Text("Clicks: $number")}
        "card"->{MotionCard("Project","Selectable motion card",selected=checked,onClick={checked=!checked}){Text("Card content")};Text(if(checked)"Card: Selected"else"Card: Not selected",color=MotionTheme.colors.muted)}
        "checkbox"->MotionCheckbox(checked,{checked=it},"Accept terms",description="One touch target")
        "citations"->{MotionCitations(listOf(MotionCitation("Compose","developer.android.com"),MotionCitation("beUI Native","github.com")),onOpen={text=it.title});Text(text)}
        "code-block"->MotionCodeBlock("fun main() {\n  println(\"Hello\")\n}","Main.kt",onCopy={clipboard.setText(AnnotatedString("fun main() {}"))})
        "color-picker"->MotionColorPicker(color,{color=it})
        "confetti"->{MotionButton("Celebrate",{number++});MotionConfetti(number)}
        "copy-button"->{MotionCopyButton({clipboard.setText(AnnotatedString("Span motion"));number++});Text("Copies: $number")}
        "donut"->{MotionDonut(amount/100);MotionRangeSlider(amount,{amount=it})}
        "expandable-control"->MotionExpandableControl("Share",open,{open=it}){MotionButton("Copy",{clipboard.setText(AnnotatedString("Span"))},variant=MotionVariant.Ghost);MotionButton("Done",{open=false},variant=MotionVariant.Ghost)}
        "file-diff"->MotionFileDiff("Main.kt",listOf(MotionDiffLine("fun main() {"),MotionDiffLine("  old()","removed"),MotionDiffLine("  new()","added"),MotionDiffLine("}")),false)
        "follow-button"->{MotionFollowButton(checked,{checked=it});Text(if(checked)"Subscription: Following"else"Subscription: Not following")}
        "image-generation"->{MotionImageGeneration(if(checked)"complete"else"generating","A quiet mountain landscape"){Box(Modifier.fillMaxSize().background(Color(0xFF50878E)))};MotionButton("Toggle result",{checked=!checked})}
        "image-viewer"->{MotionButton("View images",{open=true});MotionImageViewer(open,{open=false},listOf({Box(Modifier.fillMaxSize().background(Color(0xFFD99D60)))},{Box(Modifier.fillMaxSize().background(Color(0xFF50878E)))}))}
        "input"->MotionInput(text,{text=it},placeholder="Email")
        "keypad"->{Text(text.ifBlank{"Enter PIN"});MotionKeypad({text+=it},{text=text.dropLast(1)})}
        "like-button"->{MotionLikeButton(checked,{checked=it},128);Text("Likes: "+(128+if(checked)1 else 0))}
        "line-chart"->{MotionLineChart(listOf(3f,7f,4f,8f,6f,10f),onPoint={number=it});Text("Point: $number")}
        "loader"->{MotionLoader();MotionLoader("ring")}
        "loading-states"->{MotionThinkingShimmer();MotionReasoningText(listOf("Thinking","Planning","Working"));MotionAgentProgress("Processing",!checked);MotionButton("Pause",{checked=!checked})}
        "lock-toggle"->{MotionLockToggle(!checked,{checked=!it});Text(if(!checked)"Lock: Locked"else"Lock: Unlocked")}
        "menu"->{MotionMenu(demoOptions,{selected=it});Text(selected)}
        "message"->{MotionMessage("You","Can you summarize?", "9:41",user=true);MotionMessage("Assistant","Of course.", "9:42")}
        "message-bubble"->{listOf("soft","solid","tint","outline","ghost","danger").forEachIndexed{i,v->MotionMessageBubble("Surface: $v",variant=v,end=i%2==0)}}
        "message-scroller"->{MotionMessageScroller(items);MotionButton("Add message",{items=items+("Message "+items.size)})}
        "morphing-modal"->MotionMorphingModal(open,{open=it},"Open details"){Text("Modal content")}
        "multi-select"->MotionMultiSelect(demoOptions,choices,{choices=it})
        "mute-toggle"->{MotionMuteToggle(checked,{checked=it});Text(if(checked)"Audio: Muted"else"Audio: Unmuted")}
        "notification-bell"->{MotionNotificationBell(number,{number=it});MotionButton("New notification",{number++});Text("Unread: $number")}
        "number"->{MotionNumber(number.toDouble());MotionButton("Increase",{number+=127})}
        "otp-input"->MotionOtpInput(text,{text=it})
        "prompt-input"->{MotionPromptInput(text,{text=it},{items=items+it;text=""});Text(items.lastOrNull().orEmpty())}
        "radio"->MotionRadio(listOf("expo","flutter","compose"),selected,{selected=it})
        "range-slider"->{MotionRangeSlider(amount,{amount=it},step=5f);Text("${amount.toInt()}")}
        "select"->MotionSelect(demoOptions,selected,{selected=it})
        "slide-button"->{MotionSlideButton(if(checked)MotionState.Success else MotionState.Idle,{checked=true});MotionButton("Reset",{checked=false})}
        "sortable-stack"->MotionSortableStack(items,{items=it},Modifier.testTag("revised-sort"))
        "sparkline"->MotionSparkline(listOf(1f,4f,3f,7f,6f,9f))
        "star-rating"->MotionStarRating(number,{number=it})
        "streaming-response"->{MotionStreamingResponse("A native Compose response with feedback.",!checked,onCopy={clipboard.setText(AnnotatedString("A native Compose response"))},onFeedback={text=it.orEmpty()});MotionButton("Finish",{checked=true});Text(text)}
        "swipe-deck"->{MotionSwipeDeck(items,{item,_->items=items-item},Modifier.testTag("revised-deck"));MotionButton("Reset",{items=listOf("First","Second","Third","Fourth")})}
        "swipeable-list"->{MotionSwipeableList(items,{items=items-it},Modifier.testTag("revised-list"));MotionButton("Reset",{items=listOf("First","Second","Third","Fourth")})}
        "switch"->MotionSwitch(checked,{checked=it},"Notifications")
        "tabs"->MotionTabs(listOf("expo","flutter","compose"),selected,{selected=it}){Text("Panel: $it")}
        "text-animation"->{MotionTextReveal("Motion that feels alive");MotionChromaticTextReveal("Motion is",listOf("natural","alive"));MotionTextShimmer("Thinking");MotionTextCascade(if(checked)"Ready"else"Working");MotionTextScramble(if(checked)"SPAN"else"CODE");MotionButton("Change text",{checked=!checked})}
        "toast"->{MotionButton("Show toast",{items=items+("Saved "+items.size)});MotionToast(items.map{MotionToastItem(it,it,status="success")},{items=items-it})}
        "todo-list"->{MotionTodoList(listOf(MotionTodo("Read","completed"),MotionTodo("Build",if(checked)"completed"else"in-progress",70),MotionTodo("Verify","pending")));MotionButton("Complete build",{checked=true})}
        "tool-approval"->MotionToolApproval("terminal.run","Run tests?",mapOf("Command" to "gradle test"),status,{status="running"},{status="denied"},risk="normal")
        "tool-result"->{MotionToolResult("terminal.run","Test result","3 passed\nNo errors",if(checked)"complete"else"running",onRetry={checked=false});MotionButton("Complete",{checked=true})}
        "upvote-button"->{MotionUpvoteButton(checked,{checked=it},412);Text("Votes: "+(412+if(checked)1 else 0))}
        "voice-orb"->{MotionVoiceOrb(amount/100,active=!checked,onClick={checked=!checked});MotionRangeSlider(amount,{amount=it})}
        "wheel-picker"->{MotionWheelPicker(listOf("expo","flutter","compose","swift"),selected,{selected=it});MotionDateWheelPicker(2026,12,26,{y,m,d->text="$y-$m-$d"});Text(text)}
        else->error("Unknown motion family: $id")
    }
}
