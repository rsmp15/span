package dev.span.ui.motion

import androidx.compose.animation.*
import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.selection.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.*
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.semantics.*
import androidx.compose.ui.state.ToggleableState
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.delay

@Composable fun MotionCheckbox(checked:Boolean,onChange:(Boolean)->Unit,label:String,modifier:Modifier=Modifier,indeterminate:Boolean=false,enabled:Boolean=true,description:String?=null){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation;val mark by animateFloatAsState(if(checked||indeterminate)1f else 0f,if(no)snap()else tween(if(indeterminate)200 else 300),label="draw check")
    val fill by animateColorAsState(if(checked||indeterminate)c.primary else c.surface,if(no)snap()else tween(200),label="fill")
    Row(modifier.heightIn(min=48.dp).alpha(if(enabled)1f else .5f).triStateToggleable(if(indeterminate)ToggleableState.Indeterminate else if(checked)ToggleableState.On else ToggleableState.Off,enabled=enabled,role=Role.Checkbox,onClick={onChange(!checked)}),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(10.dp)){
        Box(Modifier.size(20.dp).clip(RoundedCornerShape(5.dp)).background(fill).border(1.dp,c.borderStrong,RoundedCornerShape(5.dp))){
            Canvas(Modifier.fillMaxSize().padding(4.dp)){
                if(indeterminate)drawLine(c.onPrimary,Offset(0f,size.height/2),Offset(size.width*mark,size.height/2),strokeWidth=2.dp.toPx(),cap=StrokeCap.Round)
                else { val a=Offset(0f,size.height*.52f);val b=Offset(size.width*.38f,size.height*.9f);val d=Offset(size.width,size.height*.1f);if(mark>0f){drawLine(c.onPrimary,a,a+(b-a)*(mark*2).coerceAtMost(1f),2.dp.toPx(),StrokeCap.Round);if(mark>.5f)drawLine(c.onPrimary,b,b+(d-b)*((mark-.5f)*2),2.dp.toPx(),StrokeCap.Round)} }
            }
        }
        Column{MotionText(label);description?.let{MotionText(it,color=c.muted,size=12)}}
    }
}
@Composable fun MotionRadio(options:List<String>,selected:String,onChange:(String)->Unit,modifier:Modifier=Modifier,disabled:Set<String> = emptySet()){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation
    Box(modifier.selectableGroup()){
        Column{options.forEach{option->Row(Modifier.fillMaxWidth().height(48.dp).alpha(if(option in disabled).5f else 1f).selectable(selected==option,enabled=option !in disabled,role=Role.RadioButton,onClick={onChange(option)}),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(10.dp)){Box(Modifier.size(20.dp).border(1.dp,if(selected==option)c.primary else c.borderStrong,CircleShape));MotionText(option)}}}
        val offset by animateDpAsState((options.indexOf(selected).coerceAtLeast(0)*48+19).dp,if(no)snap()else MotionPhysics.layout(),label="radio shared dot")
        if(selected in options)Box(Modifier.offset(x=5.dp,y=offset).size(10.dp).clip(CircleShape).background(c.primary))
    }
}
@Composable fun MotionSwitch(checked:Boolean,onChange:(Boolean)->Unit,label:String,modifier:Modifier=Modifier,small:Boolean=false,enabled:Boolean=true){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation;val width=if(small)40 else 48;val height=if(small)24 else 28;val thumb=if(small)18 else 20;val inset=(height-thumb)/2
    val x by animateDpAsState((if(checked)width-thumb-inset else inset).dp,if(no)snap()else MotionPhysics.physical(800f,80f,4f),label="heavy switch")
    val color by animateColorAsState(if(checked)c.primary else c.muted.copy(alpha=.6f),if(no)snap()else tween(200),label="switch track")
    Row(modifier.heightIn(min=48.dp).alpha(if(enabled)1f else .6f).toggleable(checked,enabled=enabled,role=Role.Switch,onValueChange=onChange),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(10.dp)){
        Box(Modifier.size(width.dp,height.dp).clip(CircleShape).background(color)){Box(Modifier.offset(x=x,y=inset.dp).size(thumb.dp).clip(CircleShape).background(Color.White))}
        MotionText(label)
    }
}
@Composable fun MotionAddToCart(quantity:Int,onChange:(Int)->Unit,modifier:Modifier=Modifier,max:Int=99,enabled:Boolean=true){
    val no=MotionTheme.disableAnimation
    Row(modifier.animateContentSize(if(no)snap()else MotionPhysics.layout()),verticalAlignment=Alignment.CenterVertically){
        if(quantity==0)MotionButton("Add to cart",{onChange(1)},enabled=enabled)
        else{MotionButton(if(quantity==1)"Remove from cart" else "−",{onChange((quantity-1).coerceAtLeast(0))},variant=MotionVariant.Outline,enabled=enabled)
            MotionNumber(quantity.toDouble(),modifier=Modifier.padding(8.dp))
            MotionButton("+",{onChange((quantity+1).coerceAtMost(max))},variant=MotionVariant.Outline,enabled=enabled&&quantity<max)}
    }
}
@Composable internal fun MotionToggle(name:String,checked:Boolean,onChange:(Boolean)->Unit,off:String,on:String,modifier:Modifier=Modifier,count:Int?=null,enabled:Boolean=true,accent:Color=MotionTheme.colors.primary){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation
    val p by animateFloatAsState(if(checked)1f else 0f,if(no)snap()else MotionPhysics.swap(),label="toggle bloom")
    val fill by animateColorAsState(if(checked)accent.copy(alpha=.12f) else c.surface,if(no)snap()else tween(200),label="toggle tint")
    Row(modifier.heightIn(min=48.dp).alpha(if(enabled)1f else .5f).clip(RoundedCornerShape(24.dp)).background(fill).selectable(checked,enabled=enabled,role=Role.Button,onClick={onChange(!checked)}).semantics{contentDescription=name;count?.let{stateDescription=(it+if(checked)1 else 0).toString()}}.padding(horizontal=14.dp),horizontalArrangement=Arrangement.spacedBy(6.dp),verticalAlignment=Alignment.CenterVertically){
        AnimatedContent(checked,transitionSpec={fadeIn(tween(150))+scaleIn(initialScale=.65f) togetherWith fadeOut(tween(140))+scaleOut(targetScale=.7f)},label="toggle glyph"){v->MotionText(if(v)on else off,color=if(v)accent else c.foreground,size=20)}
        if(count!=null)MotionNumber((count+if(checked)1 else 0).toDouble())
        if(checked&&!no)Box(Modifier.size((4*p).dp).clip(CircleShape).background(accent))
    }
}
@Composable fun MotionLikeButton(liked:Boolean,onChange:(Boolean)->Unit,count:Int?=null,modifier:Modifier=Modifier,enabled:Boolean=true)=MotionToggle("Like",liked,onChange,"♡","♥",modifier,count,enabled,Color(0xFFE54869))
@Composable fun MotionBookmarkButton(saved:Boolean,onChange:(Boolean)->Unit,modifier:Modifier=Modifier,showLabel:Boolean=true)=MotionToggle("Save",saved,onChange,if(showLabel)"♧ Save" else "♧",if(showLabel)"▣ Saved" else "▣",modifier)
@Composable fun MotionLockToggle(locked:Boolean,onChange:(Boolean)->Unit,modifier:Modifier=Modifier,showLabel:Boolean=true)=MotionToggle("Lock",locked,onChange,if(showLabel)"♙ Unlocked" else "♙",if(showLabel)"▣ Locked" else "▣",modifier)
@Composable fun MotionMuteToggle(muted:Boolean,onChange:(Boolean)->Unit,modifier:Modifier=Modifier)=MotionToggle("Mute",muted,onChange,"◖))","◖╱",modifier)
@Composable fun MotionUpvoteButton(voted:Boolean,onChange:(Boolean)->Unit,count:Int,modifier:Modifier=Modifier)=MotionToggle("Upvote",voted,onChange,"↑","⬆",modifier,count)
@Composable fun MotionFollowButton(following:Boolean,onChange:(Boolean)->Unit,modifier:Modifier=Modifier){
    val no=MotionTheme.disableAnimation;var phase by remember{mutableIntStateOf(if(following)3 else 0)}
    LaunchedEffect(following,no){if(following&&!no){phase=1;delay(250);phase=2;delay(280)};phase=if(following)3 else 0}
    Row(modifier.animateContentSize(if(no)snap()else MotionPhysics.layout())){
        when(phase){1->CircularProgressIndicator(Modifier.size(40.dp),color=MotionTheme.colors.primary);2->MotionButton("✓",{},enabled=false);else->MotionButton(if(following)"Following" else "Follow",{onChange(!following)},variant=if(following)MotionVariant.Outline else MotionVariant.Primary)}
    }
}
@Composable fun MotionCopyButton(onCopy:suspend ()->Unit,modifier:Modifier=Modifier,showLabel:Boolean=true,timeout:Long=1600){
    var copied by remember{mutableStateOf(false)};var request by remember{mutableIntStateOf(0)}
    LaunchedEffect(request){if(request>0){try{onCopy();copied=true;delay(timeout)}finally{copied=false}}}
    MotionButton(if(copied)if(showLabel)"✓ Copied" else "✓" else if(showLabel)"▣ Copy" else "▣",{request++},modifier,MotionVariant.Outline,enabled=!copied)
}
@Composable fun MotionNotificationBell(count:Int,onChange:(Int)->Unit,modifier:Modifier=Modifier,max:Int=9){
    val no=MotionTheme.disableAnimation;val angle=remember{Animatable(0f)}
    LaunchedEffect(count){if(count>0&&!no){angle.snapTo(-22f);angle.animateTo(0f,MotionPhysics.physical(140f,9f,1f))}}
    Box(modifier.size(48.dp).clickable(role=Role.Button){if(count>0)onChange(0)}.semantics{contentDescription=if(count>0)"Notifications, $count unread" else "Notifications"},contentAlignment=Alignment.Center){
        MotionText("♧",Modifier.rotate(angle.value),size=28)
        if(count>0)Box(Modifier.align(Alignment.TopEnd).clip(CircleShape).background(MotionTheme.colors.primary).padding(4.dp)){MotionText(if(count>max)"$max+" else count.toString(),color=Color.White,size=10)}
    }
}
