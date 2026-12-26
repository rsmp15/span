package dev.span.ui.motion

import androidx.compose.animation.*
import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.gestures.awaitLongPressOrCancellation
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
import androidx.compose.ui.geometry.CornerRadius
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
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.semantics.CustomAccessibilityAction
import androidx.compose.ui.semantics.customActions
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.disabled
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.PlatformTextStyle
import androidx.compose.ui.unit.Dp

/**
 * Native Compose translations of public MIT beUI gesture components at
 * 2398ef944a08417486b57e2882cb7d887a8b1c3e. Android gesture ownership and
 * springs are native, not a replay or a claim of measured frame parity.
 */
@Composable private fun GestureText(text:String,size:Int=14,weight:FontWeight=FontWeight.Normal,color:Color=MotionTheme.colors.foreground,modifier:Modifier=Modifier){
    Text(text,modifier,color=color,style=TextStyle(fontSize=size.sp,lineHeight=(size+4).sp,fontWeight=weight,
        fontFamily=FontFamily.SansSerif,letterSpacing=0.sp,platformStyle=PlatformTextStyle(includeFontPadding=true)))
}
@Composable private fun GestureGlyph(kind:String,color:Color,size:Dp=20.dp){
    Canvas(Modifier.size(size)){
        val u=this.size.width/24f
        fun line(x1:Float,y1:Float,x2:Float,y2:Float)=drawLine(color,Offset(x1*u,y1*u),Offset(x2*u,y2*u),1.8f*u,StrokeCap.Round)
        when(kind){
            "Pass"->{line(6f,6f,18f,18f);line(18f,6f,6f,18f)}
            "Like"->{val p=Path().apply{moveTo(12*u,21*u);cubicTo(4*u,15*u,1*u,10*u,4*u,6*u);cubicTo(7*u,3*u,10*u,5*u,12*u,8*u);cubicTo(14*u,5*u,17*u,3*u,20*u,6*u);cubicTo(23*u,10*u,20*u,15*u,12*u,21*u);close()};drawPath(p,color,style=Stroke(1.8f*u,cap=StrokeCap.Round))}
            "Undo","Undo reorder"->{line(9f,4f,4f,9f);line(4f,9f,9f,14f);val p=Path().apply{moveTo(4*u,9*u);lineTo(15*u,9*u);cubicTo(23*u,9*u,23*u,20*u,14*u,20*u);lineTo(10*u,20*u)};drawPath(p,color,style=Stroke(1.8f*u,cap=StrokeCap.Round))}
            "Pin"->{line(9f,3f,15f,3f);line(15f,3f,16f,9f);line(16f,9f,19f,12f);line(19f,12f,19f,14f);line(19f,14f,5f,14f);line(5f,14f,5f,12f);line(5f,12f,8f,9f);line(8f,9f,9f,3f);line(12f,14f,12f,21f)}
            "Archive"->{drawRect(color,Offset(3*u,5*u),androidx.compose.ui.geometry.Size(18*u,4*u),style=Stroke(1.8f*u));line(5f,9f,5f,20f);line(5f,20f,19f,20f);line(19f,20f,19f,9f);line(10f,13f,14f,13f)}
            "Delete"->{line(4f,6f,20f,6f);line(9f,6f,9f,3f);line(9f,3f,15f,3f);line(15f,3f,15f,6f);line(6f,6f,7f,20f);line(7f,20f,17f,20f);line(17f,20f,18f,6f);line(10f,10f,10f,16f);line(14f,10f,14f,16f)}
            "Grip"->{for(x in listOf(9f,15f))for(y in listOf(5f,12f,19f))drawCircle(color,1.4f*u,Offset(x*u,y*u))}
            else->{line(5f,12f,19f,12f);line(13f,6f,19f,12f);line(13f,18f,19f,12f)}
        }
    }
}
@Composable fun MotionCardSurface(modifier:Modifier=Modifier,selected:Boolean=false,onClick:(()->Unit)?=null,
    compact:Boolean=false,muted:Boolean=false,accessibilityLabel:String?=null,role:Role=Role.Checkbox,content:@Composable ColumnScope.()->Unit){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation;val interaction=remember{MutableInteractionSource()};val pressed by interaction.collectIsPressedAsState()
    val scale by animateFloatAsState(if(pressed&&!no).985f else 1f,if(no)snap()else MotionPhysics.press(),label="surface press")
    val ring by animateFloatAsState(if(selected)1f else 0f,if(no)snap()else tween(200,easing=MotionPhysics.easeOut),label="surface selected")
    val shape=RoundedCornerShape(16.dp);val pad=(if(compact)16.dp else 24.dp)+1.dp
    Box(modifier.fillMaxWidth().scale(scale).alpha(if(pressed&&no).85f else 1f)
        .then(if(onClick==null)Modifier else if(role==Role.Checkbox)Modifier.toggleable(value=selected,interactionSource=interaction,indication=null,role=role,onValueChange={onClick()})else Modifier.clickable(interactionSource=interaction,indication=null,role=role,onClick=onClick))
        .semantics{if(accessibilityLabel!=null)contentDescription=accessibilityLabel;stateDescription=if(selected)"Selected"else"Not selected";this.selected=selected}
        .drawWithContent{
            drawContent()
            // Pinned beUI Card ring is 2dp, one point over the border and one
            // point outside it; draw a centered stroke with outer radius17dp.
            // The root itself is not clipped; only its inner surface is.
            if(ring>.001f)drawRoundRect(c.primary.copy(alpha=ring.coerceIn(0f,1f)),
                topLeft=Offset.Zero,size=size,cornerRadius=CornerRadius(16.dp.toPx()),style=Stroke(2.dp.toPx()))
        }){
        Column(Modifier.fillMaxWidth().clip(shape).background(if(muted)c.surface else c.background)
            .border(1.dp,if(muted)Color.Transparent else c.border,shape).padding(pad),
            verticalArrangement=Arrangement.spacedBy(if(compact)16.dp else 24.dp),content=content)
    }
}

data class MotionDeckItem(val id:String,val label:String)
@Composable fun MotionSwipeDeckItems(items:List<MotionDeckItem>,onSwipe:(MotionDeckItem,Boolean)->Unit,
    modifier:Modifier=Modifier,onUndo:((MotionDeckItem,Boolean)->Unit)?=null,visible:Int=3,controls:Boolean=true,
    callerRemovesSwiped:Boolean=false,renderCard:@Composable BoxScope.(MotionDeckItem)->Unit){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation;val density=LocalDensity.current
    val scope=rememberCoroutineScope();val callback by rememberUpdatedState(onSwipe);val undoCallback by rememberUpdatedState(onUndo)
    var decisions by remember{mutableStateOf(listOf<Pair<String,Boolean>>())}
    LaunchedEffect(items){decisions=decisions.filter{d->items.any{it.id==d.first}}}
    val remaining=if(callerRemovesSwiped)items else items.filter{item->decisions.none{it.first==item.id}}
    val top=remaining.firstOrNull();var dx by remember{mutableFloatStateOf(0f)};var dy by remember{mutableFloatStateOf(0f)}
    var grip by remember{mutableFloatStateOf(1f)};var opacity by remember{mutableFloatStateOf(1f)};var busy by remember{mutableStateOf(false)}
    val tracker=remember{VelocityTracker()};val threshold=with(density){110.dp.toPx()};val fling=with(density){600.dp.toPx()}
    val minimumDrift=with(density){30.dp.toPx()};val verticalCap=with(density){90.dp.toPx()};val unit=density.density
    val slots=visible.coerceAtLeast(1)
    Column(modifier.fillMaxWidth(),horizontalAlignment=Alignment.CenterHorizontally){
        BoxWithConstraints(Modifier.fillMaxWidth()){
            val cardWidth=maxWidth;val cardHeight=cardWidth*4f/3f;val w=with(density){cardWidth.toPx()}
            fun leave(right:Boolean,vx:Float=0f){
                val item=top?:return;if(busy)return;busy=true
                val from=dx
                scope.launch{
                    val target=(if(right)1f else -1f)*w*1.4f
                    if(no){dx=target;opacity=0f}else{
                        val fade=launch{delay(140);animate(1f,0f,animationSpec=tween(160,easing=MotionPhysics.easeOut)){p,_->opacity=p}}
                        animate(from,target,initialVelocity=vx,animationSpec=MotionPhysics.physical(180f,30f,.6f)){p,_->dx=p};fade.join()
                    }
                    if(!callerRemovesSwiped)decisions=decisions+(item.id to right)
                    dx=0f;dy=0f;opacity=1f;busy=false;callback(item,right)
                }
            }
            fun returnToStart(){if(busy)return;busy=true;val x=dx;val y=dy;scope.launch{animate(0f,1f,animationSpec=if(no)snap()else MotionPhysics.physical(320f,16f,.8f)){p,_->dx=x*(1f-p);dy=y*(1f-p)};busy=false}}
            fun undo(){
                if(busy||callerRemovesSwiped)return
                val d=decisions.lastOrNull()?:return;val item=items.firstOrNull{it.id==d.first}?:return
                busy=true;dx=(if(d.second)1f else -1f)*w*1.4f;dy=0f;opacity=1f;decisions=decisions.dropLast(1)
                scope.launch{animate(dx,0f,animationSpec=if(no)snap()else MotionPhysics.physical(320f,16f,.8f)){p,_->dx=p};busy=false;undoCallback?.invoke(item,d.second)}
            }
            Column(horizontalAlignment=Alignment.CenterHorizontally){
                Box(Modifier.fillMaxWidth().height(cardHeight+((slots-1)*12).dp),contentAlignment=Alignment.TopCenter){
                    val shape=RoundedCornerShape(16.dp)
                    if(top==null)Box(Modifier.size(cardWidth,cardHeight).border(1.dp,c.border,shape),contentAlignment=Alignment.Center){GestureText("No more cards",color=c.muted)}
                    remaining.take(slots).asReversed().forEachIndexed{i,item->key(item.id){
                        val index=remaining.take(slots).lastIndex-i;val front=index==0
                        val depth by animateFloatAsState(index.toFloat(),if(no)snap()else MotionPhysics.layout(),label="card depth")
                        val progress=(abs(dx)/w).coerceIn(0f,1f)
                        val displayedDepth=if(front)0f else (depth-progress).coerceAtLeast(0f)
                        Box(Modifier.size(cardWidth,cardHeight).graphicsLayer{
                            transformOrigin=TransformOrigin(.5f,0f);translationY=displayedDepth*12.dp.toPx()
                            scaleX=1f-displayedDepth*.05f;scaleY=scaleX
                            if(front){translationX=dx;translationY=dy;rotationZ=(dx/unit*.07f).coerceIn(-20f,20f)*grip;alpha=opacity}
                        }.clip(shape).background(c.surface).border(1.dp,c.border,shape)
                            .then(if(front)Modifier.semantics{
                                contentDescription="${item.label}, card ${if(callerRemovesSwiped)1 else decisions.size+1} of ${items.size}"
                                customActions=listOf(CustomAccessibilityAction("Pass"){leave(false);true},CustomAccessibilityAction("Like"){leave(true);true})+
                                    if(!callerRemovesSwiped&&decisions.isNotEmpty())listOf(CustomAccessibilityAction("Undo"){undo();true})else emptyList()
                            }.pointerInput(item.id,w,no){
                                detectHorizontalDragGestures(onDragStart={at->if(!busy){tracker.resetTracking();grip=if(at.y<size.height/2)1f else -1f}},
                                    onDragCancel={returnToStart()},onDragEnd={if(!busy){val vx=tracker.calculateVelocity().x
                                        if(abs(dx)>threshold||(abs(vx)>fling&&abs(dx)>minimumDrift&&sign(vx)==sign(dx)))leave(if(abs(dx)>minimumDrift)dx>0 else vx>0,vx)else returnToStart()}}){change,amount->
                                    if(!busy){dx+=amount;dy=(dy+(change.position.y-change.previousPosition.y)*.45f).coerceIn(-verticalCap,verticalCap);tracker.addPosition(change.uptimeMillis,change.position);change.consume()}
                                }
                            }else Modifier.clearAndSetSemantics{}),contentAlignment=Alignment.Center){
                            renderCard(item)
                            if(front&&abs(dx)>minimumDrift){
                                val right=dx>0;val tone=if(right)c.success else c.destructive
                                Box(Modifier.align(if(right)Alignment.TopStart else Alignment.TopEnd).padding(16.dp).alpha((abs(dx)/threshold).coerceIn(0f,1f))
                                    .background(c.background,CircleShape).border(2.dp,tone,CircleShape).padding(horizontal=10.dp,vertical=2.dp)){
                                    GestureText(if(right)"LIKE"else"PASS",12,FontWeight.SemiBold,tone)
                                }
                            }
                        }
                    }}
                }
                if(controls)Row(Modifier.padding(top=20.dp),horizontalArrangement=Arrangement.spacedBy(16.dp),verticalAlignment=Alignment.CenterVertically){
                    DeckControl("Pass",56.dp,c.destructive,top!=null&&!busy){leave(false)}
                    DeckControl("Undo",44.dp,c.muted,!callerRemovesSwiped&&decisions.isNotEmpty()&&!busy){undo()}
                    DeckControl("Like",56.dp,c.success,top!=null&&!busy){leave(true)}
                }
            }
        }
    }
}
@Composable private fun DeckControl(label:String,size:Dp,color:Color,enabled:Boolean,onClick:()->Unit){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation;val source=remember{MutableInteractionSource()};val active by source.collectIsPressedAsState()
    val scale by animateFloatAsState(if(active&&!no).92f else 1f,if(no)snap()else MotionPhysics.press(),label="deck action press")
    Box(Modifier.size(maxOf(size,48.dp)).semantics{contentDescription=label}.clickable(enabled=enabled,role=Role.Button,interactionSource=source,indication=null,onClick=onClick),contentAlignment=Alignment.Center){
        Box(Modifier.size(size).scale(scale).alpha(if(enabled)1f else .4f).background(c.background,CircleShape).border(1.dp,c.border,CircleShape),contentAlignment=Alignment.Center){GestureGlyph(label,color,if(size>48.dp)24.dp else 20.dp)}
    }
}

enum class MotionSwipeTone { Neutral, Primary, Success, Warning, Danger }
data class MotionSwipeAction(val id:String,val label:String,val tone:MotionSwipeTone=MotionSwipeTone.Neutral,
    val enabled:Boolean=true,val icon:(@Composable (Color)->Unit)?=null)
data class MotionSwipeRow(val id:String,val title:String,val description:String?=null,val leftActions:List<MotionSwipeAction> = emptyList(),
    val rightActions:List<MotionSwipeAction> = emptyList(),val enabled:Boolean=true)
@Composable fun MotionSwipeActionList(items:List<MotionSwipeRow>,onAction:(MotionSwipeRow,MotionSwipeAction,Boolean)->Unit,
    modifier:Modifier=Modifier,onItemPress:((MotionSwipeRow)->Unit)?=null,actionWidth:Dp=72.dp,gap:Dp=8.dp,
    fullSwipe:Boolean=true,compact:Boolean=false){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation;val density=LocalDensity.current;val scope=rememberCoroutineScope()
    val callback by rememberUpdatedState(onAction);val itemPress by rememberUpdatedState(onItemPress)
    val unit=with(density){actionWidth.toPx()};val overflow=with(density){64.dp.toPx()};val fast=with(density){600.dp.toPx()}
    val reverse=with(density){300.dp.toPx()};val minDrift=with(density){14.dp.toPx()}
    var opened by remember{mutableStateOf<Pair<String,Int>?>(null)}
    Column(modifier.fillMaxWidth().animateContentSize(if(no)snap()else tween(260,easing=MotionPhysics.easeOut)),verticalArrangement=Arrangement.spacedBy(gap)){
        items.forEach{item->key(item.id){
            val left=item.leftActions;val right=item.rightActions
            var dx by remember{mutableFloatStateOf(0f)};var rowWidth by remember{mutableFloatStateOf(0f)}
            var busy by remember{mutableStateOf(false)};var dragging by remember{mutableStateOf(false)}
            var from by remember{mutableFloatStateOf(0f)};val tracker=remember{VelocityTracker()}
            val shape=RoundedCornerShape(16.dp)
            fun actions(side:Int)=if(side>0)left else right
            fun span(side:Int)=unit*actions(side).size
            fun settle(target:Float,v:Float=0f,done:(()->Unit)?=null){
                if(busy)return;busy=true
                scope.launch{
                    animate(dx,target,initialVelocity=v*.6f,animationSpec=if(no)snap()else if(done!=null)tween(220,easing=MotionPhysics.easeOut)else MotionPhysics.physical(420f,38f,.9f)){p,_->dx=p}
                    busy=false;done?.invoke()
                }
            }
            fun close(){if(opened?.first==item.id)opened=null;settle(0f)}
            fun commit(action:MotionSwipeAction,side:Int,v:Float,full:Boolean){
                if(!action.enabled)return
                opened=null
                if(full){settle(side*rowWidth,v){
                    callback(item,action,true)
                    scope.launch{delay(if(no)0 else 320);settle(0f)}
                }}else{settle(0f);callback(item,action,false)}
            }
            LaunchedEffect(opened){if(!dragging&&!busy&&opened?.first!=item.id&&dx!=0f)settle(0f)}
            // Detect horizontal movement in a stationary row frame, not the translated surface.
            Box(Modifier.fillMaxWidth().height(if(compact)54.dp else 72.dp).clip(shape).onSizeChanged{rowWidth=it.width.toFloat()}
                .pointerInput(item,fullSwipe,no){
                        if(item.enabled)detectHorizontalDragGestures(onDragStart={if(!busy){dragging=true;from=dx;tracker.resetTracking();if(opened?.first!=item.id)opened=null}},
                            onDragCancel={dragging=false;settle(if(opened?.first==item.id)opened!!.second*span(opened!!.second)else 0f)},
                            onDragEnd={
                                dragging=false
                                if(!busy){
                                    val v=tracker.calculateVelocity().x;val s=if(dx<0f)-1 else 1;val side=actions(s);val planned=span(s)
                                    val outer=if(s>0)side.firstOrNull()else side.lastOrNull()
                                    val commitAt=max(planned+overflow,rowWidth*.55f)
                                    if(fullSwipe&&abs(dx)>=commitAt&&outer?.enabled==true)commit(outer,s,v,true)
                                    else{
                                        val wasOpen=opened?.first==item.id
                                        val keep=side.isNotEmpty()&&if(!wasOpen)(abs(dx)>=planned*.4f||(abs(v)>fast&&abs(dx-from)>minDrift))else
                                            (abs(dx)>=planned*.6f&&!(abs(v)>reverse&&sign(v)!=s.toFloat()))
                                        opened=if(keep)item.id to s else null;settle(if(keep)s*planned else 0f,v)
                                    }
                                }
                            }){change,amount->
                            if(!busy){dx=(dx+amount).coerceIn(if(right.isEmpty())0f else -size.width.toFloat(),if(left.isEmpty())0f else size.width.toFloat());tracker.addPosition(change.uptimeMillis,change.position);change.consume()}
                        }
                    }){
                val side=if(dx>0f)1 else -1;val sideActions=actions(side)
                val revealed=abs(dx).coerceAtMost(rowWidth)
                if(sideActions.isNotEmpty()&&revealed>0f){
                    val armAt=max(span(side)+overflow,rowWidth*.55f)
                    val armed=fullSwipe&&revealed>=armAt
                    val spread=max(span(side),revealed);val outer=if(side>0)0 else sideActions.lastIndex
                    Row(Modifier.align(if(side>0)Alignment.CenterStart else Alignment.CenterEnd).width(with(density){spread.toDp()}).fillMaxHeight()){
                        sideActions.forEachIndexed{i,a->
                            val normal=1f/sideActions.size;val weight=if(armed&&sideActions.size>1){if(i==outer).82f else .18f/(sideActions.size-1)}else normal
                            val tone=when(a.tone){MotionSwipeTone.Neutral->c.muted;MotionSwipeTone.Primary->c.primary;MotionSwipeTone.Success->c.success;MotionSwipeTone.Warning->c.warning;MotionSwipeTone.Danger->c.destructive}
                            val isOpen=opened?.first==item.id&&!dragging
                            Box(Modifier.weight(weight).fillMaxHeight().background(tone)
                                .then(if(isOpen)Modifier.clickable(enabled=a.enabled,role=Role.Button){commit(a,side,0f,false)}else Modifier.clearAndSetSemantics{}),
                                contentAlignment=Alignment.Center){
                                Column(horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(4.dp)){
                                    if(a.icon!=null)a.icon.invoke(c.onPrimary) else GestureGlyph(a.label,c.onPrimary)
                                    GestureText(a.label,11,FontWeight.SemiBold,c.onPrimary)
                                }
                            }
                        }
                    }
                }
                val source=remember{MutableInteractionSource()};val pressed by source.collectIsPressedAsState()
                val highlight by animateFloatAsState(if(pressed).05f else 0f,tween(if(no)0 else if(pressed)80 else 200),label="row highlight")
                Row(Modifier.fillMaxSize().graphicsLayer{translationX=dx}.clip(shape).background(c.surface).border(1.dp,c.border,shape)
                    .semantics{contentDescription=item.title;stateDescription=if(opened?.first==item.id)"Actions revealed"else"Closed";if(!item.enabled)disabled();customActions=(left+right).filter{it.enabled}.map{a->CustomAccessibilityAction(a.label){callback(item,a,false);true}}}
                    .clickable(enabled=item.enabled,interactionSource=source,indication=null){if(dx!=0f)close()else itemPress?.invoke(item)}
                    .background(c.foreground.copy(alpha=highlight)).padding(horizontal=if(compact)12.dp else 16.dp),
                    verticalAlignment=Alignment.CenterVertically){
                    Column(Modifier.weight(1f),verticalArrangement=Arrangement.spacedBy(2.dp)){
                        GestureText(item.title,14,FontWeight.Medium)
                        item.description?.let{GestureText(it,12,color=c.muted)}
                    }
                    if(compact)GestureText("‹ Swipe",11,color=c.muted)
                }
            }
        }}
    }
}

data class MotionSortItem(val id:String,val label:String)
@Composable fun MotionSortableStackItems(items:List<MotionSortItem>,onReorder:(List<MotionSortItem>)->Unit,
    modifier:Modifier=Modifier,gap:Dp=8.dp,showUndo:Boolean=true,enabled:Boolean=true,
    renderItem:@Composable RowScope.(MotionSortItem)->Unit={GestureText(it.label,14)}){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation;val density=LocalDensity.current
    val callback by rememberUpdatedState(onReorder);val scope=rememberCoroutineScope()
    val itemMap=items.associateBy{it.id};val ids=items.map{it.id}
    var working by remember{mutableStateOf(ids)};var dragging by remember{mutableStateOf<String?>(null)}
    var original by remember{mutableStateOf<List<String>?>(null)};var previous by remember{mutableStateOf<List<String>?>(null)}
    var startTop by remember{mutableFloatStateOf(0f)};var dragY by remember{mutableFloatStateOf(0f)}
    var settlingId by remember{mutableStateOf<String?>(null)};var settlingY by remember{mutableFloatStateOf(0f)};var settleJob by remember{mutableStateOf<Job?>(null)}
    val heights=remember{mutableStateMapOf<String,Float>()};val gapPx=with(density){gap.toPx()};val fallback=with(density){62.dp.toPx()};val rubber=with(density){24.dp.toPx()}
    fun height(id:String)=heights[id]?:fallback
    fun top(order:List<String>,id:String)=order.takeWhile{it!=id}.sumOf{(height(it)+gapPx).toDouble()}.toFloat()
    fun total(order:List<String>)=if(order.isEmpty())0f else order.sumOf{(height(it)+gapPx).toDouble()}.toFloat()-gapPx
    LaunchedEffect(ids){if(dragging==null)working=ids;previous=previous?.takeIf{it.toSet()==ids.toSet()}}
    val base=LocalViewConfiguration.current;val shortHold=remember(base){object:ViewConfiguration by base{override val longPressTimeoutMillis:Long=220L}}
    fun begin(id:String){
        if(!enabled||dragging!=null||id !in working)return
        val from=if(settlingId==id)settlingY else top(working,id)
        settleJob?.cancel();settlingId=null
        original=working;dragging=id;startTop=from;dragY=0f
    }
    fun move(id:String,amount:Float){
        if(dragging!=id)return
        dragY=(dragY+amount).coerceIn(-startTop-rubber,total(working)-height(id)-startTop+rubber)
        // The pinned source compares the dragged TOP to halfway between the two insertion slots,
        // with the dragged row removed, so boundaries never move during a reorder.
        val y=startTop+dragY
        val others=working.filter{it!=id}
        var offset=0f;var target=0
        for(other in others){
            val step=height(other)+gapPx
            if(y>offset+step/2f)target++
            offset+=step
        }
        if(target!=working.indexOf(id))working=others.toMutableList().also{it.add(target,id)}
    }
    fun commit(next:List<String>,before:List<String>){if(next==before)return;previous=before;callback(next.mapNotNull{itemMap[it]})}
    fun finish(id:String,save:Boolean){
        if(dragging!=id)return
        val before=original?:ids;val from=startTop+dragY
        if(save)commit(working,before)else working=before
        val target=top(working,id)
        settlingId=id;settlingY=from;dragging=null;dragY=0f;original=null
        settleJob=scope.launch{
            animate(from,target,animationSpec=if(no)snap()else tween(220,easing=MotionPhysics.easeOut)){v,_->settlingY=v}
            settlingId=null
        }
    }
    fun accessibleMove(id:String,target:Int):Boolean{
        if(!enabled||dragging!=null)return false
        val from=working.indexOf(id);if(from<0||target !in working.indices||target==from)return false
        val before=working;working=working.toMutableList().also{it.add(target,it.removeAt(from))};commit(working,before);return true
    }
    val listHeight=with(density){total(working).toDp()}
    CompositionLocalProvider(LocalViewConfiguration provides shortHold){
        Column(modifier.fillMaxWidth()){
            Box(Modifier.fillMaxWidth().height(listHeight).pointerInput(enabled,ids.toSet(),gapPx){
                if(enabled)awaitEachGesture{
                    // Input is measured in the stationary list's coordinate system. Moving rows
                    // cannot subtract their own translation from the user's finger trajectory.
                    val down=awaitFirstDown(requireUnconsumed=false)
                    val id=working.firstOrNull{candidate->val y=top(working,candidate);down.position.y>=y&&down.position.y<y+height(candidate)}
                    if(id!=null){
                        val grip=down.position.x>=0f&&down.position.x<=48.dp.toPx()
                        var starting:androidx.compose.ui.input.pointer.PointerInputChange?=null
                        if(grip){
                            var change=down;var blocked=false
                            while(change.pressed&&abs(change.position.y-down.position.y)<=4.dp.toPx()&&!blocked){
                                val next=awaitPointerEvent().changes.firstOrNull{it.id==down.id}
                                if(next==null){blocked=true}else{change=next;if(change.isConsumed)blocked=true}
                            }
                            if(!blocked&&change.pressed)starting=change
                        }else starting=awaitLongPressOrCancellation(down.id)
                        val first=starting
                        if(first!=null){
                            begin(id)
                            var committed=false
                            try{
                                move(id,first.position.y-down.position.y);first.consume()
                                var previous:androidx.compose.ui.input.pointer.PointerInputChange=first
                                var tracking=true
                                while(tracking){
                                    val next=awaitPointerEvent().changes.firstOrNull{it.id==down.id}
                                    if(next==null||next.isConsumed){tracking=false}
                                    else if(!next.pressed){move(id,next.position.y-previous.position.y);committed=true;tracking=false}
                                    else{move(id,next.position.y-previous.position.y);next.consume();previous=next}
                                }
                            }finally{finish(id,committed)}
                        }
                    }
                }
            }){
                working.forEachIndexed{i,id->key(id){
                    val item=itemMap[id]
                    if(item!=null){val active=dragging==id;val settling=settlingId==id
                    val animatedY by animateFloatAsState(top(working,id),if(no)snap()else tween(220,easing=MotionPhysics.easeOut),label="measured slot")
                    val lift by animateFloatAsState(if(active&&!no)1.03f else 1f,if(no)snap()else if(active)MotionPhysics.press()else tween(220,easing=MotionPhysics.easeOut),label="sortable lift")
                    val shape=RoundedCornerShape(16.dp)
                    Row(Modifier.fillMaxWidth().wrapContentHeight(unbounded=true).heightIn(min=62.dp).onSizeChanged{heights[id]=it.height.toFloat()}.zIndex(if(active||settling)2f else 0f)
                        .offset{IntOffset(0,if(active)(startTop+dragY).roundToInt()else if(settling)settlingY.roundToInt()else animatedY.roundToInt())}.scale(lift)
                        .shadow(if(active)6.dp else 0.dp,shape).clip(shape).background(c.background).border(1.dp,if(active)c.borderStrong else c.border,shape)
                        .semantics{contentDescription=item.label;customActions=listOfNotNull(
                            if(i>0)CustomAccessibilityAction("Move up"){accessibleMove(id,i-1)}else null,
                            if(i>0)CustomAccessibilityAction("Move to top"){accessibleMove(id,0)}else null,
                            if(i<working.lastIndex)CustomAccessibilityAction("Move down"){accessibleMove(id,i+1)}else null,
                            if(i<working.lastIndex)CustomAccessibilityAction("Move to bottom"){accessibleMove(id,working.lastIndex)}else null)}
                        .padding(start=4.dp,end=12.dp,top=9.dp,bottom=9.dp),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(4.dp)){
                        Box(Modifier.size(44.dp).semantics{contentDescription="Reorder ${item.label}"},contentAlignment=Alignment.Center){GestureGlyph("Grip",c.muted,20.dp)}
                        Row(Modifier.weight(1f),verticalAlignment=Alignment.CenterVertically,content={renderItem(item)})
                    }
                    }
                }}
            }
            if(showUndo){
                val canUndo=enabled&&previous!=null
                Row(Modifier.padding(top=12.dp).heightIn(min=32.dp).alpha(if(canUndo)1f else .4f).clickable(enabled=canUndo,role=Role.Button){
                    previous?.let{old->working=old;previous=null;callback(old.mapNotNull{itemMap[it]})}
                }.padding(horizontal=8.dp,vertical=6.dp),horizontalArrangement=Arrangement.spacedBy(6.dp),verticalAlignment=Alignment.CenterVertically){
                    GestureGlyph("Undo reorder",c.muted,16.dp);GestureText("Undo reorder",12,color=c.muted)
                }
            }
        }
    }
}
