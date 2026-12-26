package dev.span.ui.motion

import androidx.compose.animation.*
import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.*
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.*
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.clipRect
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.semantics.*
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.delay
import kotlin.math.*
import java.util.Locale

@Composable fun MotionNumber(value:Double,modifier:Modifier=Modifier,decimals:Int=0){
    val no=MotionTheme.disableAnimation;val n by animateFloatAsState(value.toFloat(),if(no)snap()else MotionPhysics.swap(),label="number")
    MotionText(String.format(Locale.ROOT,"%."+decimals.coerceIn(0,8)+"f",n),modifier,size=20)
}
@Composable fun MotionNumberTicker(value:Double,modifier:Modifier=Modifier,decimals:Int=0)=MotionNumber(value,modifier,decimals)
@Composable fun MotionTextReveal(text:String,modifier:Modifier=Modifier,splitChar:Boolean=false){
    val no=MotionTheme.disableAnimation;var visible by remember(text){mutableIntStateOf(if(no)text.length else 0)}
    LaunchedEffect(text,no){if(no)visible=text.length else{visible=0;val chunks=if(splitChar)text.map{it.toString()}else text.split(" ");for(chunk in chunks){visible=(visible+chunk.length+if(splitChar)0 else 1).coerceAtMost(text.length);delay(90)}}}
    MotionText(text.take(visible),modifier.clearAndSetSemantics{contentDescription=text},size=22)
}
@Composable fun MotionTextCascade(text:String,modifier:Modifier=Modifier){
    val no=MotionTheme.disableAnimation
    AnimatedContent(text,modifier,transitionSpec={if(no)fadeIn(tween(0)) togetherWith fadeOut(tween(0)) else (fadeIn(tween(150))+slideInVertically{it}) togetherWith (fadeOut(tween(140))+slideOutVertically{-it})},label="cascade"){MotionText(it,size=22)}
}
@Composable fun MotionTextScramble(text:String,modifier:Modifier=Modifier){
    val no=MotionTheme.disableAnimation;var display by remember{mutableStateOf(text)};var last by remember{mutableStateOf(text)}
    LaunchedEffect(text,no){if(no||last==text){display=text}else{repeat(20){step->display=text.mapIndexed{i,ch->if(i<text.length*step/20||ch.isWhitespace())ch else "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"[(i*13+step*7)%36]}.joinToString("");delay(28)};display=text};last=text}
    MotionText(display,modifier.clearAndSetSemantics{contentDescription=text},size=20)
}
@Composable fun MotionTextShimmer(text:String,modifier:Modifier=Modifier){
    val no=MotionTheme.disableAnimation;val c=MotionTheme.colors
    val phase=if(no)0f else{val transition=rememberInfiniteTransition(label="shimmer");val f by transition.animateFloat(0f,1f,infiniteRepeatable(tween(2500),RepeatMode.Reverse),label="highlight");f}
    MotionText(text,modifier,color=lerp(c.muted,c.foreground,phase),size=18)
}
@Composable fun MotionChromaticTextReveal(prefix:String,words:List<String>){
    val no=MotionTheme.disableAnimation;var index by remember{mutableIntStateOf(0)}
    LaunchedEffect(words,no){if(!no&&words.isNotEmpty())while(true){delay(2000);index=(index+1)%words.size}}
    Row(horizontalArrangement=Arrangement.spacedBy(5.dp)){MotionText(prefix,size=18);MotionTextReveal(words.getOrElse(index){""})}
}
@Composable fun MotionAnimatedBadge(label:String,status:String="neutral",modifier:Modifier=Modifier,small:Boolean=false){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation;val target=when(status){"success"->c.success;"danger"->c.destructive;"warning"->c.warning;"info","loading"->c.primary;else->c.foreground}
    val tone by animateColorAsState(target,if(no)snap()else tween(300),label="badge tone")
    Row(modifier.height(if(small)24.dp else 32.dp).clip(CircleShape).background(tone.copy(alpha=.12f)).animateContentSize(if(no)snap()else MotionPhysics.layout()).padding(horizontal=10.dp),horizontalArrangement=Arrangement.spacedBy(5.dp),verticalAlignment=Alignment.CenterVertically){
        if(status=="loading")CircularProgressIndicator(Modifier.size(14.dp),color=tone,strokeWidth=2.dp)else MotionText(if(status=="success")"✓" else "•",color=tone)
        AnimatedContent(label,label="badge roll"){MotionText(it,color=tone)}
    }
}
@Composable fun MotionDonut(value:Float,modifier:Modifier=Modifier,label:String="Progress",sizeDp:Int=140){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation;val f by animateFloatAsState(value.coerceIn(0f,1f),if(no)snap()else MotionPhysics.glide(),label="donut")
    Box(modifier.size(sizeDp.dp).semantics{progressBarRangeInfo=ProgressBarRangeInfo(value.coerceIn(0f,1f),0f..1f);contentDescription=label},contentAlignment=Alignment.Center){
        Canvas(Modifier.fillMaxSize().padding(10.dp)){drawArc(c.borderStrong,0f,360f,false,style=Stroke(12.dp.toPx(),cap=StrokeCap.Round));drawArc(c.primary,-90f,360*f,false,style=Stroke(12.dp.toPx(),cap=StrokeCap.Round))}
        MotionText("${(value*100).toInt()}%",size=22)
    }
}
@Composable private fun MotionChart(values:List<Float>,modifier:Modifier,interactive:Boolean,onPoint:(Int)->Unit){
    val c=MotionTheme.colors;var selected by remember{mutableIntStateOf(-1)}
    val data=values.ifEmpty{listOf(0f)};val lo=data.minOrNull()?:0f;val hi=data.maxOrNull()?:1f;val range=(hi-lo).coerceAtLeast(.01f)
    Canvas(modifier.fillMaxWidth().height(if(interactive)160.dp else 52.dp).then(if(interactive)Modifier.pointerInput(data){detectTapGestures{p->selected=((p.x/size.width)*(data.size-1)).roundToInt().coerceIn(data.indices);onPoint(selected)}}else Modifier)){
        val pts=data.mapIndexed{i,v->Offset(size.width*i/(data.size-1).coerceAtLeast(1),size.height-8.dp.toPx()-(size.height-16.dp.toPx())*(v-lo)/range)}
        pts.zipWithNext().forEach{(a,b)->drawLine(c.primary,a,b,strokeWidth=2.dp.toPx(),cap=StrokeCap.Round)}
        if(interactive&&selected in pts.indices){val p=pts[selected];drawLine(c.muted,p.copy(y=0f),p.copy(y=size.height),1.dp.toPx());drawCircle(c.primary,5.dp.toPx(),p)}
    }
}
@Composable fun MotionLineChart(values:List<Float>,modifier:Modifier=Modifier,onPoint:(Int)->Unit={})=MotionChart(values,modifier,true,onPoint)
@Composable fun MotionSparkline(values:List<Float>,modifier:Modifier=Modifier)=MotionChart(values,modifier,false,{})
@Composable fun MotionConfetti(trigger:Int,modifier:Modifier=Modifier,colors:List<Color> = listOf(MotionTheme.colors.primary,MotionTheme.colors.success,MotionTheme.colors.warning,MotionTheme.colors.destructive)){
    val no=MotionTheme.disableAnimation;val f=remember{Animatable(1f)}
    LaunchedEffect(trigger){if(trigger>0&&!no){f.snapTo(0f);f.animateTo(1f,tween(1400,easing=LinearEasing))}}
    Canvas(modifier.fillMaxWidth().height(120.dp)){val p=f.value;if(p<1f)repeat(40){i->val a=i*2.39996f;val speed=30f+(i%8)*12f;val off=Offset(cos(a)*speed*p,sin(a)*speed*p+size.height*p*p*.55f);drawRect(colors[i%colors.size].copy(alpha=1-p),center+off,Size(6.dp.toPx(),9.dp.toPx()))}}
}
@Composable fun MotionLoader(variant:String="dots",modifier:Modifier=Modifier){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation;val phase=if(no)0f else{val t=rememberInfiniteTransition(label="loader");val p by t.animateFloat(0f,1f,infiniteRepeatable(tween(1000,easing=LinearEasing)),label="phase");p}
    Canvas(modifier.size(48.dp)){repeat(if(variant=="ring")12 else 3){i->val a=phase*6.283f+i*6.283f/(if(variant=="ring")12 else 3);val pos=if(variant=="ring")center+Offset(cos(a)*size.width*.32f,sin(a)*size.height*.32f)else Offset(size.width*(i+1)/4f,center.y+sin(a)*size.height*.13f);drawCircle(c.primary.copy(alpha=.45f+.55f*(i+1)/(if(variant=="ring")12 else 3)),4.dp.toPx(),pos)}}
}
@Composable fun MotionVoiceOrb(activity:Float,modifier:Modifier=Modifier,active:Boolean=true,onClick:(()->Unit)?=null){
    val no=MotionTheme.disableAnimation;val level by animateFloatAsState(activity.coerceIn(0f,1f),if(no)snap()else MotionPhysics.glide(),label="voice level")
    var time by remember{mutableFloatStateOf(0f)}
    LaunchedEffect(active,no){if(active&&!no)while(true){delay(16);time+=.016f*(1+level*.6f)}}
    val c=MotionTheme.colors
    Canvas(modifier.size(180.dp).then(if(onClick!=null)Modifier.clickable(onClick=onClick)else Modifier).semantics{contentDescription="Listening"}){
        val r=size.minDimension*.42f;val p=Path();for(i in 0..100){val a=i*2*PI.toFloat()/100;val d=r*(1+(if(no)0f else .025f+level*.04f)*sin(6*a+time));val q=center+Offset(cos(a)*d,sin(a)*d);if(i==0)p.moveTo(q.x,q.y)else p.lineTo(q.x,q.y)};p.close()
        drawPath(p,Brush.radialGradient(listOf(Color(0xFFD8F4FF),c.primary,Color(0xFF073D85)),center+Offset(sin(time)*r*.45f,-r*.35f),r*1.6f))
        repeat(5){i->drawCircle(Color.White.copy(alpha=.07f),r*(.75f+i*.05f),center+Offset(sin(time+i)*r*.14f,cos(time+i)*r*.13f),style=Stroke(2.dp.toPx()))}
    }
}
@Composable fun MotionBeforeAfter(value:Float,onChange:(Float)->Unit,modifier:Modifier=Modifier,before:DrawScopeContent,after:DrawScopeContent,onCommit:(Float)->Unit={}){
    val c=MotionTheme.colors;var last by remember{mutableFloatStateOf(value)}
    Canvas(modifier.fillMaxWidth().aspectRatio(1.5f).clip(RoundedCornerShape(14.dp)).semantics{progressBarRangeInfo=ProgressBarRangeInfo(value,0f..100f);setProgress{onChange(it);true};contentDescription="Before and after"}.pointerInput(Unit){detectTapGestures{last=it.x/size.width*100;onChange(last);onCommit(last)}}.pointerInput(Unit){detectDragGestures(onDragEnd={onCommit(last)}){change,_->last=(change.position.x/size.width*100).coerceIn(0f,100f);onChange(last);change.consume()}}){
        after();val divider=size.width*value.coerceIn(0f,100f)/100
        clipRect(right=divider){before()};drawLine(Color.White,Offset(divider,0f),Offset(divider,size.height),2.dp.toPx());drawCircle(c.primary,14.dp.toPx(),Offset(divider.coerceIn(14.dp.toPx(),size.width-14.dp.toPx()),center.y));drawLine(Color.White,Offset(divider-5.dp.toPx(),center.y),Offset(divider+5.dp.toPx(),center.y),2.dp.toPx())
    }
}
typealias DrawScopeContent = androidx.compose.ui.graphics.drawscope.DrawScope.()->Unit
