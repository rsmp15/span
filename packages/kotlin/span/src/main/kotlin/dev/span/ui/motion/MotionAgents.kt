package dev.span.ui.motion

import androidx.compose.animation.*
import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.*
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlin.math.*

data class MotionActivityItem(val id:String,val type:String,val label:String,val status:String="pending",val detail:String?=null)
@Composable fun MotionAgentActivity(items:List<MotionActivityItem>,status:String,modifier:Modifier=Modifier,summary:String="Activity complete"){
    var open by remember{mutableStateOf(true)};val c=MotionTheme.colors;val scroll=rememberScrollState()
    LaunchedEffect(status){open=status=="working"};LaunchedEffect(items.size,status,scroll.maxValue){if(status=="working"&&!scroll.isScrollInProgress)scroll.animateScrollTo(scroll.maxValue)}
    MotionPanel(modifier){if(status=="working")MotionTextShimmer(items.lastOrNull()?.label?:"Working…")else MotionButton(summary,{open=!open},variant=MotionVariant.Ghost)
        AnimatedVisibility(open){Column(Modifier.heightIn(max=208.dp).verticalScroll(scroll),verticalArrangement=Arrangement.spacedBy(6.dp)){items.forEach{item->Row(horizontalArrangement=Arrangement.spacedBy(8.dp),verticalAlignment=Alignment.Top){MotionText(when(item.status){"complete"->"✓";"active"->"●";else->"○"},color=if(item.status=="complete")c.success else c.primary);Column{MotionText(item.label);item.detail?.let{MotionText(it,color=c.muted,size=12)}}}}}}
    }
}
data class MotionQuestion(val id:String,val title:String,val options:List<String>,val multiple:Boolean=false,val allowCustom:Boolean=false)
@Composable fun MotionApprovalCard(title:String,description:String,modifier:Modifier=Modifier,onApprove:()->Unit,onReject:()->Unit,onRequestChanges:(()->Unit)?=null,status:String="pending"){
    MotionPanel(modifier){MotionText(title,size=18);MotionText(description,color=MotionTheme.colors.muted);if(status=="pending"){MotionButton("Approve",onApprove);onRequestChanges?.let{MotionButton("Request changes",it,variant=MotionVariant.Outline)};MotionButton("Reject",onReject,variant=MotionVariant.Ghost)}else MotionAnimatedBadge(status,if(status=="approved")"success" else "neutral")}
}
@Composable fun MotionApprovalQuestions(questions:List<MotionQuestion>,onSubmit:(Map<String,Set<String>>)->Unit,modifier:Modifier=Modifier){
    if(questions.isEmpty())return
    var step by remember{mutableIntStateOf(0)};var answers by remember{mutableStateOf(mapOf<String,Set<String>>())};var custom by remember{mutableStateOf("")};val q=questions[step]
    fun advance(){if(step<questions.lastIndex){step++;custom=""}else onSubmit(answers)}
    MotionPanel(modifier){MotionText("Question ${step+1} of ${questions.size}");AnimatedContent(step,label="question"){index->val question=questions[index];Column{MotionText(question.title,size=18);if(question.multiple)question.options.forEach{o->MotionCheckbox(o in answers[question.id].orEmpty(),{v->val s=answers[question.id].orEmpty();answers=answers+(question.id to if(v)s+o else s-o)},o)}else MotionRadio(question.options,answers[question.id]?.firstOrNull().orEmpty(),{answers=answers+(question.id to setOf(it))});if(question.allowCustom||question.options.isEmpty())MotionInput(custom,{custom=it;answers=answers+(question.id to setOf(it))},placeholder="Your answer")}};Row(horizontalArrangement=Arrangement.spacedBy(8.dp)){MotionButton("Back",{step=(step-1).coerceAtLeast(0)},variant=MotionVariant.Outline,enabled=step>0);MotionButton(if(step==questions.lastIndex)"Submit" else "Next",{advance()},enabled=answers[q.id].orEmpty().any{it.isNotBlank()})}}
}
data class MotionCitation(val title:String,val domain:String,val url:String?=null)
@Composable fun MotionCitations(sources:List<MotionCitation>,onOpen:(MotionCitation)->Unit,modifier:Modifier=Modifier,initialOpen:Boolean=false){
    var open by remember{mutableStateOf(initialOpen)}
    Column(modifier){MotionButton("Sources · ${sources.size}",{open=!open},variant=MotionVariant.Outline);AnimatedVisibility(open){MotionPanel{sources.forEachIndexed{i,s->Row(Modifier.fillMaxWidth().clickable{onOpen(s)}.padding(5.dp),horizontalArrangement=Arrangement.spacedBy(8.dp)){MotionText("${i+1}",color=MotionTheme.colors.primary);Column{MotionText(s.title);MotionText(s.domain,color=MotionTheme.colors.muted,size=12)}}}}}}
}
@Composable fun MotionCodeBlock(code:String,filename:String,modifier:Modifier=Modifier,streaming:Boolean=false,onCopy:(suspend ()->Unit)?=null){
    val c=MotionTheme.colors;var wrap by remember{mutableStateOf(false)}
    MotionPanel(modifier){Row(verticalAlignment=Alignment.CenterVertically){MotionText(filename,Modifier.weight(1f));MotionText(if(streaming)"Writing" else "Ready",color=c.muted);MotionButton(if(wrap)"Unwrap" else "Wrap",{wrap=!wrap},variant=MotionVariant.Ghost)};Column(Modifier.heightIn(max=240.dp).verticalScroll(rememberScrollState())){code.lines().forEachIndexed{i,line->Row(horizontalArrangement=Arrangement.spacedBy(8.dp)){MotionText("${i+1}",Modifier.width(28.dp),color=c.muted,size=12);Text(line,Modifier.then(if(wrap)Modifier else Modifier.horizontalScroll(rememberScrollState())),color=if(line.trimStart().startsWith("//"))c.success else c.foreground,fontFamily=FontFamily.Monospace,fontSize=12.sp)}}};if(onCopy!=null)MotionCopyButton(onCopy)}
}
data class MotionDiffLine(val text:String,val kind:String="context",val oldLine:Int?=null,val newLine:Int?=null)
@Composable fun MotionFileDiff(file:String,lines:List<MotionDiffLine>,streaming:Boolean,modifier:Modifier=Modifier){
    val c=MotionTheme.colors;var open by remember{mutableStateOf(true)}
    LaunchedEffect(streaming){open=true}
    MotionPanel(modifier){MotionButton("$file +${lines.count{it.kind=="added"}} −${lines.count{it.kind=="removed"}}",{open=!open},variant=MotionVariant.Ghost);AnimatedVisibility(open){Column{lines.forEachIndexed{i,line->val color=when(line.kind){"added"->c.success;"removed"->c.destructive;else->c.muted};Row(Modifier.fillMaxWidth().background(color.copy(alpha=.08f)).padding(3.dp),horizontalArrangement=Arrangement.spacedBy(6.dp)){MotionText(line.newLine?.toString()?:line.oldLine?.toString()?:"${i+1}",color=c.muted,size=12);MotionText(when(line.kind){"added"->"+";"removed"->"−";else->" "},color=color);Text(line.text,color=c.foreground,fontFamily=FontFamily.Monospace,fontSize=12.sp)}}}}}
}
@Composable fun MotionImageGeneration(status:String,prompt:String,modifier:Modifier=Modifier,onRetry:(()->Unit)?=null,media:@Composable ()->Unit){
    val c=MotionTheme.colors;val active=status in listOf("queued","generating","refining");val no=MotionTheme.disableAnimation
    val p=if(active&&!no){val t=rememberInfiniteTransition(label="lens");val f by t.animateFloat(0f,1f,infiniteRepeatable(tween(2500,easing=LinearEasing),RepeatMode.Reverse),label="dither");f}else .5f
    MotionPanel(modifier){Box(Modifier.fillMaxWidth().aspectRatio(1.5f).clip(RoundedCornerShape(10.dp)).background(c.background)){Box(Modifier.fillMaxSize().alpha(if(status=="complete")1f else if(status=="refining").62f else 0f)){media()};if(active)Canvas(Modifier.fillMaxSize()){val radius=size.minDimension*.45f;repeat(20){x->repeat(14){y->val point=Offset((x+.5f)*size.width/20,(y+.5f)*size.height/14);val d=(point-Offset(p*size.width,size.height*.5f)).getDistance();drawCircle(c.primary.copy(alpha=.15f+.65f*(1-d/radius).coerceIn(0f,1f)),2.dp.toPx()+(1-d/radius).coerceIn(0f,1f)*4.dp.toPx(),point)}}}}
        MotionAnimatedBadge(status,if(active)"loading" else if(status=="error")"danger" else "success");MotionText(prompt,color=c.muted);if(status=="error"&&onRetry!=null)MotionButton("Try again",onRetry)}
}
@Composable fun MotionThinkingShimmer(text:String="Thinking…")=MotionTextShimmer(text)
@Composable fun MotionReasoningText(phrases:List<String>,variant:String="cascade",interval:Long=1800){
    var index by remember{mutableIntStateOf(0)};val no=MotionTheme.disableAnimation
    LaunchedEffect(phrases,no){if(!no&&phrases.isNotEmpty())while(true){delay(interval.coerceAtLeast(600));index=(index+1)%phrases.size}}
    Row(verticalAlignment=Alignment.CenterVertically){MotionLoader();val phrase=phrases.getOrElse(index){"Thinking"}+"…";if(variant=="scramble")MotionTextScramble(phrase)else MotionTextCascade(phrase)}
}
@Composable fun MotionAgentProgress(label:String,running:Boolean=true,initialSeconds:Int=0){
    var elapsed by remember{mutableIntStateOf(initialSeconds)}
    LaunchedEffect(running){while(running){delay(1000);elapsed++}}
    Row(verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(8.dp)){MotionLoader("ring");MotionText("$label · ${elapsed}s")}
}
@Composable fun MotionMessageBubble(text:String,modifier:Modifier=Modifier,variant:String="soft",end:Boolean=false){
    val c=MotionTheme.colors;val shape=RoundedCornerShape(16.dp,16.dp,if(end)4.dp else 16.dp,if(end)16.dp else 4.dp)
    Row(modifier.fillMaxWidth(),horizontalArrangement=if(end)Arrangement.End else Arrangement.Start){
        val bg=when(variant){"solid"->c.primary;"tint"->c.primary.copy(alpha=.12f);"danger"->c.destructive.copy(alpha=.1f);"ghost","outline"->Color.Transparent;else->c.surface}
        MotionText(text,Modifier.fillMaxWidth(.82f).clip(shape).background(bg).then(if(variant=="outline")Modifier.border(1.dp,c.borderStrong,shape)else Modifier).padding(12.dp),color=if(variant=="solid")c.onPrimary else c.foreground)
    }
}
@Composable fun MotionMessage(from:String,text:String,time:String,modifier:Modifier=Modifier,user:Boolean=false){
    Column(modifier.fillMaxWidth(),horizontalAlignment=if(user)Alignment.End else Alignment.Start){MotionText(from,color=MotionTheme.colors.muted,size=12);MotionMessageBubble(text,variant=if(user)"solid" else "soft",end=user);MotionText(time,color=MotionTheme.colors.muted,size=11)}
}
@Composable fun MotionMessageScroller(messages:List<String>,modifier:Modifier=Modifier){
    val scroll=rememberScrollState();val scope=rememberCoroutineScope();var follow by remember{mutableStateOf(true)}
    LaunchedEffect(scroll.isScrollInProgress){if(!scroll.isScrollInProgress)follow=scroll.maxValue-scroll.value<56}
    LaunchedEffect(messages.size,scroll.maxValue){if(follow&&!scroll.isScrollInProgress)scroll.animateScrollTo(scroll.maxValue)}
    Column(modifier){Column(Modifier.height(230.dp).verticalScroll(scroll),verticalArrangement=Arrangement.spacedBy(6.dp)){messages.forEachIndexed{i,m->MotionMessageBubble(m,end=i%2==0,variant=if(i%2==0)"solid" else "soft")}};if(!follow)MotionButton("Jump to latest",{follow=true;scope.launch{scroll.animateScrollTo(scroll.maxValue)}},variant=MotionVariant.Outline)}
}
@Composable fun MotionStreamingResponse(text:String,streaming:Boolean,modifier:Modifier=Modifier,onCopy:(suspend ()->Unit)?=null,onRetry:(()->Unit)?=null,onFeedback:((String?)->Unit)?=null){
    var feedback by remember{mutableStateOf<String?>(null)}
    Column(modifier){MotionText(text);if(streaming)MotionThinkingShimmer()else AnimatedVisibility(true){Row(horizontalArrangement=Arrangement.spacedBy(6.dp)){if(onCopy!=null)MotionCopyButton(onCopy,showLabel=false);onRetry?.let{MotionButton("Retry",it,variant=MotionVariant.Ghost)};if(onFeedback!=null)listOf("Helpful","Not helpful").forEach{r->MotionButton(r,{feedback=if(feedback==r)null else r;onFeedback(feedback)},variant=if(feedback==r)MotionVariant.Secondary else MotionVariant.Ghost)}}}}
}
data class MotionTodo(val title:String,val status:String,val progress:Int?=null)
@Composable fun MotionTodoList(items:List<MotionTodo>,modifier:Modifier=Modifier,title:String="Tasks"){
    val c=MotionTheme.colors;var open by remember{mutableStateOf(true)};val done=items.count{it.status=="completed"}
    LaunchedEffect(done,items.size){open=done<items.size}
    MotionPanel(modifier){MotionButton("$title · $done of ${items.size}",{open=!open},variant=MotionVariant.Ghost);AnimatedVisibility(open){Column(Modifier.heightIn(max=248.dp).verticalScroll(rememberScrollState())){items.forEach{item->Row(verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(8.dp)){if(item.status=="in-progress")CircularProgressIndicator(progress={item.progress?.div(100f)?:.6f},modifier=Modifier.size(20.dp),color=c.primary,strokeWidth=2.dp)else MotionText(when(item.status){"completed"->"✓";"cancelled"->"×";else->"○"},color=if(item.status=="completed")c.success else c.muted);Text(item.title,color=c.foreground,textDecoration=if(item.status=="completed")TextDecoration.LineThrough else TextDecoration.None)}}}}}
}
@Composable fun MotionToolApproval(tool:String,title:String,parameters:Map<String,String>,status:String,onAllow:()->Unit,onDeny:()->Unit,modifier:Modifier=Modifier,risk:String="normal",result:String?=null){
    var details by remember{mutableStateOf(false)};val c=MotionTheme.colors;val interaction=remember{MutableInteractionSource()};val pressed by interaction.collectIsPressedAsState();var progress by remember{mutableFloatStateOf(0f)}
    val duration=when(risk){"low"->0;"high"->900;else->600}
    LaunchedEffect(pressed,status){if(pressed&&status=="approval"&&duration>0){progress=0f;repeat(duration/20){delay(20);progress=(it+1)*20f/duration};onAllow()}else progress=0f}
    MotionPanel(modifier){MotionText(tool,color=c.muted);MotionAnimatedBadge(status);MotionText(title,size=18);if(status=="approval"){MotionButton("View details",{details=!details},variant=MotionVariant.Ghost);AnimatedVisibility(details){Column{parameters.forEach{(k,v)->MotionText("$k: $v")}}}
        Box(Modifier.fillMaxWidth().height(46.dp).clip(RoundedCornerShape(10.dp)).background(c.surface).border(1.dp,c.borderStrong,RoundedCornerShape(10.dp)).clickable(interactionSource=interaction,indication=null,role=Role.Button,onClick={if(duration==0)onAllow()}),contentAlignment=Alignment.Center){Box(Modifier.fillMaxWidth(progress).fillMaxHeight().align(Alignment.CenterStart).background(c.primary.copy(alpha=.3f)));MotionText(if(duration==0)"Allow once" else if(pressed)"Keep holding…" else "Hold to allow")}
        MotionButton("Deny",onDeny,variant=MotionVariant.Outline)};if(status=="running")LinearProgressIndicator(Modifier.fillMaxWidth(),color=c.primary);result?.let{MotionText(it)}}
}
@Composable fun MotionToolResult(tool:String,title:String,output:String,status:String,modifier:Modifier=Modifier,onCopy:(suspend ()->Unit)?=null,onRetry:(()->Unit)?=null){
    var open by remember{mutableStateOf(status=="running")};LaunchedEffect(status){open=status=="running"}
    MotionPanel(modifier){MotionText(tool,color=MotionTheme.colors.muted);MotionButton(title,{open=!open},variant=MotionVariant.Ghost);MotionAnimatedBadge(status,if(status=="running")"loading" else if(status=="error")"danger" else "success");AnimatedVisibility(open){MotionCodeBlock(output,"Output",streaming=status=="running",onCopy=onCopy)};if(status=="running")LinearProgressIndicator(Modifier.fillMaxWidth());onRetry?.let{MotionButton("Run again",it,variant=MotionVariant.Outline)}}
}
data class MotionToastItem(val id:String,val title:String,val description:String?=null,val status:String="info")
@Composable fun MotionToast(items:List<MotionToastItem>,onDismiss:(String)->Unit,modifier:Modifier=Modifier){
    var expanded by remember{mutableStateOf(false)}
    Column(modifier.animateContentSize(),verticalArrangement=Arrangement.spacedBy(5.dp)){if(items.isNotEmpty()){if(items.size>1)MotionButton(if(expanded)"Collapse" else "${items.size} notifications",{expanded=!expanded},variant=MotionVariant.Ghost);(if(expanded)items else items.takeLast(1)).forEach{item->MotionPanel{Row(verticalAlignment=Alignment.CenterVertically){MotionAnimatedBadge(item.status,item.status);Column(Modifier.weight(1f).padding(start=8.dp)){MotionText(item.title);item.description?.let{MotionText(it,color=MotionTheme.colors.muted,size=12)}};MotionButton("×",{onDismiss(item.id)},variant=MotionVariant.Ghost)}}}}}
}
