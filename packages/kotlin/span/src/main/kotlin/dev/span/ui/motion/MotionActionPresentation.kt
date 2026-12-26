package dev.span.ui.motion

import androidx.compose.animation.*
import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.scale
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.*
import androidx.compose.ui.graphics.drawscope.*
import androidx.compose.ui.graphics.vector.PathParser
import androidx.compose.ui.platform.LocalViewConfiguration
import androidx.compose.ui.platform.ViewConfiguration
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

/** Shared native action presentation. Vector paths and timing constants adapted from MIT
 * beUI Native commit 2398ef944a08417486b57e2882cb7d887a8b1c3e; see NOTICE. */
@Composable internal fun ActionPill(
    name:String,selected:Boolean,onClick:()->Unit,modifier:Modifier=Modifier,
    enabled:Boolean=true,iconOnly:Boolean=false,height:Dp=36.dp,borderColor:Color=MotionTheme.colors.borderStrong,
    fill:Color=Color.Transparent,state:String?=null,content:@Composable RowScope.()->Unit
){
    val no=MotionTheme.disableAnimation
    val interactions=remember{MutableInteractionSource()};val pressed by interactions.collectIsPressedAsState()
    val scale by animateFloatAsState(if(pressed&&enabled&&!no).93f else 1f,if(no)snap()else MotionPhysics.press(),label="action press")
    val config=LocalViewConfiguration.current
    val extended=remember(config){object:ViewConfiguration by config{override val minimumTouchTargetSize=DpSize(48.dp,48.dp)}}
    CompositionLocalProvider(LocalViewConfiguration provides extended){
        Row(Modifier.scale(scale).then(modifier).height(height).then(if(iconOnly)Modifier.width(height)else Modifier)
            .alpha(if(enabled)1f else .5f).background(fill,CircleShape)
            .then(if(borderColor!=Color.Transparent)Modifier.border(1.dp,borderColor,CircleShape)else Modifier)
            .semantics{contentDescription=name;state?.let{stateDescription=it}}
            .selectable(selected,interactionSource=interactions,indication=null,enabled=enabled,role=Role.Button,onClick=onClick)
            .padding(start=if(iconOnly)0.dp else 12.dp,end=if(iconOnly)0.dp else 14.dp),
            verticalAlignment=Alignment.CenterVertically,horizontalArrangement=if(iconOnly)Arrangement.Center else Arrangement.spacedBy(6.dp),content=content)
    }
}
@Composable internal fun ActionRollingLabel(text:String,color:Color,semibold:Boolean=false){
    val no=MotionTheme.disableAnimation
    AnimatedContent(text,transitionSpec={if(no)EnterTransition.None togetherWith ExitTransition.None else
        (fadeIn(tween(160))+slideInVertically(tween(180)){it/2}) togetherWith(fadeOut(tween(120))+slideOutVertically(tween(160)){-it/2})},label="native action label"){
        Text(it,color=color,fontSize=14.sp,fontWeight=if(semibold)FontWeight.SemiBold else FontWeight.Medium)
    }
}
@Composable internal fun ActionRollingCount(count:Int,color:Color,semibold:Boolean=false){
    val no=MotionTheme.disableAnimation
    AnimatedContent(count,transitionSpec={if(no)EnterTransition.None togetherWith ExitTransition.None else{
        val direction=if(targetState>=initialState)1 else -1
        (fadeIn(tween(150))+slideInVertically(tween(180)){it*direction}) togetherWith(fadeOut(tween(160))+slideOutVertically(tween(180)){-it*direction})
    }},label="actual action count"){Text(it.toString(),color=color,fontSize=14.sp,fontWeight=if(semibold)FontWeight.SemiBold else FontWeight.Medium)}
}
internal data class ActionSegment(val a:Offset,val b:Offset)
internal fun actionSegment(x1:Int,y1:Int,x2:Int,y2:Int)=ActionSegment(Offset(x1.toFloat(),y1.toFloat()),Offset(x2.toFloat(),y2.toFloat()))
@Composable internal fun actionVector(path:String):Path=remember(path){PathParser().parsePathString(path).toPath()}
internal fun DrawScope.actionOutline(path:Path,color:Color,width:Float=2f){drawPath(path,color,style=Stroke(width,cap=StrokeCap.Round,join=StrokeJoin.Round))}
internal fun DrawScope.actionDrawSegments(segments:List<ActionSegment>,progress:Float,color:Color,width:Float){
    val length=segments.map{(it.b-it.a).getDistance()}
    var remaining=length.sum()*progress.coerceIn(0f,1f)
    segments.forEachIndexed{i,segment->
        val fraction=(remaining/length[i]).coerceIn(0f,1f)
        if(fraction>0f)drawLine(color,segment.a,segment.a+(segment.b-segment.a)*fraction,width,StrokeCap.Round)
        remaining-=length[i]
    }
}
internal fun actionInterpolate(value:Float,steps:FloatArray,values:FloatArray):Float{
    val t=value.coerceIn(steps.first(),steps.last())
    val i=(steps.indexOfLast{it<=t}).coerceAtMost(steps.lastIndex-1)
    val p=(t-steps[i])/(steps[i+1]-steps[i])
    return values[i]+(values[i+1]-values[i])*p
}
