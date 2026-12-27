package dev.span.ui

import android.os.SystemClock
import androidx.compose.animation.core.*
import androidx.compose.animation.rememberSplineBasedDecay
import androidx.compose.foundation.*
import androidx.compose.foundation.gestures.detectVerticalDragGestures
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.luminance
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.input.pointer.util.VelocityTracker
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlin.math.abs

/**
 * Native Android toast store and overlapping stack. Source-backed dimensions,
 * timer policy, stack motion and exit targets from public Apache-2.0 HeroUI
 * Native 13a45304e1996711ab0dc15f700d24d2027a5b6a (NOTICE).
 * Native spring/gesture behavior is not a frame-parity certification.
 */
enum class SpanToastPlacement { Top, Bottom }
data class SpanToastMessage(
    val title:String,
    val description:String?=null,
    val status:SpanStatus=SpanStatus.Default,
    /** Null means persistent. The actual source's ordinary timeout is 4s. */
    val durationMillis:Long?=4000L,
    val actionLabel:String?=null,
    val onAction:((SpanToastState,String)->Unit)?=null,
    val dismissButton:Boolean=false,
    val onHide:(()->Unit)?=null,
    val id:String?=null,
    val onShow:(()->Unit)?=null
)
internal class SpanToastRecord(val id:String,val message:SpanToastMessage){
    var active by mutableStateOf(true)
    var entered=false
    var visibleInHost=false
    var exitingVisible=false
    var timer:Job?=null
    var remaining:Long?=message.durationMillis?.takeIf{it>=0L}
    var timerStarted=0L
}
@Stable class SpanToastState internal constructor(private val scope:CoroutineScope,private val maxToasts:Int?){
    internal val records=mutableStateListOf<SpanToastRecord>()
    private var sequence=0L
    val activeCount:Int get()=records.count{it.active}
    val hasToasts:Boolean get()=activeCount>0
    fun show(message:SpanToastMessage):String{
        val explicit=message.id
        if(explicit!=null&&records.any{it.active&&it.id==explicit})return explicit
        val id=explicit?:"span-toast-${++sequence}"
        // A previously hidden, still-exiting record with the same explicit ID
        // cannot be used as a second Compose key when the caller shows it again.
        records.removeAll{!it.active&&it.id==id}
        val item=SpanToastRecord(id,message)
        records.add(item)
        val limit=maxToasts?.takeIf{it>=1}
        if(limit!=null){val excess=(activeCount-limit).coerceAtLeast(0);records.filter{it.active}.take(excess).forEach{hide(it.id)}}
        try{message.onShow?.invoke()}finally{resume(id)}
        return id
    }
    fun show(title:String)=show(SpanToastMessage(title))
    fun hide(id:String?=null){
        val item=if(id==null)records.lastOrNull{it.active}else records.firstOrNull{it.id==id&&it.active}
        if(item!=null){
            item.timer?.cancel();item.timer=null;item.exitingVisible=item.visibleInHost;item.active=false
            try{item.message.onHide?.invoke()}finally{scope.launch{delay(160);records.remove(item)}}
        }
    }
    fun hideAll(){records.filter{it.active}.map{it.id}.forEach{hide(it)}}
    internal fun pause(id:String){
        val item=records.firstOrNull{it.id==id&&it.active}?:return
        if(item.timer!=null){
            item.timer?.cancel();item.timer=null
            item.remaining=item.remaining?.let{(it-(SystemClock.elapsedRealtime()-item.timerStarted)).coerceAtLeast(0L)}
        }
    }
    internal fun resume(id:String){
        val item=records.firstOrNull{it.id==id&&it.active}?:return
        val remaining=item.remaining?:return
        if(item.timer!=null)return
        item.timerStarted=SystemClock.elapsedRealtime()
        item.timer=scope.launch{delay(remaining.coerceAtLeast(0L));item.timer=null;hide(id)}
    }
    internal fun dispose(){for(item in records)item.timer?.cancel();records.clear()}
}
@Composable fun rememberSpanToastState(maxToasts:Int?=null):SpanToastState{
    val scope=rememberCoroutineScope()
    val state=remember(maxToasts){SpanToastState(scope,maxToasts)}
    DisposableEffect(state){onDispose{state.dispose()}}
    return state
}

/** Place in the desired screen's overlay Box. The source Android inset is 12dp. */
@Composable fun SpanToastLayer(state:SpanToastState,placement:SpanToastPlacement=SpanToastPlacement.Top,
    maxVisibleToasts:Int=3,disableAnimation:Boolean=false,content:@Composable ()->Unit){
    Box(Modifier.fillMaxSize()){
        content()
        val align=if(placement==SpanToastPlacement.Top)Alignment.TopCenter else Alignment.BottomCenter
        val insets=if(placement==SpanToastPlacement.Top)WindowInsetsSides.Top else WindowInsetsSides.Bottom
        SpanToastHost(state,Modifier.align(align).windowInsetsPadding(WindowInsets.safeDrawing.only(insets+WindowInsetsSides.Horizontal)).padding(12.dp),
            placement,maxVisibleToasts,disableAnimation)
    }
}

@Composable fun SpanToastHost(state:SpanToastState,modifier:Modifier=Modifier,
    placement:SpanToastPlacement=SpanToastPlacement.Top,maxVisibleToasts:Int=3,disableAnimation:Boolean=false){
    val c=SpanTheme.colors;val density=LocalDensity.current;val scope=rememberCoroutineScope()
    val dark=c.background.luminance()<.5f
    fun titleTone(status:SpanStatus)=if(dark)c.status(status).takeUnless{status==SpanStatus.Default}?:c.foreground else when(status){SpanStatus.Default->c.foreground;SpanStatus.Success->Color(0xFF087F45);SpanStatus.Warning->Color(0xFF8D5100);SpanStatus.Danger->Color(0xFFB91C1C)}
    val count=maxVisibleToasts.coerceAtLeast(1);val active=state.records.filter{it.active};val front=active.lastOrNull()
    val visible=active.takeLast(count+1).map{it.id}.toSet()
    var frontHeight by remember{mutableIntStateOf(0)};var dragging by remember{mutableStateOf<String?>(null)}
    val sign=if(placement==SpanToastPlacement.Top)1f else -1f
    val align=if(sign>0)Alignment.TopCenter else Alignment.BottomCenter
    // Reserve exactly the visible stack's rear travel in inline layouts. The
    // aligned edge stays fixed, while the rear layers remain inside the host.
    val rearReserve=(10f*(active.size.coerceAtMost(count)-1).coerceAtLeast(0)).dp
    val frontNow by rememberUpdatedState(front)
    val tracker=remember{VelocityTracker()};val offsets=remember{mutableStateMapOf<String,Float>()}
    val decay=rememberSplineBasedDecay<Float>();val screenPx=with(density){LocalConfiguration.current.screenHeightDp.dp.toPx()}.coerceAtLeast(1f)
    var releasing by remember{mutableStateOf<String?>(null)}
    var raw by remember{mutableFloatStateOf(0f)}
    SideEffect{state.records.forEach{r->r.visibleInHost=r.active&&active.lastIndex-active.indexOf(r)<count}}
    fun returnHome(){
        val id=dragging
        if(id!=null){
            dragging=null;state.resume(id);val start=offsets[id]?:0f
            scope.launch{animate(start,0f,animationSpec=if(disableAnimation)snap()else SpanHeroTiming.physical(900f,120f,4f,.1f)){p,_->offsets[id]=p};offsets.remove(id)}
        }
    }
    Box(modifier.fillMaxWidth().padding(top=if(sign<0f)rearReserve else 0.dp,bottom=if(sign>0f)rearReserve else 0.dp).pointerInput(disableAnimation){
        if(!disableAnimation)awaitEachGesture{
            awaitFirstDown(requireUnconsumed=false);val held=frontNow?.id
            if(held!=null)state.pause(held)
            var pressed=true
            while(pressed){pressed=awaitPointerEvent().changes.any{it.pressed}}
            if(held!=null&&dragging!=held&&releasing!=held)state.resume(held)
        }
    }.pointerInput(placement,disableAnimation,screenPx){
        if(!disableAnimation)detectVerticalDragGestures(
            onDragStart={val id=frontNow?.id;if(id!=null&&releasing==null){dragging=id;raw=0f;tracker.resetTracking();state.pause(id)}},
            onDragCancel={if(releasing==null)returnHome()},
            onDragEnd={
                val id=dragging
                if(id!=null&&releasing==null){
                    val v=tracker.calculateVelocity().y/density.density;val dp=raw/density.density
                    if(dp*sign<0f&&(abs(dp)>50f||abs(v)>500f)){
                        releasing=id
                        val initial=offsets[id]?:0f;val releaseVelocity=tracker.calculateVelocity().y*1.5f
                        scope.launch{
                            val movement=launch{AnimationState(initialValue=initial,initialVelocity=releaseVelocity).animateDecay(decay){offsets[id]=if(sign>0f)value.coerceAtMost(0f)else value.coerceAtLeast(0f)}}
                            delay(abs(v).toLong().coerceAtMost(200L));movement.cancel()
                            state.hide(id);dragging=null;releasing=null
                            delay(180);offsets.remove(id)
                        }
                    }else returnHome()
                }
            }){change,amount->
            val id=dragging
            if(id!=null){
                raw+=amount;tracker.addPosition(change.uptimeMillis,change.position)
                val cap=40.dp.toPx();offsets[id]=if(raw*sign>0f)sign*(abs(raw)/screenPx*cap).coerceAtMost(cap)else raw;change.consume()
            }
        }
    },contentAlignment=align){
        state.records.filter{it.id in visible||(!it.active&&it.exitingVisible)}.forEach{record->key(record.id){
            val isFront=front?.id==record.id
            val depth=if(record.active)(active.lastIndex-active.indexOf(record)).coerceAtLeast(0)else 0
            val firstEntry=remember{!record.entered}
            val entry=remember{Animatable(if(firstEntry&&!disableAnimation)-100f*sign else 0f)}
            val exitOpacity by animateFloatAsState(if(record.active)1f else .5f,if(disableAnimation)snap()else tween(150,easing=CubicBezierEasing(.4f,0f,1f,1f)),label="toast exit opacity")
            val stackOpacity by animateFloatAsState(if(!record.active||depth<count)1f else 0f,if(disableAnimation)snap()else tween(300),label="toast visible stack")
            // Pinned source interpolation extends 10dp and .03 scale per live stack depth.
            val stackOffset by animateFloatAsState(10f*depth*sign,if(disableAnimation)snap()else tween(300),label="toast stack offset")
            val stackScale by animateFloatAsState(if(!record.active).97f else (1f-.03f*depth).coerceAtLeast(.01f),if(disableAnimation)snap()else tween(if(record.active)300 else 150),label="toast stack scale")
            val cover by animateFloatAsState(if(record.active&&!isFront&&dragging!=front?.id)1f else 0f,if(disableAnimation)snap()else tween(150),label="toast cover")
            val measuredHeight=with(density){frontHeight.toDp()}
            val behindHeight by animateDpAsState(measuredHeight,if(disableAnimation)snap()else SpanHeroTiming.physical(1200f,100f,3f,.05.dp),label="toast follows front height")
            val dy=offsets[record.id]?:0f
            val dragScale by animateFloatAsState(if(dragging==record.id&&!disableAnimation).995f else 1f,
                if(disableAnimation)snap()else spring(),label="toast held scale")
            val shape=RoundedCornerShape(24.dp)
            LaunchedEffect(record.active,disableAnimation){
                if(record.active){
                    if(firstEntry){record.entered=true;if(disableAnimation)entry.snapTo(0f)else entry.animateTo(0f,SpanHeroTiming.physical(900f,120f,3f,.1f))}
                }else{
                    if(disableAnimation)entry.snapTo(-100f*sign)else entry.animateTo(-100f*sign,tween(150,easing=CubicBezierEasing(.4f,0f,1f,1f)))
                }
            }
            Box(Modifier.align(align).fillMaxWidth()
                .then(if(!isFront&&record.active&&frontHeight>0)Modifier.height(behindHeight.coerceAtLeast(1.dp))else Modifier)
                .onSizeChanged{if(isFront&&record.active)frontHeight=it.height}
                .graphicsLayer{
                    alpha=stackOpacity*exitOpacity
                    translationY=(entry.value+stackOffset).dp.toPx()+dy
                    scaleX=stackScale*dragScale;scaleY=scaleX
                }.then(if(dark)Modifier else Modifier
                    // Native approximation of the pinned soft multi-radius overlay shadow:
                    // a wider low-alpha layer plus a closer controlled edge shadow.
                    .shadow(10.dp,shape,clip=false,ambientColor=Color.Black.copy(alpha=.18f),spotColor=Color.Black.copy(alpha=.18f))
                    .shadow(4.dp,shape,clip=false,ambientColor=Color.Black.copy(alpha=.45f),spotColor=Color.Black.copy(alpha=.45f)))
                .clip(shape).background(c.overlay)
                .then(if(dark)Modifier.border(1.dp,Color.White.copy(alpha=.20f),shape)else Modifier)
                .then(if(isFront&&record.active)Modifier.semantics{contentDescription=record.message.title;liveRegion=LiveRegionMode.Polite}else Modifier.clearAndSetSemantics{})){
                Row(Modifier.fillMaxWidth().padding(16.dp),horizontalArrangement=Arrangement.spacedBy(12.dp),verticalAlignment=Alignment.CenterVertically){
                    Column(Modifier.weight(1f)){
                        HeroText(record.message.title,color=titleTone(record.message.status),weight=FontWeight.Medium)
                        record.message.description?.let{SpanDescription(it)}
                    }
                    if(record.message.actionLabel!=null)SpanButton({record.message.onAction?.invoke(state,record.id)},size=SpanSize.Small,variant=if(record.message.status==SpanStatus.Danger)SpanVariant.Danger else SpanVariant.Tertiary){androidx.compose.material3.Text(record.message.actionLabel)}
                    if(record.message.dismissButton)SpanCloseButton({state.hide(record.id)},Modifier.semantics{contentDescription="Dismiss ${record.message.title}"})
                }
                if(!isFront&&record.active){
                    Box(Modifier.matchParentSize().background(c.overlay.copy(alpha=cover)))
                    Box(Modifier.align(Alignment.BottomCenter).fillMaxWidth().height(26.dp).background(c.overlay))
                }
            }
        }}
    }
}
