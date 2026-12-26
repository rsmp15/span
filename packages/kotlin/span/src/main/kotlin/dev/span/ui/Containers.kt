package dev.span.ui

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

enum class SpanSurfaceVariant{Default,Secondary,Tertiary}
@Composable fun SpanSurface(modifier:Modifier=Modifier,variant:SpanSurfaceVariant=SpanSurfaceVariant.Default,radius:Dp=20.dp,content:@Composable ()->Unit){
    val c=SpanTheme.colors
    Surface(modifier,shape=RoundedCornerShape(radius),color=when(variant){SpanSurfaceVariant.Default->c.surface;SpanSurfaceVariant.Secondary->c.secondary;SpanSurfaceVariant.Tertiary->c.tertiary},contentColor=c.foreground,border=BorderStroke(1.dp,c.border),content=content)
}
@Composable fun SpanCard(modifier:Modifier=Modifier,title:String?=null,description:String?=null,content:@Composable ColumnScope.()->Unit={}){
    SpanSurface(modifier.fillMaxWidth()){Column(Modifier.padding(16.dp),verticalArrangement=Arrangement.spacedBy(8.dp)){
        title?.let{SpanText(it,weight=androidx.compose.ui.text.font.FontWeight.SemiBold,size=18)}
        description?.let{SpanDescription(it)}
        content()
    }}
}
@Composable fun SpanAccordion(title:String,expanded:Boolean,onExpandedChange:(Boolean)->Unit,modifier:Modifier=Modifier,enabled:Boolean=true,content:@Composable ()->Unit){
    SpanSurface(modifier.fillMaxWidth()){
        Column{
            Row(Modifier.fillMaxWidth().clickable(enabled=enabled,role=Role.Button){onExpandedChange(!expanded)}.padding(16.dp),verticalAlignment=Alignment.CenterVertically){
                SpanText(title,Modifier.weight(1f),weight=androidx.compose.ui.text.font.FontWeight.Medium)
                SpanText(if(expanded)"−" else "+")
            }
            AnimatedVisibility(expanded){Box(Modifier.padding(start=16.dp,end=16.dp,bottom=16.dp)){content()}}
        }
    }
}
@Composable fun SpanSeparator(modifier:Modifier=Modifier,vertical:Boolean=false){
    Box(modifier.then(if(vertical)Modifier.width(1.dp).height(36.dp)else Modifier.fillMaxWidth().height(1.dp)).background(SpanTheme.colors.separator.copy(alpha=.5f)))
}
@Composable fun SpanListGroup(items:List<SpanOption>,modifier:Modifier=Modifier,onItemClick:((String)->Unit)?=null){
    SpanSurface(modifier.fillMaxWidth()){
        Column{
            items.forEachIndexed{index,item->
                if(index>0)SpanSeparator(Modifier.padding(horizontal=16.dp))
                Row(Modifier.fillMaxWidth().clickable(enabled=item.enabled&&onItemClick!=null){onItemClick?.invoke(item.id)}.padding(16.dp),verticalAlignment=Alignment.CenterVertically){
                    Column(Modifier.weight(1f)){SpanText(item.label);item.description?.let{SpanDescription(it)}}
                    if(onItemClick!=null)SpanText("›",color=SpanTheme.colors.muted)
                }
            }
        }
    }
}
@Composable fun SpanGlassView(modifier:Modifier=Modifier,content:@Composable ()->Unit){
    val c=SpanTheme.colors;val shape=RoundedCornerShape(20.dp)
    // Compose fallback: translucent surface; not platform-native optical blur.
    Box(modifier.clip(shape).background(c.surface.copy(alpha=.72f)).border(1.dp,c.border.copy(alpha=.7f),shape).padding(16.dp)){content()}
}
@Composable fun SpanThemeBackground(modifier:Modifier=Modifier,content:@Composable ()->Unit){
    Box(modifier.background(SpanTheme.colors.background)){content()}
}
@Composable fun SpanScrollShadow(modifier:Modifier=Modifier,height:Dp=200.dp,content:@Composable ColumnScope.()->Unit){
    val c=SpanTheme.colors;val state=rememberScrollState()
    Box(modifier.height(height)){
        Column(Modifier.fillMaxSize().verticalScroll(state),content=content)
        if(state.canScrollBackward)Box(Modifier.align(Alignment.TopCenter).fillMaxWidth().height(20.dp).background(Brush.verticalGradient(listOf(c.background,Color.Transparent))))
        if(state.canScrollForward)Box(Modifier.align(Alignment.BottomCenter).fillMaxWidth().height(20.dp).background(Brush.verticalGradient(listOf(Color.Transparent,c.background))))
    }
}
@Composable fun SpanSkeleton(modifier:Modifier=Modifier,height:Dp=16.dp,animated:Boolean=true){
    val c=SpanTheme.colors
    val alpha=if(animated){val infinite=rememberInfiniteTransition(label="skeleton");val a by infinite.animateFloat(.45f,.9f,infiniteRepeatable(tween(900),RepeatMode.Reverse),label="pulse");a}else .7f
    Box(modifier.height(height).clip(RoundedCornerShape(8.dp)).background(c.default.copy(alpha=alpha)))
}
@Composable fun SpanSkeletonGroup(modifier:Modifier=Modifier,count:Int=3,animated:Boolean=true){
    Column(modifier,verticalArrangement=Arrangement.spacedBy(8.dp)){repeat(count){i->SpanSkeleton(Modifier.fillMaxWidth(if(i==count-1).65f else 1f),animated=animated)}}
}
@Composable fun SpanSpinner(modifier:Modifier=Modifier,size:Dp=24.dp){
    CircularProgressIndicator(modifier.size(size),color=SpanTheme.colors.accent,strokeWidth=2.dp)
}
