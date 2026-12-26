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
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation
    val interaction=remember{MutableInteractionSource()};val pressed by interaction.collectIsPressedAsState()
    val scale by animateFloatAsState(if(pressed&&!no).985f else 1f,if(no)snap()else MotionPhysics.press(),label="card press")
    val outline by animateColorAsState(if(selected)c.primary else c.borderStrong.copy(alpha=.45f),if(no)snap()else tween(200,easing=MotionPhysics.easeOut),label="card outline")
    MotionPanel(Modifier.scale(scale).then(modifier).then(if(onClick!=null)Modifier.clickable(interactionSource=interaction,indication=null,role=Role.Button,onClick=onClick)else Modifier)
        .semantics{stateDescription=if(selected)"Selected"else"Not selected"}.border(if(selected)2.dp else 1.dp,outline,RoundedCornerShape(16.dp))){
        MotionText(title,size=18);MotionText(description,color=c.muted);content()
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
@Composable fun MotionSwipeDeck(cards:List<String>,onSwipe:(String,Boolean)->Unit,modifier:Modifier=Modifier){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation;val density=LocalDensity.current
    val top=cards.firstOrNull();val scope=rememberCoroutineScope();val callback by rememberUpdatedState(onSwipe)
    var dx by remember(top){mutableFloatStateOf(0f)};var dy by remember(top){mutableFloatStateOf(0f)}
    var grip by remember(top){mutableFloatStateOf(1f)};var opacity by remember(top){mutableFloatStateOf(1f)}
    var busy by remember(top){mutableStateOf(false)}
    val tracker=remember(top){VelocityTracker()}
    val threshold=with(density){110.dp.toPx()};val fling=with(density){600.dp.toPx()};val minimumDrift=with(density){30.dp.toPx()}
    val verticalCap=with(density){90.dp.toPx()};val pxPerDp=density.density
    BoxWithConstraints(modifier.fillMaxWidth()){
        val cardWidth=minOf(maxWidth*.86f,280.dp);val cardHeight=cardWidth*4f/3f
        val widthPx=with(density){cardWidth.toPx()}
        Box(Modifier.fillMaxWidth().height(cardHeight+24.dp),contentAlignment=Alignment.TopCenter){
            cards.take(3).asReversed().forEachIndexed{i,item->key(item){
                val index=cards.take(3).lastIndex-i;val front=index==0
                val shape=RoundedCornerShape(16.dp)
                Box(Modifier.size(cardWidth,cardHeight).offset(y=(index*12).dp).graphicsLayer{
                    transformOrigin=TransformOrigin(.5f,0f)
                    if(front){
                        translationX=dx;translationY=dy
                        rotationZ=(dx/pxPerDp*.07f).coerceIn(-20f,20f)*grip
                        alpha=opacity
                    }else{scaleX=1f-index*.05f;scaleY=1f-index*.05f}
                }.clip(shape).background(c.surface).border(1.dp,c.borderStrong,shape)
                    .then(if(front)Modifier.pointerInput(top,widthPx,no){
                        detectHorizontalDragGestures(onDragStart={at->
                            if(!busy){tracker.resetTracking();grip=if(at.y<size.height/2)1f else -1f}
                        },onDragCancel={if(!busy)scope.launch{val startX=dx;val startY=dy;animate(0f,1f,animationSpec=if(no)snap()else MotionPhysics.physical(320f,16f,.8f)){p,_->dx=startX*(1f-p);dy=startY*(1f-p)}}},
                            onDragEnd={
                                if(!busy){
                                    val vx=tracker.calculateVelocity().x
                                    val dismiss=abs(dx)>threshold||(abs(vx)>fling&&abs(dx)>minimumDrift&&sign(vx)==sign(dx))
                                    val right=if(abs(dx)>minimumDrift)dx>0 else vx>0
                                    val fromX=dx;val fromY=dy
                                    busy=true
                                    scope.launch{
                                        if(dismiss){
                                            val target=(if(right)1f else -1f)*widthPx*1.8f
                                            if(no){dx=target;opacity=0f}else{
                                                val fade=launch{delay(140);animate(1f,0f,animationSpec=tween(160,easing=MotionPhysics.easeOut)){p,_->opacity=p}}
                                                animate(fromX,target,initialVelocity=vx,animationSpec=MotionPhysics.physical(180f,30f,.6f)){p,_->dx=p}
                                                fade.join()
                                            }
                                            callback(item,right)
                                        }else animate(0f,1f,animationSpec=if(no)snap()else MotionPhysics.physical(320f,16f,.8f)){p,_->dx=fromX*(1f-p);dy=fromY*(1f-p)}
                                        dx=0f;dy=0f;opacity=1f;busy=false
                                    }
                                }
                            }){change,amount->
                            if(!busy){dx+=amount;dy=(dy+(change.position.y-change.previousPosition.y)*.45f).coerceIn(-verticalCap,verticalCap);tracker.addPosition(change.uptimeMillis,change.position);change.consume()}
                        }
                    }else Modifier),contentAlignment=Alignment.Center){
                    Column(horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(8.dp)){
                        MotionText(item,size=22);if(front)MotionText("Swipe left or right",color=c.muted,size=12)
                    }
                }
            }}
        }
    }
}
@Composable fun MotionSwipeableList(items:List<String>,onRemove:(String)->Unit,modifier:Modifier=Modifier,onAction:((String)->Unit)?=null){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation;val density=LocalDensity.current
    val scope=rememberCoroutineScope();val removeCallback by rememberUpdatedState(onRemove);val actionCallback by rememberUpdatedState(onAction)
    val actionWidth=with(density){84.dp.toPx()};val fullExtra=with(density){64.dp.toPx()};val fast=with(density){600.dp.toPx()};val reverse=with(density){300.dp.toPx()};val minDrift=with(density){14.dp.toPx()}
    Column(modifier.animateContentSize(if(no)snap()else tween(260,easing=MotionPhysics.easeOut)),verticalArrangement=Arrangement.spacedBy(6.dp)){
        items.forEach{item->key(item){
            var dx by remember{mutableFloatStateOf(0f)};var open by remember{mutableIntStateOf(0)}
            var busy by remember{mutableStateOf(false)}
            var from by remember{mutableFloatStateOf(0f)}
            var rowWidth by remember{mutableFloatStateOf(0f)}
            val tracker=remember{VelocityTracker()};val shape=RoundedCornerShape(10.dp)
            fun animateOffset(target:Float,velocity:Float=0f,commit:(()->Unit)?=null){
                if(busy)return
                busy=true
                scope.launch{
                    animate(dx,target,initialVelocity=velocity*.6f,animationSpec=if(no)snap()else if(commit!=null)tween(220,easing=MotionPhysics.easeOut)else MotionPhysics.physical(420f,38f,.9f)){p,_->dx=p}
                    commit?.invoke();if(commit!=null)dx=0f
                    busy=false
                }
            }
            Box(Modifier.fillMaxWidth().height(54.dp).clip(shape).background(if(dx>0)c.primary else c.destructive)){
                if(dx>=0f&&actionCallback!=null){
                    Box(Modifier.align(Alignment.CenterStart).width(84.dp).fillMaxHeight().then(if(open>0)Modifier.clickable(role=Role.Button){open=0;animateOffset(0f,commit={actionCallback?.invoke(item)})}else Modifier.clearAndSetSemantics{}),contentAlignment=Alignment.Center){MotionText("Action",color=Color.White)}
                }else{
                    Box(Modifier.align(Alignment.CenterEnd).width(84.dp).fillMaxHeight().then(if(open<0)Modifier.clickable(role=Role.Button){open=0;animateOffset(-rowWidth,commit={removeCallback(item)})}else Modifier.clearAndSetSemantics{}),contentAlignment=Alignment.Center){MotionText("Delete",color=Color.White)}
                }
                Row(Modifier.fillMaxSize().graphicsLayer{translationX=dx}.clip(shape).background(c.surface).border(1.dp,c.border,shape)
                    .pointerInput(item,no){
                        detectHorizontalDragGestures(onDragStart={if(!busy){from=dx;rowWidth=size.width.toFloat();tracker.resetTracking()}},
                            onDragCancel={animateOffset(open*actionWidth)},onDragEnd={
                                if(!busy){
                                    val velocity=tracker.calculateVelocity().x
                                    val delta=dx-from
                                    val commitAt=max(actionWidth+fullExtra,rowWidth*.55f)
                                    val direction=if(dx<0f)-1 else 1
                                    if(abs(dx)>=commitAt&&(direction<0||actionCallback!=null)){
                                        open=0;animateOffset(direction*rowWidth,velocity){if(direction<0)removeCallback(item)else actionCallback?.invoke(item)}
                                    }else{
                                        val newOpen=if(open==0){
                                            if((abs(dx)>=actionWidth*.4f||(abs(velocity)>fast&&abs(delta)>minDrift))&&(direction<0||actionCallback!=null))direction else 0
                                        }else if(abs(dx)<actionWidth*.6f||(abs(velocity)>reverse&&sign(velocity)!=open.toFloat()))0 else open
                                        open=newOpen;animateOffset(open*actionWidth,velocity)
                                    }
                                }
                            }){change,amount->
                            if(!busy){dx=(dx+amount).coerceIn(-size.width.toFloat(),if(actionCallback!=null)size.width.toFloat() else 0f);tracker.addPosition(change.uptimeMillis,change.position);change.consume()}
                        }
                    }.padding(horizontal=12.dp),verticalAlignment=Alignment.CenterVertically){
                    MotionText(item,Modifier.weight(1f));MotionText("‹ Swipe",color=c.muted,size=11)
                }
            }
        }}
    }
}
@Composable fun MotionSortableStack(items:List<String>,onReorder:(List<String>)->Unit,modifier:Modifier=Modifier){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation;val density=LocalDensity.current
    val callback by rememberUpdatedState(onReorder)
    var working by remember{mutableStateOf(items)}
    var dragging by remember{mutableStateOf<String?>(null)}
    var startTop by remember{mutableFloatStateOf(0f)};var dragY by remember{mutableFloatStateOf(0f)}
    val step=with(density){55.dp.toPx()};val rubber=with(density){24.dp.toPx()}
    LaunchedEffect(items){if(dragging==null)working=items}
    val base=LocalViewConfiguration.current
    val shortHold=remember(base){object:ViewConfiguration by base{override val longPressTimeoutMillis:Long=220L}}
    fun begin(item:String){
        if(dragging!=null)return
        val index=working.indexOf(item);if(index<0)return
        dragging=item;startTop=index*step;dragY=0f
    }
    fun move(item:String,amount:Float){
        if(dragging!=item)return
        dragY=(dragY+amount).coerceIn(-startTop-rubber,(working.lastIndex*step)-startTop+rubber)
        val target=((startTop+dragY)/step).roundToInt().coerceIn(working.indices)
        val from=working.indexOf(item)
        if(from>=0&&target!=from)working=working.toMutableList().also{it.add(target,it.removeAt(from))}
    }
    fun finish(item:String,commit:Boolean){
        if(dragging!=item)return
        if(commit)callback(working)else working=items
        dragging=null;dragY=0f
    }
    CompositionLocalProvider(LocalViewConfiguration provides shortHold){
        Box(modifier.fillMaxWidth().height(if(working.isEmpty())0.dp else (working.size*55-5).dp)){
            working.forEachIndexed{i,item->key(item){
                val active=dragging==item
                val animatedY by animateDpAsState((i*55).dp,if(no)snap()else tween(220,easing=MotionPhysics.easeOut),label="sortable slot")
                val lift by animateFloatAsState(if(active&&!no)1.03f else 1f,if(no)snap()else MotionPhysics.press(),label="sortable lift")
                Row(Modifier.fillMaxWidth().height(50.dp).zIndex(if(active)2f else 0f)
                    .offset{IntOffset(0,if(active)(startTop+dragY).roundToInt()else animatedY.toPx().roundToInt())}
                    .scale(lift).shadow(if(active)6.dp else 0.dp,RoundedCornerShape(10.dp)).clip(RoundedCornerShape(10.dp)).background(c.surface).border(1.dp,c.borderStrong.copy(alpha=.4f),RoundedCornerShape(10.dp))
                    .pointerInput(item,step){
                        detectDragGesturesAfterLongPress(onDragStart={begin(item)},onDragEnd={finish(item,true)},onDragCancel={finish(item,false)}){change,amount->move(item,amount.y);change.consume()}
                    }.padding(horizontal=12.dp),verticalAlignment=Alignment.CenterVertically){
                    MotionText(item,Modifier.weight(1f))
                    Box(Modifier.width(38.dp).fillMaxHeight().semantics{contentDescription="Reorder $item"}
                        .pointerInput(item,step){detectVerticalDragGestures(onDragStart={begin(item)},onDragEnd={finish(item,true)},onDragCancel={finish(item,false)}){change,amount->move(item,amount);change.consume()}},contentAlignment=Alignment.Center){MotionText("☰")}
                }
            }}
        }
    }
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
