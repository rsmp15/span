package dev.span.ui.motion

import androidx.compose.animation.*
import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.material3.LocalTextStyle
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.*
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.*
import androidx.compose.ui.graphics.drawscope.*
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalViewConfiguration
import androidx.compose.ui.platform.ViewConfiguration
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.PlatformTextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.coroutineScope
import kotlin.math.*

private const val ribbonData="M7 3.5h10a1.5 1.5 0 0 1 1.5 1.5v15.5L12 16.5l-6.5 4V5A1.5 1.5 0 0 1 7 3.5z"
private const val heartData="M19 14c1.49-1.46 3-3.21 3-5.5A5.5 5.5 0 0 0 16.5 3c-1.76 0-3 .5-4.5 2-1.5-1.5-2.74-2-4.5-2A5.5 5.5 0 0 0 2 8.5c0 2.3 1.5 4.05 3 5.5l7 7Z"
private const val shackleData="M8 11V7a4 4 0 0 1 8 0v4"
private const val arrowData="M9 18v-6H5l7-7 7 7h-4v6H9z"
private val standardCheck=listOf(ActionSegment(Offset(5f,12.5f),Offset(9.5f,17f)),ActionSegment(Offset(9.5f,17f),Offset(19f,7f)))
private val bookmarkCheck=listOf(ActionSegment(Offset(9f,9.75f),Offset(11.1f,11.85f)),ActionSegment(Offset(11.1f,11.85f),Offset(15f,8f)))

@Composable fun MotionBookmarkButton(saved:Boolean,onChange:(Boolean)->Unit,modifier:Modifier=Modifier,showLabel:Boolean=true){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation;val path=actionVector(ribbonData)
    val offset by animateFloatAsState(if(saved)0f else -24f,if(no)snap()else if(saved)MotionPhysics.physical(520f,26f,.7f)else tween(200,easing=MotionPhysics.easeIn),label="bookmark drop")
    val check by animateFloatAsState(if(saved)1f else 0f,if(no)snap()else if(saved)tween(220,160,MotionPhysics.easeOut)else tween(100,easing=MotionPhysics.easeOut),label="bookmark check")
    ActionPill("Save",saved,{onChange(!saved)},modifier,iconOnly=!showLabel,borderColor=if(saved)c.primary.copy(alpha=.3f)else c.borderStrong,fill=if(saved)c.primary.copy(alpha=.1f)else Color.Transparent){
        Canvas(Modifier.size(18.dp)){
            scale(size.width/24f,size.height/24f,pivot=Offset.Zero){
                actionOutline(path,if(saved)c.primary else c.muted)
                clipRect(0f,0f,24f,24f){translate(top=offset){
                    drawPath(path,c.primary);actionOutline(path,c.primary)
                    actionDrawSegments(bookmarkCheck,check,c.background,2f)
                }}
            }
        }
        if(showLabel)ActionRollingLabel(if(saved)"Saved"else"Save",if(saved)c.primary else c.muted)
    }
}
@Composable fun MotionLikeButton(liked:Boolean,onChange:(Boolean)->Unit,count:Int?=null,modifier:Modifier=Modifier,enabled:Boolean=true){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation;val rose=Color(0xFFE54869);val path=actionVector(heartData)
    val fill by animateFloatAsState(if(liked)1f else 0f,if(no)snap()else tween(if(liked)320 else 180,easing=MotionPhysics.easeOut),label="heart bloom")
    val dip=remember{Animatable(1f)};val burst=remember{Animatable(1f)};var previous by remember{mutableStateOf(liked)}
    LaunchedEffect(liked,no){
        val was=previous;previous=liked
        if(liked&&!was&&!no)coroutineScope{
            launch{dip.snapTo(.82f);dip.animateTo(1f,MotionPhysics.press())}
            launch{burst.snapTo(0f);burst.animateTo(1f,tween(600,easing=MotionPhysics.easeOut))}
        }
        if(no||!liked){dip.snapTo(1f);burst.snapTo(1f)}
    }
    val total=count?.plus(if(liked)1 else 0)
    ActionPill("Like",liked,{onChange(!liked)},modifier,enabled=enabled,iconOnly=count==null,borderColor=Color.Transparent,state=total?.toString()){
        Canvas(Modifier.size(18.dp)){
            scale(size.width/24f,size.height/24f,pivot=Offset.Zero){
                val center=Offset(12f,12f)
                if(burst.value<1f){
                    val p=burst.value;val fade=(1f-p).coerceIn(0f,1f);val radius=10f+13f*p
                    drawCircle(rose.copy(alpha=fade*.30f),radius,center,style=Stroke(1.5f))
                    repeat(7){i->val angle=2f*PI.toFloat()*i/7f;val direction=Offset(cos(angle),sin(angle))
                        drawLine(rose.copy(alpha=fade),center+direction*(radius+1.5f),center+direction*(radius+5f*(1f-p)),1.5f,StrokeCap.Round)}
                }
                scale(dip.value,dip.value,pivot=center){
                    actionOutline(path,if(liked)rose else c.muted)
                    if(fill>0f)scale(fill,fill,pivot=center){drawPath(path,rose);actionOutline(path,rose)}
                }
            }
        }
        total?.let{ActionRollingCount(it,if(liked)rose else c.muted)}
    }
}
@Composable fun MotionLockToggle(locked:Boolean,onChange:(Boolean)->Unit,modifier:Modifier=Modifier,showLabel:Boolean=true){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation;val path=actionVector(shackleData)
    val phase=remember{Animatable(1f)};val twist=remember{Animatable(0f)};var previous by remember{mutableStateOf(locked)}
    val filled by animateFloatAsState(if(locked)1f else 0f,if(no)snap()else tween(200,if(locked)300 else 0,MotionPhysics.easeOut),label="lock fill")
    LaunchedEffect(locked,no){
        val was=previous;previous=locked
        if(no){phase.snapTo(1f);twist.snapTo(0f)}
        else if(was!=locked)coroutineScope{
            launch{phase.snapTo(0f);phase.animateTo(1f,tween(if(locked)500 else 460,easing=LinearEasing))}
            launch{delay(340);twist.animateTo(if(locked)90f else -90f,tween(170,easing=MotionPhysics.easeInOut));twist.animateTo(0f,tween(170,easing=MotionPhysics.easeInOut))}
        }
    }
    val ink=if(locked)c.primary else c.muted
    ActionPill("Lock",locked,{onChange(!locked)},modifier,iconOnly=!showLabel,borderColor=if(locked)c.primary.copy(alpha=.3f)else c.borderStrong,fill=if(locked)c.primary.copy(alpha=.1f)else Color.Transparent){
        Canvas(Modifier.size(18.dp)){
            scale(size.width/24f,size.height/24f,pivot=Offset.Zero){
                val p=phase.value
                val steps=if(locked)floatArrayOf(0f,.42f,.7f,1f)else floatArrayOf(0f,.14f,.42f,1f)
                val y=actionInterpolate(p,steps,if(locked)floatArrayOf(-3.5f,-3.5f,1f,0f)else floatArrayOf(0f,.75f,-3.5f,-3.5f))
                val rotation=actionInterpolate(p,steps,if(locked)floatArrayOf(-34f,0f,0f,0f)else floatArrayOf(0f,0f,0f,-34f))
                translate(top=y){rotate(rotation,pivot=Offset(16f,11f)){actionOutline(path,ink)}}
                val knock=if(locked)actionInterpolate(p,floatArrayOf(0f,.62f,.78f,1f),floatArrayOf(0f,0f,.75f,0f))else 0f
                translate(top=knock){
                    drawRoundRect(ink.copy(alpha=filled),Offset(4.5f,11f),Size(15f,10f),CornerRadius(2f))
                    drawRoundRect(ink,Offset(4.5f,11f),Size(15f,10f),CornerRadius(2f),style=Stroke(2f))
                    rotate(twist.value,pivot=Offset(12f,16.5f)){drawLine(lerp(ink,c.background,filled),Offset(12f,15.25f),Offset(12f,17.75f),1.6f,StrokeCap.Round)}
                }
            }
        }
        if(showLabel)ActionRollingLabel(if(locked)"Locked"else"Unlocked",ink)
    }
}
@Composable fun MotionUpvoteButton(voted:Boolean,onChange:(Boolean)->Unit,count:Int,modifier:Modifier=Modifier,horizontal:Boolean=false){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation
    val fill by animateFloatAsState(if(voted)1f else 0f,if(no)snap()else tween(if(voted)340 else 240,easing=MotionPhysics.easeOut),label="vote rise")
    val interactions=remember{MutableInteractionSource()};val pressed by interactions.collectIsPressedAsState()
    val press by animateFloatAsState(if(pressed&&!no).93f else 1f,if(no)snap()else MotionPhysics.press(),label="vote press")
    val float=remember{Animatable(1f)};var previous by remember{mutableStateOf(voted)}
    LaunchedEffect(voted,no){val was=previous;previous=voted;if(voted&&!was&&!no){float.snapTo(0f);float.animateTo(1f,tween(600,easing=MotionPhysics.easeOut))}else if(no||!voted)float.snapTo(1f)}
    val shape=if(horizontal)CircleShape else RoundedCornerShape(16.dp)
    val ink=if(voted)c.onPrimary else c.foreground
    val total=count+if(voted)1 else 0
    val path=actionVector(arrowData)
    Box(modifier){
        Box(Modifier.scale(press).then(if(horizontal)Modifier.height(36.dp)else Modifier.widthIn(min=48.dp)).clip(shape)
            .border(1.dp,if(voted)c.primary else c.borderStrong,shape)
            .semantics{contentDescription="Upvote";stateDescription=total.toString()}
            .selectable(voted,interactionSource=interactions,indication=null,role=Role.Button){onChange(!voted)},contentAlignment=Alignment.Center){
            Box(Modifier.matchParentSize(),contentAlignment=Alignment.BottomCenter){Box(Modifier.fillMaxWidth().fillMaxHeight(fill.coerceIn(0f,1f)).background(c.primary))}
            val arrow:@Composable ()->Unit={
                Box(Modifier.size(18.dp).clipToBounds(),contentAlignment=Alignment.Center){
                    AnimatedContent(voted,transitionSpec={if(no)EnterTransition.None togetherWith ExitTransition.None else{
                        val sign=if(targetState)1 else -1
                        (slideInVertically(MotionPhysics.swap()){it*sign}) togetherWith(slideOutVertically(tween(160,easing=MotionPhysics.easeOut)){-it*sign})
                    }},label="vote arrow"){active->
                        Canvas(Modifier.size(18.dp)){scale(size.width/24f,size.height/24f,pivot=Offset.Zero){if(active)drawPath(path,ink);actionOutline(path,ink)}}
                    }
                }
            }
            if(horizontal)Row(Modifier.padding(start=10.dp,end=14.dp),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(6.dp)){arrow();ActionRollingCount(total,ink,true)}
            else Column(Modifier.padding(horizontal=10.dp,vertical=8.dp),horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(2.dp)){arrow();ActionRollingCount(total,ink,true)}
        }
        if(float.value<1f)Text("+1",Modifier.align(Alignment.TopCenter).offset(y=(-22).dp*float.value).alpha(1f-float.value),color=c.primary,fontSize=12.sp,fontWeight=FontWeight.Bold)
    }
}
private const val speakerData="M11 5L6 9H3v6h3l5 4V5z"
private const val innerWaveData="M15.5 8.5a5 5 0 0 1 0 7"
private const val outerWaveData="M18.5 5.5a9.5 9.5 0 0 1 0 13"
private val slashSegments=listOf(actionSegment(3,3,21,21))
@Composable fun MotionMuteToggle(muted:Boolean,onChange:(Boolean)->Unit,modifier:Modifier=Modifier){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation
    val speaker=actionVector(speakerData);val innerPath=actionVector(innerWaveData);val outerPath=actionVector(outerWaveData)
    val inner=remember{Animatable(if(muted)0f else 1f)};val outer=remember{Animatable(if(muted)0f else 1f)}
    val slash=remember{Animatable(if(muted)1f else 0f)};val recoil=remember{Animatable(0f)};val pump=remember{Animatable(1f)}
    val ripple=remember{Animatable(1f)};var previous by remember{mutableStateOf(muted)}
    LaunchedEffect(muted,no){
        val was=previous;previous=muted
        if(no){inner.snapTo(if(muted)0f else 1f);outer.snapTo(if(muted)0f else 1f);slash.snapTo(if(muted)1f else 0f);recoil.snapTo(0f);pump.snapTo(1f);ripple.snapTo(1f)}
        else if(was!=muted)coroutineScope{
            if(muted){
                launch{outer.animateTo(0f,tween(160,easing=MotionPhysics.easeIn))}
                launch{delay(70);inner.animateTo(0f,tween(160,easing=MotionPhysics.easeIn))}
                launch{delay(120);slash.animateTo(1f,tween(220,easing=MotionPhysics.easeOut))}
                launch{recoil.animateTo(-1.5f,tween(150,easing=MotionPhysics.easeOut));recoil.animateTo(0f,tween(150,easing=MotionPhysics.easeOut))}
                launch{ripple.snapTo(1f);pump.snapTo(1f)}
            }else{
                launch{slash.animateTo(0f,tween(160,easing=MotionPhysics.easeIn))}
                launch{delay(120);inner.animateTo(1f,MotionPhysics.press())}
                launch{delay(190);outer.animateTo(1f,MotionPhysics.press())}
                launch{delay(120);pump.animateTo(1.14f,tween(170,easing=MotionPhysics.easeOut));pump.animateTo(1f,tween(170,easing=MotionPhysics.easeOut))}
                launch{ripple.snapTo(0f);delay(200);ripple.animateTo(1f,tween(600,easing=MotionPhysics.easeOut))}
            }
        }
    }
    val ink=c.foreground
    ActionPill("Mute",muted,{onChange(!muted)},modifier,iconOnly=true,height=44.dp){
        Canvas(Modifier.size(20.dp)){
            scale(size.width/24f,size.height/24f,pivot=Offset.Zero){
                translate(left=recoil.value){scale(pump.value,pump.value,pivot=Offset(11f,12f)){actionOutline(speaker,ink)}}
                val parts=listOf(Triple(innerPath,15.5f,inner.value),Triple(outerPath,18.5f,outer.value))
                parts.forEach{(path,x,value)->
                    val v=value.coerceIn(0f,1f);if(v>0f)scale(.3f+.7f*v,.3f+.7f*v,pivot=Offset(x,12f)){actionOutline(path,ink.copy(alpha=v))}
                }
                val r=ripple.value;val a=actionInterpolate(r,floatArrayOf(0f,.3f,1f),floatArrayOf(0f,.5f,0f))
                if(a>0f)translate(left=4f*r){scale(1f+.18f*r,1f+.18f*r,pivot=Offset(18.5f,12f)){actionOutline(outerPath,ink.copy(alpha=a))}}
                actionDrawSegments(slashSegments,slash.value,c.background,5.5f)
                actionDrawSegments(slashSegments,slash.value,ink,2f)
            }
        }
    }
}

private val plusSegments=listOf(actionSegment(12,5,12,19),actionSegment(5,12,19,12))
@Composable fun MotionFollowButton(following:Boolean,onChange:(Boolean)->Unit,modifier:Modifier=Modifier){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation
    var phase by remember{mutableIntStateOf(0)};var previous by remember{mutableStateOf(following)}
    val draw=remember{Animatable(if(following)1f else 0f)}
    LaunchedEffect(following,no){
        val change=following!=previous;previous=following
        if(following&&change&&!no){
            phase=1;draw.snapTo(0f);delay(700)
            phase=2;coroutineScope{launch{delay(40);draw.animateTo(1f,tween(260,easing=MotionPhysics.easeOut))};delay(480)}
            phase=0
        }else{phase=0;draw.snapTo(if(following)1f else 0f)}
    }
    val circle=phase!=0
    val text=if(following)"Following"else"Follow"
    // Native animateContentSize morphs the actual laid-out pill. Fix the
    // Text node's own width, not just its parent: its paragraph can exceed
    // an integer intrinsic width even when the complete line is laid out.
    // Round the actual resolved paragraph/glyph width up with a raster guard.
    val labelStyle=LocalTextStyle.current.merge(TextStyle(fontSize=14.sp,lineHeight=20.sp,fontWeight=FontWeight.SemiBold,
        fontFamily=FontFamily.SansSerif,letterSpacing=0.sp,platformStyle=PlatformTextStyle(includeFontPadding=true)))
    val density=LocalDensity.current;val measure=rememberTextMeasurer()
    val layout=measure.measure(text,style=labelStyle,maxLines=1,softWrap=false)
    val requiredPixels=ceil(maxOf(layout.size.width.toFloat(),layout.multiParagraph.width,layout.getBoundingBox(text.lastIndex).right)).toInt()+4
    val labelWidth=with(density){requiredPixels.toDp()}
    val opacity by animateFloatAsState(if(circle)0f else 1f,if(no)snap()else tween(if(circle)120 else 160,if(circle)0 else 80,MotionPhysics.easeOut),label="follow label")
    val solid=!following||circle;val ink=if(solid)c.onPrimary else c.foreground
    val interactions=remember{MutableInteractionSource()};val pressed by interactions.collectIsPressedAsState()
    val scale by animateFloatAsState(if(pressed&&!no).93f else 1f,if(no)snap()else MotionPhysics.press(),label="follow press")
    Box(Modifier.scale(scale).then(modifier).clip(CircleShape)
        .background(if(solid)c.primary else Color.Transparent).then(if(solid)Modifier else Modifier.border(1.dp,c.borderStrong,CircleShape))
        .semantics{contentDescription="Follow";stateDescription=if(following)"Following"else"Not following"}
        .selectable(following,interactionSource=interactions,indication=null,role=Role.Button){onChange(!following)}
        .animateContentSize(animationSpec=if(no)snap()else MotionPhysics.layout(),alignment=Alignment.Center),contentAlignment=Alignment.Center){
        Row(Modifier.defaultMinSize(minWidth=36.dp,minHeight=36.dp)
            .padding(start=10.dp,end=if(circle)10.dp else 14.dp,top=6.dp,bottom=6.dp),
            verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(6.dp)){
            Box(Modifier.size(16.dp),contentAlignment=Alignment.Center){
                when(phase){
                    1->CircularProgressIndicator(Modifier.fillMaxSize(),color=ink,strokeWidth=2.dp)
                    else->Canvas(Modifier.fillMaxSize()){scale(size.width/24f,size.height/24f,pivot=Offset.Zero){
                        actionDrawSegments(if(following)standardCheck else plusSegments,if(following)draw.value else 1f,ink,2.5f)
                    }}
                }
            }
            if(!circle)Text(text,Modifier.requiredWidth(labelWidth).alpha(opacity),
                color=ink,style=labelStyle,maxLines=1,softWrap=false)
        }
    }
}
@Composable fun MotionCopyButton(onCopy:suspend ()->Unit,modifier:Modifier=Modifier,showLabel:Boolean=true,timeout:Long=1600){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation
    var copied by remember{mutableStateOf(false)};var busy by remember{mutableStateOf(false)};var request by remember{mutableIntStateOf(0)}
    val callback by rememberUpdatedState(onCopy)
    val draw=remember{Animatable(0f)}
    LaunchedEffect(request){
        if(request>0){
            busy=true;copied=false;draw.snapTo(0f)
            try{
                callback()
                copied=true;busy=false
                coroutineScope{
                    launch{if(no)draw.snapTo(1f)else{delay(60);draw.animateTo(1f,tween(280,easing=MotionPhysics.easeOut))}}
                    delay(timeout.coerceAtLeast(0L))
                }
                copied=false
            }catch(cancelled:CancellationException){throw cancelled}catch(_:Exception){copied=false}
            finally{busy=false}
        }
    }
    val face by animateFloatAsState(if(copied)1f else 0f,if(no)snap()else tween(120,easing=MotionPhysics.easeOut),label="copy face")
    val outline=actionVector("M15.5 5.5v-.5A2 2 0 0 0 13.5 3h-8.5A2 2 0 0 0 3 5v8.5a2 2 0 0 0 2 2h.5")
    val current=if(copied)c.success else c.muted
    ActionPill(if(copied)"Copied"else"Copy",copied,{request++},modifier,enabled=!busy,iconOnly=!showLabel,borderColor=if(copied)c.success.copy(alpha=.3f)else c.borderStrong,fill=if(copied)c.success.copy(alpha=.1f)else Color.Transparent){
        Canvas(Modifier.size(16.dp)){
            scale(size.width/24f,size.height/24f,pivot=Offset.Zero){
                if(face<1f)scale(1f-.25f*face,1f-.25f*face,pivot=Offset(12f,12f)){
                    val ink=c.muted.copy(alpha=1f-face)
                    drawRoundRect(ink,Offset(8.5f,8.5f),Size(12f,12f),CornerRadius(2.5f),style=Stroke(2f))
                    actionOutline(outline,ink)
                }
                if(face>0f)scale(.75f+.25f*face,.75f+.25f*face,pivot=Offset(12f,12f)){actionDrawSegments(standardCheck,draw.value,c.success.copy(alpha=face),2.5f)}
            }
        }
        if(showLabel)ActionRollingLabel(if(copied)"Copied"else"Copy",current)
    }
}

private const val bellData="M6 8a6 6 0 0 1 12 0c0 7 3 9 3 9H3s3-2 3-9"
private const val clapperData="M10.3 21a1.94 1.94 0 0 0 3.4 0"
private const val bellLeftData="M3.5 3.5A9 9 0 0 0 1.5 9"
private const val bellRightData="M20.5 3.5A9 9 0 0 1 22.5 9"
@Composable fun MotionNotificationBell(count:Int,onChange:(Int)->Unit,modifier:Modifier=Modifier,max:Int=9){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation
    val bell=actionVector(bellData);val clapper=actionVector(clapperData);val left=actionVector(bellLeftData);val right=actionVector(bellRightData)
    val angle=remember{Animatable(0f)};val clapperX=remember{Animatable(0f)};val wave=remember{Animatable(1f)};val bump=remember{Animatable(1f)}
    var previous by remember{mutableIntStateOf(count)};var lastCount by remember{mutableIntStateOf(count.coerceAtLeast(1))}
    LaunchedEffect(count,no){
        val was=previous;previous=count
        if(count>0)lastCount=count
        if(no){angle.snapTo(0f);clapperX.snapTo(0f);wave.snapTo(1f);bump.snapTo(1f)}
        else if(count!=was)coroutineScope{
            if(count>was){
                launch{angle.snapTo(0f);angle.animateTo(0f,keyframes{durationMillis=800;0f at 0;18f at 133;(-14f) at 267;10f at 400;(-6f) at 533;3f at 667;0f at 800})}
                launch{clapperX.snapTo(0f);clapperX.animateTo(0f,keyframes{durationMillis=800;0f at 0;(-2.5f) at 160;2.2f at 320;(-1.4f) at 480;.8f at 640;0f at 800})}
                launch{wave.snapTo(0f);wave.animateTo(1f,tween(600,easing=MotionPhysics.easeOut))}
                launch{bump.animateTo(1.18f,tween(160,easing=MotionPhysics.easeOut));bump.animateTo(1f,tween(160,easing=MotionPhysics.easeOut))}
            }else if(count==0){
                launch{angle.animateTo(0f,keyframes{durationMillis=400;0f at 0;(-7f) at 133;3f at 267;0f at 400})}
                launch{wave.snapTo(1f);clapperX.snapTo(0f)}
            }
        }
    }
    val presence by animateFloatAsState(if(count>0)1f else 0f,if(no)snap()else if(count>0)MotionPhysics.swap()else tween(180,easing=MotionPhysics.easeIn),label="unread badge")
    Box(modifier){
        ActionPill(if(count>0)"Notifications, $count unread"else"Notifications",count>0,{if(count>0)onChange(0)},iconOnly=true,height=44.dp){
            Canvas(Modifier.size(22.dp)){
                scale(size.width/24f,size.height/24f,pivot=Offset.Zero){
                    rotate(angle.value,pivot=Offset(12f,3f)){actionOutline(bell,c.foreground);translate(left=clapperX.value){actionOutline(clapper,c.foreground)}}
                    val p=wave.value;val alpha=actionInterpolate(p,floatArrayOf(0f,.3f,1f),floatArrayOf(0f,.65f,0f))
                    if(alpha>0f){actionOutline(left,c.primary.copy(alpha=alpha));actionOutline(right,c.primary.copy(alpha=alpha))}
                }
            }
        }
        if(presence>.01f)Box(Modifier.align(Alignment.TopEnd).offset(x=2.dp,y=(-2).dp).scale(presence.coerceAtLeast(0f)*bump.value).alpha(presence.coerceIn(0f,1f))
            .sizeIn(minWidth=18.dp,minHeight=18.dp).clip(CircleShape).background(Color(0xFFE54869)).padding(horizontal=4.dp),contentAlignment=Alignment.Center){
            Text(if(lastCount>max)"${max}+"else lastCount.toString(),color=Color.White,fontSize=11.sp,fontWeight=FontWeight.SemiBold)
        }
    }
}
