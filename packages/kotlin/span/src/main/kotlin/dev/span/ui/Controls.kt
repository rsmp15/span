package dev.span.ui

import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.*
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.AbsoluteAlignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.draw.scale
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.input.key.*
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.layout.positionInParent
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.semantics.*
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.LayoutDirection
import kotlin.math.abs
import kotlin.math.roundToInt
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.sp

@Composable fun SpanRadio(selected:Boolean,onClick:()->Unit,modifier:Modifier=Modifier,enabled:Boolean=true,invalid:Boolean=false,secondary:Boolean=false,label:String="Radio",disableAnimation:Boolean=false){
    Box(modifier.size(24.dp).semantics{contentDescription=label}.selectable(selected,enabled=enabled,role=Role.RadioButton,onClick=onClick),contentAlignment=Alignment.Center){
        SpanRadioVisual(selected,enabled,invalid,secondary,disableAnimation)
    }
}
@Composable private fun SpanRadioVisual(selected:Boolean,enabled:Boolean,invalid:Boolean,secondary:Boolean,disableAnimation:Boolean){
    val c=SpanTheme.colors
    val thumbScale by animateFloatAsState(if(selected||disableAnimation)1f else 1.5f,if(disableAnimation)snap()else tween(300,easing=SpanHeroTiming.EaseOut),label="radio thumb")
    Box(Modifier.size(24.dp).alpha(if(enabled)1f else .5f).then(if(!selected&&!invalid&&!secondary)Modifier.shadow(1.dp,CircleShape)else Modifier)
        .clip(CircleShape).background(if(selected){if(invalid)c.danger else c.accent}else if(invalid)Color.Transparent else if(secondary)c.default else c.surface)
        .then(if(invalid&&!selected)Modifier.border(1.dp,c.danger,CircleShape)else Modifier),contentAlignment=Alignment.Center){
        Box(Modifier.size(10.dp).scale(thumbScale).alpha(if(selected)1f else 0f).clip(CircleShape).background(c.accentForeground))
    }
}
data class SpanOption(val id:String,val label:String,val description:String?=null,val enabled:Boolean=true,val accessibilityLabel:String?=null)
@Composable fun SpanRadioGroup(options:List<SpanOption>,selected:String?,onSelected:(String)->Unit,modifier:Modifier=Modifier,enabled:Boolean=true,invalid:Boolean=false,disableAnimation:Boolean=false){
    Column(modifier.selectableGroup(),verticalArrangement=Arrangement.spacedBy(12.dp)){
        options.forEach{option->
            Row(Modifier.fillMaxWidth().semantics{option.accessibilityLabel?.let{contentDescription=it}}.selectable(selected==option.id,enabled=enabled&&option.enabled,role=Role.RadioButton,onClick={onSelected(option.id)}),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(12.dp)){
                Column(Modifier.weight(1f)){SpanText(option.label);option.description?.let{SpanDescription(it)}}
                SpanRadioVisual(selected==option.id,enabled&&option.enabled,invalid,false,disableAnimation)
            }
        }
    }
}
private val cssEase=CubicBezierEasing(.25f,.1f,.25f,1f)
@Composable fun SpanSwitch(checked:Boolean,onCheckedChange:(Boolean)->Unit,modifier:Modifier=Modifier,enabled:Boolean=true,label:String="Switch",thumbContent:@Composable (() -> Unit)?=null){
    val c=SpanTheme.colors
    val interaction=remember{MutableInteractionSource()}
    val pressed by interaction.collectIsPressedAsState()
    val rootScale by animateFloatAsState(if(enabled&&pressed).96f else 1f,if(enabled)tween(150,easing=SpanHeroTiming.Default)else snap(),label="switch press scale")
    val rootColor by animateColorAsState(if(checked)c.accent else c.default,if(enabled)tween(175,easing=cssEase)else snap(),label="switch color")
    val thumbColor by animateColorAsState(if(checked)c.accentForeground else Color.White,if(enabled)tween(175,easing=cssEase)else snap(),label="switch knob color")
    val offset by animateDpAsState(if(checked)18.dp else 2.dp,if(enabled)SpanHeroTiming.physical(1600f,120f,2f,.05.dp)else snap(),label="switch thumb")
    Box(Modifier.scale(rootScale).alpha(if(enabled)1f else .5f).then(modifier).size(48.dp,24.dp).clip(CircleShape).background(rootColor)
        .semantics{contentDescription=label}.toggleable(checked,interactionSource=interaction,indication=null,enabled=enabled,role=Role.Switch,onValueChange=onCheckedChange)){
        Box(Modifier.offset(x=offset,y=2.dp).size(28.dp,20.dp).shadow(1.dp,CircleShape).clip(CircleShape).background(thumbColor),contentAlignment=Alignment.Center){thumbContent?.invoke()}
    }
}
/** Native Compose slider whose mapping uses the actual thumb centre / full track.
 * Material Slider's relative drag discarded part of the identical reference
 * gesture after touch slop. Absolute mapping keeps the visual and value endpoints
 * aligned. Native accessible range semantics, keyboard input and RTL remain exposed.
 */
@Composable fun SpanSlider(value:Float,onValueChange:(Float)->Unit,modifier:Modifier=Modifier,range:ClosedFloatingPointRange<Float> = 0f..100f,steps:Int=0,enabled:Boolean=true,onValueChangeFinished:(()->Unit)?=null){
    require(range.endInclusive>range.start && steps>=0)
    val c=SpanTheme.colors
    val rtl=LocalLayoutDirection.current==LayoutDirection.Rtl
    val safe=value.coerceIn(range)
    val current by rememberUpdatedState(safe)
    val callback by rememberUpdatedState(onValueChange)
    val finish by rememberUpdatedState(onValueChangeFinished)
    var dragged by remember{mutableStateOf(false)}
    val scale by animateFloatAsState(if(dragged&&enabled).9f else 1f,
        if(enabled)SpanHeroTiming.physical(200f,15f,.5f,.001f)else snap(),label="slider knob drag scale")
    val span=range.endInclusive-range.start
    val fraction=((safe-range.start)/span).coerceIn(0f,1f)
    fun snapValue(raw:Float):Float {
        val normalized=((raw-range.start)/span).coerceIn(0f,1f)
        val quantized=if(steps>0){val increments=steps+1; (normalized*increments).roundToInt().toFloat()/increments}else normalized
        return range.start+quantized*span
    }
    fun publish(raw:Float){val next=snapValue(raw);if(abs(next-current)>.0001f)callback(next)}
    val input=if(!enabled)Modifier else Modifier.pointerInput(range,steps,rtl){
        val thumb=28.dp.toPx().coerceAtMost(size.width.toFloat())
        fun update(x:Float){
            val physical=((x-thumb/2f)/(size.width-thumb).coerceAtLeast(1f)).coerceIn(0f,1f)
            publish(range.start+(if(rtl)1f-physical else physical)*span)
        }
        awaitEachGesture{
            val down=awaitFirstDown(requireUnconsumed=false)
            var horizontal=false
            var cancelled=false
            try {
                while(true){
                    val event=awaitPointerEvent()
                    val change=event.changes.firstOrNull{it.id==down.id}?:break
                    if(!horizontal&&change.isConsumed){cancelled=true;break}
                    val dx=change.position.x-down.position.x;val dy=change.position.y-down.position.y
                    if(!horizontal){
                        if(abs(dy)>viewConfiguration.touchSlop&&abs(dy)>abs(dx)){cancelled=true;break}
                        if(abs(dx)>viewConfiguration.touchSlop){horizontal=true;dragged=true}
                    }
                    if(horizontal){update(change.position.x);change.consume()}
                    if(!change.pressed){
                        if(!cancelled){if(!horizontal){update(change.position.x);change.consume()};finish?.invoke()}
                        break
                    }
                }
            } finally {dragged=false}
        }
    }
    val keyboard=Modifier.onKeyEvent{event->
        if(!enabled||event.type!=KeyEventType.KeyDown)false else{
            val increment=if(steps>0)span/(steps+1)else span/20f
            val direction=when(event.key){Key.DirectionLeft->if(rtl)1 else -1;Key.DirectionRight->if(rtl)-1 else 1;Key.DirectionUp->1;Key.DirectionDown->-1;else->0}
            if(direction==0)false else{publish(current+increment*direction);finish?.invoke();true}
        }
    }
    BoxWithConstraints(modifier.fillMaxWidth().height(20.dp).alpha(if(enabled)1f else .5f).semantics{
        progressBarRangeInfo=ProgressBarRangeInfo(safe,range,steps)
        if(!enabled)disabled()else setProgress{target->
            val next=snapValue(target)
            if(abs(next-current)<=.0001f)false else{callback(next);finish?.invoke();true}
        }
    }.then(keyboard).focusable(enabled).then(input),contentAlignment=Alignment.CenterStart){
        val thumbWidth=minOf(maxWidth,28.dp)
        val physical=if(rtl)1f-fraction else fraction
        val thumbX=(maxWidth-thumbWidth)*physical
        val fillWidth=(maxWidth-thumbWidth)*fraction+thumbWidth/2
        val shape=RoundedCornerShape(12.dp)
        Box(Modifier.matchParentSize().clip(shape).background(c.default)){
            Box(Modifier.align(if(rtl)AbsoluteAlignment.CenterRight else AbsoluteAlignment.CenterLeft).width(fillWidth).fillMaxHeight().background(c.accent))
        }
        Box(Modifier.align(AbsoluteAlignment.CenterLeft).absoluteOffset(x=thumbX).size(thumbWidth,20.dp).semantics{contentDescription="Slider thumb"}.clip(shape).background(c.accent).padding(2.dp)){
            Box(Modifier.fillMaxSize().scale(scale).shadow(1.dp,shape).clip(shape).background(c.accentForeground))
        }
    }
}
@Composable fun SpanRangeSlider(value:ClosedFloatingPointRange<Float>,onValueChange:(ClosedFloatingPointRange<Float>)->Unit,modifier:Modifier=Modifier,range:ClosedFloatingPointRange<Float> = 0f..100f,steps:Int=0,enabled:Boolean=true){
    val c=SpanTheme.colors
    RangeSlider(value,onValueChange,modifier,enabled=enabled,valueRange=range,steps=steps,
        colors=SliderDefaults.colors(thumbColor=c.accent,activeTrackColor=c.accent,inactiveTrackColor=c.default))
}
enum class SpanSelectPresentation{Popover,Dialog,BottomSheet}
@OptIn(ExperimentalMaterial3Api::class)
@Composable fun SpanSelect(options:List<SpanOption>,selected:Set<String>,onSelected:(Set<String>)->Unit,
    modifier:Modifier=Modifier,multiple:Boolean=false,enabled:Boolean=true,placeholder:String="Select an option",presentation:SpanSelectPresentation=SpanSelectPresentation.Popover,
    accessibilityLabel:String?=null,onOpenChange:((Boolean)->Unit)?=null){
    var expanded by remember{mutableStateOf(false)}
    fun changeOpen(value:Boolean){expanded=value;onOpenChange?.invoke(value)}
    val c=SpanTheme.colors
    val density=LocalDensity.current
    var triggerWidth by remember{mutableStateOf(0.dp)}
    val choose:(String)->Unit={id->
        onSelected(if(multiple){if(id in selected)selected-id else selected+id}else setOf(id))
        if(!multiple)changeOpen(false)
    }
    val items:@Composable ()->Unit={
        Column {
            options.forEach{option->SpanPopupMenuItem(option,{choose(option.id)},selected=option.id in selected,selectItem=true)}
            if(multiple)SpanButton({changeOpen(false)},variant=SpanVariant.Secondary){Text("Done")}
        }
    }
    Box(modifier){
        Row(Modifier.fillMaxWidth().onSizeChanged{triggerWidth=with(density){it.width.toDp()}}.heightIn(min=48.dp).semantics{accessibilityLabel?.let{contentDescription=it}}.alpha(if(enabled)1f else .5f).clip(RoundedCornerShape(14.dp)).background(c.surface).border(1.dp,c.border,RoundedCornerShape(14.dp)).clickable(enabled=enabled,role=Role.Button){changeOpen(true)}.padding(horizontal=16.dp,vertical=12.dp),verticalAlignment=Alignment.CenterVertically){
            val label=options.filter{it.id in selected}.joinToString(", "){it.label}
            HeroText(label.ifEmpty{placeholder},Modifier.weight(1f),color=if(label.isEmpty())c.muted else c.foreground)
            val rotation by animateFloatAsState(if(expanded)-180f else 0f,if(enabled)SpanHeroTiming.physical(1000f,140f,4f,.1f)else snap(),label="select chevron")
            SpanHeroSvgPath("M4.455 8.205a1.125 1.125 0 0 1 1.59 0L12 14.16l5.955-5.955a1.125 1.125 0 1 1 1.59 1.59l-6.75 6.75a1.125 1.125 0 0 1-1.59 0l-6.75-6.75a1.125 1.125 0 0 1 0-1.59",24f,16.dp,Modifier.rotate(rotation),c.muted)
        }
        if(presentation==SpanSelectPresentation.Popover)SpanAnchoredPopup(expanded,{changeOpen(false)},width=triggerWidth.takeIf{it>0.dp},offset=8.dp,horizontalPadding=12.dp,verticalPadding=12.dp){items()}
    }
    if(presentation==SpanSelectPresentation.Dialog) SpanDialogSurface(expanded,{changeOpen(false)}){SpanText(placeholder,size=18,weight=FontWeight.Medium);items();SpanButton({changeOpen(false)},variant=SpanVariant.Ghost){Text("Close")}}
    if(expanded&&presentation==SpanSelectPresentation.BottomSheet) ModalBottomSheet(onDismissRequest={changeOpen(false)},containerColor=c.overlay){items()}
}
data class SpanTab(val id:String,val label:String,val accessibilityLabel:String?=null)
private data class TabMeasure(val x:Dp,val width:Dp,val height:Dp)
@Composable fun SpanTabs(tabs:List<SpanTab>,selected:String,onSelected:(String)->Unit,modifier:Modifier=Modifier,secondary:Boolean=false,content:@Composable (String)->Unit={}){
    val c=SpanTheme.colors
    val density=LocalDensity.current
    val measurements=remember{mutableStateMapOf<String,TabMeasure>()}
    val shape=if(secondary)RoundedCornerShape(0.dp)else RoundedCornerShape(24.dp)
    Column(modifier,verticalArrangement=Arrangement.spacedBy(8.dp)){
        Box(Modifier.horizontalScroll(rememberScrollState()).clip(shape).background(if(secondary)Color.Transparent else c.fill).padding(if(secondary)0.dp else 3.dp)){
            val measure=measurements[selected]
            if(measure!=null){
                val x by animateDpAsState(measure.x,SpanHeroTiming.physical(1200f,120f,1f,.05.dp),label="tab indicator x")
                val width by animateDpAsState(measure.width,SpanHeroTiming.physical(1200f,120f,1f,.05.dp),label="tab indicator width")
                val height by animateDpAsState(measure.height,SpanHeroTiming.physical(1200f,120f,1f,.05.dp),label="tab indicator height")
                // physical left-origin x from measured trigger bounds, including RTL layouts.
                Box(Modifier.align(if(secondary)AbsoluteAlignment.BottomLeft else AbsoluteAlignment.TopLeft).absoluteOffset(x=x)
                    .width(width.coerceAtLeast(0.dp)).height(if(secondary)2.dp else height.coerceAtLeast(0.dp)).clip(shape)
                    .background(if(secondary)c.accent else c.segment))
            }
            Row(Modifier.selectableGroup(),horizontalArrangement=Arrangement.spacedBy(4.dp),verticalAlignment=Alignment.CenterVertically){
                tabs.forEachIndexed{i,tab->
                    Box(Modifier.onGloballyPositioned{coordinates->
                        val next=with(density){TabMeasure(coordinates.positionInParent().x.toDp(),coordinates.size.width.toDp(),coordinates.size.height.toDp())}
                        if(measurements[tab.id]!=next)measurements[tab.id]=next
                    }.clip(shape).semantics{tab.accessibilityLabel?.let{contentDescription=it}}
                        .selectable(selected==tab.id,role=Role.Tab,onClick={onSelected(tab.id)}).padding(horizontal=12.dp,vertical=6.dp),contentAlignment=Alignment.Center){
                        HeroText(tab.label,color=if(selected==tab.id)c.foreground else c.muted,weight=FontWeight.Medium)
                    }
                    if(secondary&&i<tabs.lastIndex){
                        val opacity by animateFloatAsState(if(selected==tab.id||selected==tabs[i+1].id)0f else 1f,tween(200,easing=SpanHeroTiming.Default),label="tab separator")
                        Box(Modifier.width(1.dp).height(22.dp).alpha(opacity).background(c.separator))
                    }
                }
            }
        }
        content(selected)
    }
}
@Composable fun SpanControlField(label:String,description:String?=null,modifier:Modifier=Modifier,control:@Composable ()->Unit){
    Row(modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(12.dp)){
        Column(Modifier.weight(1f)){SpanLabel(label); description?.let{SpanDescription(it)}}
        control()
    }
}
