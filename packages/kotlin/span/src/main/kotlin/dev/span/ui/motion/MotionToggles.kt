package dev.span.ui.motion

import androidx.compose.animation.*
import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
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
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.graphics.vector.PathParser
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.semantics.*
import androidx.compose.ui.state.ToggleableState
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalViewConfiguration
import androidx.compose.ui.platform.ViewConfiguration
import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import kotlinx.coroutines.delay
import kotlin.math.sqrt

@Composable fun MotionCheckbox(checked:Boolean,onChange:(Boolean)->Unit,label:String,modifier:Modifier=Modifier,indeterminate:Boolean=false,enabled:Boolean=true,description:String?=null){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation||!enabled
    val active=checked||indeterminate
    val interaction=remember{MutableInteractionSource()};val pressed by interaction.collectIsPressedAsState()
    val pressScale by animateFloatAsState(if(pressed&&!no).92f else 1f,if(no)snap()else MotionPhysics.press(),label="check press scale")
    val presence by animateFloatAsState(if(active)1f else 0f,if(no)snap()else tween(160,easing=MotionPhysics.easeOut),label="mark presence")
    val fill by animateColorAsState(if(active)c.primary else c.background,if(no)snap()else tween(200,easing=MotionPhysics.easeInOut),label="check fill")
    val border by animateColorAsState(if(active)c.primary else c.muted.copy(alpha=.5f),if(no)snap()else tween(200,easing=MotionPhysics.easeInOut),label="check border")
    val cfg=LocalViewConfiguration.current
    val hitTarget=remember(cfg){object:ViewConfiguration by cfg{override val minimumTouchTargetSize=DpSize(48.dp,48.dp)}}
    var lastDash by remember{mutableStateOf(indeterminate)}
    val draw=remember{Animatable(if(active&&no)1f else 0f)}
    LaunchedEffect(active,indeterminate,no){
        if(active){
            lastDash=indeterminate
            draw.snapTo(if(no)1f else 0f)
            if(!no){delay(40);draw.animateTo(1f,tween(if(indeterminate)200 else 300,easing=MotionPhysics.easeOut))}
        }else if(no)draw.snapTo(1f)
    }
    // Keep the 20dp visual layout and source 48dp interactive target without occupying 48dp layout height.
    CompositionLocalProvider(LocalViewConfiguration provides hitTarget){
    Row(modifier.heightIn(min=20.dp).alpha(if(enabled)1f else .6f).triStateToggleable(if(indeterminate)ToggleableState.Indeterminate else if(checked)ToggleableState.On else ToggleableState.Off,
        interactionSource=interaction,indication=null,enabled=enabled,role=Role.Checkbox,onClick={onChange(!checked)}),verticalAlignment=if(description==null)Alignment.CenterVertically else Alignment.Top,horizontalArrangement=Arrangement.spacedBy(12.dp)){
        Box(Modifier.scale(pressScale).size(20.dp).clip(RoundedCornerShape(6.dp)).background(fill).border(2.dp,border,RoundedCornerShape(6.dp)),contentAlignment=Alignment.Center){
            Canvas(Modifier.size(12.dp).alpha(presence.coerceIn(0f,1f)).scale(.5f+.5f*presence)){
                // MIT beUI Native checkbox path at 24-unit viewbox, rendered at 12dp.
                val points=if(lastDash) listOf(Offset(6f,12f),Offset(18f,12f)) else listOf(Offset(5f,13f),Offset(9f,17f),Offset(19f,7f))
                val factor=size.width/24f
                val lengths=points.zipWithNext{a,b->(b-a).getDistance()}
                var remainder=lengths.sum()*draw.value
                for(i in lengths.indices){
                    val fraction=(remainder/lengths[i]).coerceIn(0f,1f)
                    if(fraction>0f){val a=points[i];val b=points[i+1];drawLine(c.onPrimary,a*factor,(a+(b-a)*fraction)*factor,3f*factor,StrokeCap.Round)}
                    remainder-=lengths[i]
                }
            }
        }
        Column(verticalArrangement=Arrangement.spacedBy(2.dp)){
            Text(label,color=c.foreground,fontSize=14.sp,lineHeight=20.sp)
            description?.let{Text(it,color=c.muted,fontSize=12.sp,lineHeight=16.sp)}
        }
    }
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
private val bagPaths=listOf("M6 2 3 6v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6l-3-4Z","M3 6h18","M16 10a4 4 0 0 1-8 0")
private val trashPaths=listOf("M3 6h18","M19 6v14c0 1-1 2-2 2H7c-1 0-2-1-2-2V6","M8 6V4c0-1 1-2 2-2h4c1 0 2 1 2 2v2")
private val plusPaths=listOf("M5 12h14","M12 5v14")
private val minusPaths=listOf("M5 12h14")
@Composable private fun CartIcon(paths:List<String>,color:Color,modifier:Modifier=Modifier){
    val vectors=remember(paths){paths.map{PathParser().parsePathString(it).toPath()}}
    Canvas(modifier.size(16.dp)){scale(this.size.width/24f,this.size.height/24f,pivot=Offset.Zero){vectors.forEach{drawPath(it,color,style=Stroke(1.8f,cap=StrokeCap.Round))}}}
}
@Composable private fun CartStep(label:String,icon:List<String>,enabled:Boolean,onClick:()->Unit,modifier:Modifier=Modifier){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation
    val interaction=remember{MutableInteractionSource()};val pressed by interaction.collectIsPressedAsState()
    val press by animateFloatAsState(if(pressed&&enabled&&!no).92f else 1f,if(no)snap()else MotionPhysics.press(),label="cart step press")
    Box(modifier.size(32.dp).clip(CircleShape).semantics{contentDescription=label}.clickable(interactionSource=interaction,indication=null,enabled=enabled,role=Role.Button,onClick=onClick).scale(press)
        .background(c.onPrimary.copy(alpha=if(enabled).14f else .06f)),contentAlignment=Alignment.Center){
        AnimatedContent(icon,transitionSpec={if(no)EnterTransition.None togetherWith ExitTransition.None else
            (fadeIn(tween(140))+slideInVertically(tween(140)){it/3}) togetherWith (fadeOut(tween(140))+slideOutVertically(tween(140)){-it/3})},label="cart step icon"){CartIcon(it,c.onPrimary.copy(alpha=if(enabled)1f else .45f))}
    }
}
@Composable fun MotionAddToCart(quantity:Int,onChange:(Int)->Unit,modifier:Modifier=Modifier,max:Int=99,enabled:Boolean=true){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation||!enabled
    val q=quantity.coerceAtLeast(0);val inCart=q>0;val density=LocalDensity.current
    val textMeasurer=rememberTextMeasurer()
    val textStyle=TextStyle(fontSize=14.sp,fontWeight=FontWeight.SemiBold)
    val addWidth=with(density){textMeasurer.measure("Add to cart",style=textStyle).size.width.toDp()}+64.dp
    val width by animateDpAsState(if(inCart)112.dp else addWidth,if(no)snap()else MotionPhysics.swap(),label="pill width")
    val transition by animateFloatAsState(if(inCart)1f else 0f,if(no)snap()else if(inCart)MotionPhysics.swap()else tween(140,easing=MotionPhysics.easeOut),label="stepper spread")
    val amount=transition.coerceIn(0f,1f)
    Box(modifier.height(40.dp).alpha(if(enabled)1f else .5f),contentAlignment=Alignment.CenterStart){
        Box(Modifier.width(width.coerceAtLeast(40.dp)).height(40.dp).clip(CircleShape).background(c.primary),contentAlignment=Alignment.Center){
            if(!inCart||amount<.999f){
                val semanticsModifier=if(inCart)Modifier.clearAndSetSemantics{} else Modifier.clickable(enabled=enabled&&max>0,role=Role.Button){onChange(1)}
                Row(Modifier.requiredWidth(addWidth).fillMaxHeight().alpha(1f-amount).scale(1f-.08f*amount).then(semanticsModifier).padding(horizontal=20.dp),
                    verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(8.dp)){
                    CartIcon(bagPaths,c.onPrimary)
                    Text("Add to cart",color=c.onPrimary,style=textStyle,maxLines=1)
                }
            }
            if(inCart||amount>.001f){
                val hidden=if(inCart)Modifier else Modifier.clearAndSetSemantics{}
                Row(Modifier.requiredWidth(112.dp).fillMaxHeight().alpha(amount).then(hidden).padding(horizontal=4.dp),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(4.dp)){
                    CartStep(if(q<=1)"Remove from cart"else"Remove one",if(q<=1)trashPaths else minusPaths,enabled&&inCart,{onChange((q-1).coerceAtLeast(0))},Modifier.offset(x=10.dp*(1f-amount)))
                    Box(Modifier.size(32.dp).semantics{contentDescription="${q.coerceAtLeast(1)} in cart"},contentAlignment=Alignment.Center){
                        AnimatedContent(q.coerceAtLeast(1),transitionSpec={if(no)EnterTransition.None togetherWith ExitTransition.None else{
                            val sign=if(targetState>=initialState)1 else -1
                            (fadeIn(tween(160))+slideInVertically(tween(200)){it*sign}) togetherWith(fadeOut(tween(160))+slideOutVertically(tween(200)){-it*sign})
                        }},label="rolling quantity"){Text(it.toString(),color=c.onPrimary,fontWeight=FontWeight.SemiBold,fontSize=14.sp)}
                    }
                    CartStep("Add one",plusPaths,enabled&&inCart&&q<max,{onChange((q+1).coerceAtMost(max))},Modifier.offset(x=(-10).dp*(1f-amount)))
                }
            }
        }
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
