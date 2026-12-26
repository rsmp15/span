package dev.span.ui.motion

import androidx.compose.animation.*
import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.gestures.detectDragGesturesAfterLongPress
import androidx.compose.foundation.gestures.detectVerticalDragGestures
import androidx.compose.foundation.gestures.detectTransformGestures
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.*
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.input.pointer.util.VelocityTracker
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalViewConfiguration
import androidx.compose.ui.platform.ViewConfiguration
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.zIndex
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.window.Dialog
import kotlinx.coroutines.delay
import kotlinx.coroutines.Job
import kotlinx.coroutines.launch
import kotlin.math.*

@Composable fun MotionAlert(open:Boolean,onChange:(Boolean)->Unit,title:String,description:String,modifier:Modifier=Modifier,status:String="info"){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation
    val tone=when(status){"success"->c.success;"warning"->c.warning;"danger"->c.destructive;else->c.primary}
    AnimatedVisibility(open,modifier,enter=fadeIn(tween(if(no)0 else 180))+expandVertically(tween(if(no)0 else 200))+slideInVertically{if(no)0 else -6},exit=fadeOut(tween(if(no)0 else 120))+shrinkVertically(tween(if(no)0 else 220))){
        Row(Modifier.fillMaxWidth().background(tone.copy(alpha=.09f),RoundedCornerShape(12.dp)).padding(12.dp),horizontalArrangement=Arrangement.spacedBy(8.dp),verticalAlignment=Alignment.CenterVertically){
            MotionText(if(status=="success")"✓" else "!",color=tone,size=20);Column(Modifier.weight(1f)){MotionText(title,color=tone,size=16);MotionText(description,color=c.muted)};MotionButton("×",{onChange(false)},variant=MotionVariant.Ghost,size=32)
        }
    }
}
@Composable fun MotionCard(title:String,description:String,modifier:Modifier=Modifier,selected:Boolean=false,onClick:(()->Unit)?=null,content:@Composable ColumnScope.()->Unit={}){
    MotionCardSurface(modifier,selected,onClick,role=Role.Button){
        Column(verticalArrangement=Arrangement.spacedBy(8.dp)){
            MotionText(title,size=16);MotionText(description,color=MotionTheme.colors.muted);content()
        }
    }
}
/** Duration-targeted underdamped easing approximation for the beUI duration spring.
 * Compose physical spring termination differs from Reanimated duration springs;
 * actual recordings are required for exact comparison. */
private fun beuiDurationSpring(ratio:Float)=Easing{t->
    if(t<=0f)0f else if(t>=1f)1f else{
        fun response(x:Float):Float{
            val w=11f;val q=sqrt(1f-ratio*ratio);val a=w*q*x
            return 1f-exp(-ratio*w*x)*(cos(a)+ratio/q*sin(a))
        }
        response(t)/response(1f)
    }
}
data class MotionAccordionEntry(val id:String,val title:String,val enabled:Boolean=true,val content:@Composable ()->Unit)
@Composable fun MotionBouncyAccordionGroup(entries:List<MotionAccordionEntry>,selected:String?,onSelected:(String?)->Unit,
    modifier:Modifier=Modifier,collapsible:Boolean=true){
    val activeIndex=entries.indexOfFirst{it.id==selected}
    Column(modifier.fillMaxWidth()){
        entries.forEachIndexed{index,item->key(item.id){
            val open=item.id==selected
            val previousOpen=activeIndex==index-1
            val nextOpen=activeIndex==index+1
            MotionBouncyRow(item.title,open,{
                val next=if(open){if(collapsible)null else item.id}else item.id
                if(next!=selected)onSelected(next)
            },Modifier.fillMaxWidth(),startsGroup=open||index==0||previousOpen,
                endsGroup=open||index==entries.lastIndex||nextOpen,
                separated=index>0&&(open||previousOpen),enabled=item.enabled,content=item.content)
        }}
    }
}
@Composable fun MotionBouncyAccordion(title:String,expanded:Boolean,onChange:(Boolean)->Unit,modifier:Modifier=Modifier,content:@Composable ()->Unit){
    MotionBouncyRow(title,expanded,{onChange(!expanded)},modifier,startsGroup=true,endsGroup=true,separated=false,enabled=true,content=content)
}
@Composable private fun MotionBouncyRow(title:String,expanded:Boolean,onToggle:()->Unit,modifier:Modifier,startsGroup:Boolean,endsGroup:Boolean,separated:Boolean,enabled:Boolean,content:@Composable ()->Unit){
    val no=MotionTheme.disableAnimation;val c=MotionTheme.colors
    val interaction=remember{MutableInteractionSource()};val pressed by interaction.collectIsPressedAsState()
    val rotation by animateFloatAsState(if(expanded)180f else 0f,if(no)snap()else tween(420,easing=beuiDurationSpring(.72f)),label="accordion chevron")
    val highlight by animateFloatAsState(if(pressed).05f else 0f,if(no)snap()else tween(if(pressed)80 else 220,easing=MotionPhysics.easeOut),label="accordion press highlight")
    val gap by animateDpAsState(if(separated)12.dp else 0.dp,if(no)snap()else tween(550,easing=beuiDurationSpring(.62f)),label="accordion group gap")
    val top by animateDpAsState(if(startsGroup)28.dp else 0.dp,if(no)snap()else tween(550,easing=beuiDurationSpring(.62f)),label="accordion group top radius")
    val bottom by animateDpAsState(if(endsGroup)28.dp else 0.dp,if(no)snap()else tween(550,easing=beuiDurationSpring(.62f)),label="accordion group bottom radius")
    val shape=RoundedCornerShape(topStart=top.coerceAtLeast(0.dp),topEnd=top.coerceAtLeast(0.dp),bottomStart=bottom.coerceAtLeast(0.dp),bottomEnd=bottom.coerceAtLeast(0.dp))
    Column(modifier.fillMaxWidth().padding(top=gap.coerceAtLeast(0.dp)).alpha(if(enabled)1f else .5f).clip(shape).background(c.surface)){
        Row(Modifier.fillMaxWidth().heightIn(min=54.dp).background(c.foreground.copy(alpha=highlight))
            .clickable(interactionSource=interaction,indication=null,enabled=enabled,role=Role.Button,onClick=onToggle)
            .semantics{stateDescription=if(expanded)"Expanded"else"Collapsed"}.padding(horizontal=20.dp,vertical=12.dp),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(16.dp)){
            Text(title,Modifier.weight(1f),color=c.foreground,fontSize=15.sp,fontWeight=FontWeight.Medium,lineHeight=20.sp)
            Box(Modifier.size(24.dp).rotate(rotation),contentAlignment=Alignment.Center){
                Canvas(Modifier.size(16.dp)){
                    val unit=size.width/24f
                    drawLine(c.muted,Offset(6f*unit,9f*unit),Offset(12f*unit,15f*unit),strokeWidth=2f*unit,cap=StrokeCap.Round)
                    drawLine(c.muted,Offset(12f*unit,15f*unit),Offset(18f*unit,9f*unit),strokeWidth=2f*unit,cap=StrokeCap.Round)
                }
            }
        }
        AnimatedVisibility(expanded,enter=expandVertically(if(no)snap()else tween(580,easing=beuiDurationSpring(.68f)))+fadeIn(tween(if(no)0 else 180,easing=MotionPhysics.easeOut)),
            exit=shrinkVertically(if(no)snap()else tween(520,easing=beuiDurationSpring(.55f)))+fadeOut(tween(if(no)0 else 180,easing=MotionPhysics.easeOut))){
            Box(Modifier.fillMaxWidth().padding(start=20.dp,end=20.dp,bottom=20.dp)){content()}
        }
    }
}
@Composable fun MotionExpandableControl(label:String,expanded:Boolean,onChange:(Boolean)->Unit,modifier:Modifier=Modifier,content:@Composable RowScope.()->Unit){
    val no=MotionTheme.disableAnimation
    Row(modifier.clip(CircleShape).background(MotionTheme.colors.surface).animateContentSize(if(no)snap()else MotionPhysics.layout()),verticalAlignment=Alignment.CenterVertically){MotionButton(if(expanded)"×" else label,{onChange(!expanded)},variant=MotionVariant.Ghost);AnimatedVisibility(expanded){Row(horizontalArrangement=Arrangement.spacedBy(4.dp),content=content)}}
}
@Composable fun MotionExpandableButton(label:String,expanded:Boolean,onChange:(Boolean)->Unit,content:@Composable RowScope.()->Unit)=MotionExpandableControl(label,expanded,onChange,content=content)
@Composable fun MotionExpandableChip(label:String,expanded:Boolean,onChange:(Boolean)->Unit,content:@Composable RowScope.()->Unit)=MotionExpandableControl(label,expanded,onChange,content=content)
@OptIn(ExperimentalMaterial3Api::class)
@Composable fun MotionBottomSheet(open:Boolean,onDismiss:()->Unit,title:String,content:@Composable ColumnScope.()->Unit){
    if(open)ModalBottomSheet(onDismissRequest=onDismiss,containerColor=MotionTheme.colors.background,shape=RoundedCornerShape(topStart=22.dp,topEnd=22.dp)){Column(Modifier.fillMaxWidth().padding(16.dp),verticalArrangement=Arrangement.spacedBy(8.dp)){MotionText(title,size=18);content()}}
}
@Composable fun MotionMorphingModal(open:Boolean,onChange:(Boolean)->Unit,label:String,content:@Composable ColumnScope.()->Unit){
    MotionButton(label,{onChange(true)})
    if(open)Dialog(onDismissRequest={onChange(false)}){MotionPanel(Modifier.animateContentSize()){MotionText(label,size=20);content();MotionButton("Close",{onChange(false)},variant=MotionVariant.Outline)}}
}
@Composable fun MotionMenu(options:List<MotionOption>,onSelect:(String)->Unit,modifier:Modifier=Modifier,label:String="Actions"){
    var open by remember{mutableStateOf(false)}
    Box(modifier){MotionButton(label,{open=true},variant=MotionVariant.Outline);DropdownMenu(open,{open=false},containerColor=MotionTheme.colors.surface){options.forEach{option->DropdownMenuItem(text={MotionText(option.label)},enabled=!option.disabled,onClick={onSelect(option.value);open=false})}}}
}
@Composable fun MotionAvatarGroup(members:List<String>,modifier:Modifier=Modifier,max:Int=4,size:Int=36,onMember:((String)->Unit)?=null){
    val c=MotionTheme.colors;var selected by remember{mutableStateOf<String?>(null)};var open by remember{mutableStateOf(false)}
    LaunchedEffect(selected){if(selected!=null){delay(1300);selected=null}}
    Column(modifier){selected?.let{MotionText(it)};Row(horizontalArrangement=Arrangement.spacedBy((-8).dp),verticalAlignment=Alignment.CenterVertically){members.take(max).forEach{name->val lift by animateDpAsState(if(selected==name)(-8).dp else 0.dp,MotionPhysics.swap(),label="avatar lift");Box(Modifier.offset(y=lift).size(size.dp).clip(CircleShape).background(c.primary.copy(alpha=.18f)).border(2.dp,c.background,CircleShape).clickable{selected=name;onMember?.invoke(name)}.semantics{contentDescription=name},contentAlignment=Alignment.Center){MotionText(name.split(" ").mapNotNull{it.firstOrNull()}.joinToString("").take(2))}}
        if(members.size>max)Box(Modifier.size(size.dp).clip(CircleShape).background(c.surface).clickable{open=true},contentAlignment=Alignment.Center){MotionText("+${members.size-max}")}}
    }
    MotionBottomSheet(open,{open=false},"Members"){members.forEach{name->MotionButton(name,{onMember?.invoke(name);open=false},variant=MotionVariant.Ghost)}}
}
@Composable fun MotionImageViewer(open:Boolean,onDismiss:()->Unit,images:List<@Composable ()->Unit>,initial:Int=0){
    if(!open||images.isEmpty())return
    var index by remember{mutableIntStateOf(initial.coerceIn(images.indices))};var zoom by remember{mutableFloatStateOf(1f)};var panX by remember{mutableFloatStateOf(0f)};var panY by remember{mutableFloatStateOf(0f)}
    Dialog(onDismissRequest=onDismiss){MotionPanel{Box(Modifier.fillMaxWidth().aspectRatio(1f).clip(RoundedCornerShape(12.dp)).pointerInput(index){detectTransformGestures{_,pan,z,_->zoom=(zoom*z).coerceIn(1f,4f);panX+=pan.x;panY+=pan.y}}){Box(Modifier.fillMaxSize().graphicsLayer{scaleX=zoom;scaleY=zoom;translationX=panX;translationY=panY}){images[index]()}}
        Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceBetween){MotionButton("Previous",{index=(index-1).coerceAtLeast(0);zoom=1f;panX=0f;panY=0f},enabled=index>0);MotionText("${index+1}/${images.size}");MotionButton("Next",{index=(index+1).coerceAtMost(images.lastIndex);zoom=1f;panX=0f;panY=0f},enabled=index<images.lastIndex)};MotionButton("Close",onDismiss)}}
}
// Convenient legacy string adapters. Rich slots and typed actions are in MotionGestureControls.kt.
@Composable fun MotionSwipeDeck(cards:List<String>,onSwipe:(String,Boolean)->Unit,modifier:Modifier=Modifier){
    MotionSwipeDeckItems(cards.map{MotionDeckItem(it,it)},{item,right->onSwipe(item.label,right)},modifier,controls=false,callerRemovesSwiped=true){
        Column(horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(8.dp)){
            MotionText(it.label,size=22);MotionText("Swipe left or right",color=MotionTheme.colors.muted,size=12)
        }
    }
}
@Composable fun MotionSwipeableList(items:List<String>,onRemove:(String)->Unit,modifier:Modifier=Modifier,onAction:((String)->Unit)?=null){
    MotionSwipeActionList(items.map{item->MotionSwipeRow(item,item,leftActions=if(onAction!=null)listOf(MotionSwipeAction("action","Action"))else emptyList(),
        rightActions=listOf(MotionSwipeAction("delete","Delete",MotionSwipeTone.Danger)))},{item,action,_->if(action.id=="delete")onRemove(item.id)else onAction?.invoke(item.id)},
        modifier,actionWidth=84.dp,gap=6.dp,compact=true)
}
@Composable fun MotionSortableStack(items:List<String>,onReorder:(List<String>)->Unit,modifier:Modifier=Modifier,showUndo:Boolean=false){
    MotionSortableStackItems(items.map{MotionSortItem(it,it)},{onReorder(it.map{entry->entry.label})},modifier,showUndo=showUndo)
}
@Composable fun MotionWheelPicker(options:List<String>,selected:String,onChange:(String)->Unit,modifier:Modifier=Modifier,visibleCount:Int=7,itemHeight:Int=36){
    val c=MotionTheme.colors;val center=options.indexOf(selected).coerceAtLeast(0);var accumulated by remember{mutableFloatStateOf(0f)}
    Column(modifier.pointerInput(options,selected){detectVerticalDragGestures(onDragEnd={accumulated=0f}){change,amount->accumulated+=amount;if(kotlin.math.abs(accumulated)>itemHeight.dp.toPx()){val next=(center+if(accumulated<0)1 else -1).coerceIn(options.indices);onChange(options[next]);accumulated=0f};change.consume()}},horizontalAlignment=Alignment.CenterHorizontally){
        repeat(visibleCount){i->val index=center+i-visibleCount/2;Box(Modifier.fillMaxWidth().height(itemHeight.dp).background(if(i==visibleCount/2)c.surface else Color.Transparent,RoundedCornerShape(8.dp)).clickable(enabled=index in options.indices){onChange(options[index])},contentAlignment=Alignment.Center){if(index in options.indices)MotionText(options[index],color=if(i==visibleCount/2)c.foreground else c.muted)}}
    }
}
@Composable fun MotionDateWheelPicker(year:Int,month:Int,day:Int,onChange:(Int,Int,Int)->Unit,modifier:Modifier=Modifier,minYear:Int=1900,maxYear:Int=2100){
    fun days(y:Int,m:Int)=java.util.GregorianCalendar(y,m-1,1).getActualMaximum(java.util.Calendar.DAY_OF_MONTH)
    Row(modifier){MotionWheelPicker((1..12).map{it.toString()},month.toString(),{val m=it.toInt();onChange(year,m,day.coerceAtMost(days(year,m)))},Modifier.weight(1f))
        MotionWheelPicker((1..days(year,month)).map{it.toString()},day.toString(),{onChange(year,month,it.toInt())},Modifier.weight(1f));MotionWheelPicker((minYear..maxYear).map{it.toString()},year.toString(),{val y=it.toInt();onChange(y,month,day.coerceAtMost(days(y,month)))},Modifier.weight(1f))}
}
