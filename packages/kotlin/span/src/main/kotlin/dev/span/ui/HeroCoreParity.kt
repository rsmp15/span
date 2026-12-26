package dev.span.ui

import androidx.compose.animation.*
import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.*
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.*
import androidx.compose.ui.graphics.drawscope.*
import androidx.compose.ui.graphics.vector.PathParser
import androidx.compose.ui.platform.LocalViewConfiguration
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.ViewConfiguration
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.PlatformTextStyle
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.*
import kotlin.math.sqrt

/**
 * HeroUI Native 13a45304e1996711ab0dc15f700d24d2027a5b6a motion defaults.
 * Apache 2.0, upstream attribution in NOTICE. Compose springs normalize
 * mass to one: k'=k/m, damping ratio=c/(2√km). Device render comparison
 * remains the authority for actual frame-level equivalence.
 */
object SpanHeroTiming {
    val Default = Easing { t -> if(t<.5f)2*t*t else 1-2*(1-t)*(1-t) }
    val Ease = CubicBezierEasing(.42f,0f,1f,1f)
    val EaseOut = Easing { t -> 1f-Ease.transform(1f-t) }
    val EaseInOut = Easing { t -> if(t<.5f)Ease.transform(2*t)/2 else 1-Ease.transform(2-2*t)/2 }
    val ExpOut = Easing { t -> if(t==1f)1f else 1f-pow(2f,-10f*t) }
    fun ratio(stiffness:Float,damping:Float,mass:Float)=damping/(2*sqrt(stiffness*mass))
    fun <T> physical(stiffness:Float,damping:Float,mass:Float,threshold:T?=null):SpringSpec<T> =
        spring(dampingRatio=ratio(stiffness,damping,mass),stiffness=stiffness/mass,visibilityThreshold=threshold)
}
private fun pow(base:Float,power:Float)=Math.pow(base.toDouble(),power.toDouble()).toFloat()
data class SpanHeroSpring(val damping:Float,val stiffness:Float,val mass:Float){
    fun <T> spec(threshold:T?=null)=SpanHeroTiming.physical(stiffness,damping,mass,threshold)
}
private val accordionLayout=SpanHeroSpring(140f,1600f,4f)
private val accordionIndicator=SpanHeroSpring(140f,1000f,4f)

enum class SpanAccordionVariant { Default, Surface }
enum class SpanAccordionSelection { Single, Multiple }
enum class SpanAccordionEnter { Fade, FromRight, FromLeft, Zoom }

data class SpanAccordionEntry(
    val id:String,
    val title:String,
    val enabled:Boolean=true,
    val leading:@Composable (() -> Unit)?=null,
    val leadingSpacing:Dp=12.dp,
    val titleContent:@Composable ((Modifier)->Unit)?=null,
    val accessibilityLabel:String?=null,
    val indicator:@Composable ((Boolean)->Unit)?=null,
    val indicatorSpring:SpanHeroSpring=accordionIndicator,
    val entering:SpanAccordionEnter=SpanAccordionEnter.Fade,
    val enteringDelayMillis:Int=0,
    val enteringDurationMillis:Int=200,
    val content:@Composable ()->Unit
)

@Composable internal fun HeroText(text:String,modifier:Modifier=Modifier,color:Color=SpanTheme.colors.foreground,
    size:Int=16,line:Int=24,weight:FontWeight=FontWeight.Normal){
    Text(text,modifier,color=color,style=TextStyle(fontFamily=FontFamily.SansSerif,fontWeight=weight,fontSize=size.sp,lineHeight=line.sp,
        letterSpacing=0.sp,platformStyle=PlatformTextStyle(includeFontPadding=true)))
}

/** The exact upstream licensed SVG path, rendered as native Compose vector geometry. */
@Composable fun SpanHeroSvgPath(pathData:String,viewBox:Float,size:Dp,modifier:Modifier=Modifier,color:Color=SpanTheme.colors.foreground){
    val path=remember(pathData){PathParser().parsePathString(pathData).toPath().apply{fillType=PathFillType.EvenOdd}}
    Canvas(modifier.size(size)){scale(this.size.width/viewBox,this.size.height/viewBox,pivot=Offset.Zero){drawPath(path,color)}}
}
private const val chevronPath="M4.455 8.205a1.125 1.125 0 0 1 1.59 0L12 14.16l5.955-5.955a1.125 1.125 0 1 1 1.59 1.59l-6.75 6.75a1.125 1.125 0 0 1-1.59 0l-6.75-6.75a1.125 1.125 0 0 1 0-1.59"
private const val staticCheckPath="M20.732 4.645a1.5 1.5 0 0 1 .163 2.116l-9 10.5a1.5 1.5 0 0 1-2.2.084l-5.25-5.25a1.5 1.5 0 0 1 2.121-2.121l3.892 3.891 7.96-9.287a1.5 1.5 0 0 1 2.114-.163"

private fun Modifier.heroShadow(c:SpanColors,radius:Dp,enabled:Boolean):Modifier {
    if(!enabled)return this
    val dark=c.background.red<.25f
    val ring=if(dark)Color.White.copy(alpha=.14f) else Color.Black.copy(alpha=.04f)
    val drop=Color.Black.copy(alpha=if(dark).4f else .04f)
    return this.shadow(1.dp,RoundedCornerShape(radius),clip=false,ambientColor=drop,spotColor=drop)
        .drawBehind {
            val spread=1.dp.toPx();val r=radius.toPx()+spread
            drawRoundRect(ring,topLeft=Offset(-spread/2,-spread/2),size=Size(size.width+spread,size.height+spread),cornerRadius=CornerRadius(r-spread/2,r-spread/2),style=Stroke(spread))
        }
}

/** Controlled single/multiple accordion root with source default/surface geometry. */
@Composable fun SpanAccordionGroup(
    entries:List<SpanAccordionEntry>,selected:Set<String>,onSelectedChange:(Set<String>)->Unit,
    modifier:Modifier=Modifier,variant:SpanAccordionVariant=SpanAccordionVariant.Default,
    selection:SpanAccordionSelection=SpanAccordionSelection.Single,collapsible:Boolean=true,
    enabled:Boolean=true,hideSeparator:Boolean=false,disableAnimation:Boolean=false,
    layoutSpring:SpanHeroSpring=accordionLayout
){
    val colors=SpanTheme.colors
    val isSurface=variant==SpanAccordionVariant.Surface
    val shape=RoundedCornerShape(24.dp)
    // Native root surface border is surface-colored; the subtle ring is shadow, not separator.
    val root=if(isSurface)Modifier.heroShadow(colors,24.dp,true).clip(shape).background(colors.surface).border(1.dp,colors.surface,shape).padding(1.dp)else Modifier.clipToBounds()
    Column(modifier.fillMaxWidth().then(root)){
        entries.forEachIndexed{index,item->key(item.id){
            val expanded=item.id in selected
            SpanAccordionRow(item,expanded,{if(enabled&&item.enabled){
                val next=when(selection){
                    SpanAccordionSelection.Single->if(expanded&&collapsible)emptySet()else setOf(item.id)
                    SpanAccordionSelection.Multiple->if(expanded&&collapsible)selected-item.id else selected+item.id
                }
                if(next!=selected)onSelectedChange(next)
            }},variant,enabled&&item.enabled,disableAnimation,layoutSpring)
            if(!hideSeparator&&index<entries.lastIndex){
                val inset=if(isSurface)12.dp else 0.dp
                val hairline=with(LocalDensity.current){1.toDp()}
                Box(Modifier.fillMaxWidth().padding(horizontal=inset).height(hairline).background(colors.separator))
            }
        }}
    }
}

@Composable private fun SpanAccordionRow(item:SpanAccordionEntry,expanded:Boolean,onToggle:()->Unit,
    variant:SpanAccordionVariant,enabled:Boolean,disableAnimation:Boolean,layoutSpring:SpanHeroSpring){
    val c=SpanTheme.colors
    val inset=if(variant==SpanAccordionVariant.Surface)20.dp else 12.dp
    val interaction=remember{MutableInteractionSource()}
    val pressed by interaction.collectIsPressedAsState()
    val highlight by animateFloatAsState(if(pressed&&variant==SpanAccordionVariant.Default).05f else 0f,
        animationSpec=if(disableAnimation)snap()else tween(150,easing=SpanHeroTiming.Default),label="trigger highlight")
    Column(Modifier.fillMaxWidth().clipToBounds()){
        Row(Modifier.fillMaxWidth().background(c.foreground.copy(alpha=highlight)).clickable(
            interactionSource=interaction,indication=null,enabled=enabled,role=Role.Button,onClick=onToggle
        ).semantics{stateDescription=if(expanded)"Expanded"else"Collapsed";item.accessibilityLabel?.let{contentDescription=it}}.padding(horizontal=inset,vertical=16.dp),
            verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(16.dp)){
            Row(Modifier.weight(1f),horizontalArrangement=Arrangement.spacedBy(item.leadingSpacing),verticalAlignment=Alignment.CenterVertically){
                item.leading?.invoke()
                if(item.titleContent!=null)item.titleContent.invoke(Modifier.weight(1f)) else HeroText(item.title,Modifier.weight(1f),size=16,line=24)
            }
            if(item.indicator!=null)item.indicator.invoke(expanded)
            else {
                val rotation by animateFloatAsState(if(expanded)1f else 0f,
                    animationSpec=if(disableAnimation)snap()else item.indicatorSpring.spec(.0001f),label="accordion indicator rotation")
                SpanHeroSvgPath(chevronPath,24f,16.dp,Modifier.graphicsLayer{rotationZ=-180f*rotation})
            }
        }
        val layout=if(disableAnimation)snap<IntSize>()else layoutSpring.spec(IntSize(1,1))
        val fadeDuration=if(disableAnimation)0 else item.enteringDurationMillis
        val delay=if(disableAnimation)0 else item.enteringDelayMillis
        val easing=if(item.entering==SpanAccordionEnter.Zoom)SpanHeroTiming.ExpOut else if(item.entering==SpanAccordionEnter.Fade)SpanHeroTiming.EaseOut else SpanHeroTiming.EaseInOut
        val enterFade=fadeIn(tween(fadeDuration,delay,easing))
        val slideDistance=with(LocalDensity.current){25.dp.roundToPx()}
        val custom=when(item.entering){
            SpanAccordionEnter.Fade->EnterTransition.None
            SpanAccordionEnter.FromRight->slideInHorizontally(tween(fadeDuration,delay,easing)){slideDistance}
            SpanAccordionEnter.FromLeft->slideInHorizontally(tween(fadeDuration,delay,easing)){-slideDistance}
            SpanAccordionEnter.Zoom->scaleIn(tween(fadeDuration,delay,easing),initialScale=0f)
        }
        AnimatedVisibility(expanded,enter=expandVertically(layout,expandFrom=Alignment.Top,clip=true)+enterFade+custom,
            exit=shrinkVertically(layout,shrinkTowards=Alignment.Top,clip=true)+fadeOut(tween(if(disableAnimation)0 else 200,easing=SpanHeroTiming.Ease))){
            Box(Modifier.fillMaxWidth().padding(start=inset,end=inset,bottom=16.dp)){item.content()}
        }
    }
}

/** Backward-compatible single-item convenience API; default HeroUI root has no card border. */
@Composable fun SpanAccordion(title:String,expanded:Boolean,onExpandedChange:(Boolean)->Unit,modifier:Modifier=Modifier,enabled:Boolean=true,content:@Composable ()->Unit){
    SpanAccordionGroup(listOf(SpanAccordionEntry("item",title,enabled=enabled,content=content)),
        if(expanded)setOf("item")else emptySet(),{onExpandedChange("item" in it)},modifier)
}

data class SpanCheckboxStyle(
    val size:Dp=24.dp,
    val radius:Dp=8.dp,
    val background:Color?=null,
    val overflowVisible:Boolean=false,
    val rootPressAnimation:Boolean=true
)
data class SpanCheckboxIndicatorStyle(
    val background:Color?=null,
    val size:Dp=18.dp,
    val strokeWidth:Float=2.5f,
    val color:Color?=null,
    val unselectedX:Dp=(-4).dp,
    val selectedX:Dp=0.dp,
    val offsetY:Dp=0.dp,
    val enterMillis:Int=150,
    val exitMillis:Int=150
)

/** Same 24dp visible root and 6dp hit slop on each side; no default field border. */
@Composable fun SpanCheckbox(
    checked:Boolean,onCheckedChange:(Boolean)->Unit,modifier:Modifier=Modifier,enabled:Boolean=true,
    invalid:Boolean=false,secondary:Boolean=false,label:String="Checkbox",disableAnimation:Boolean=false,
    style:SpanCheckboxStyle=SpanCheckboxStyle(),indicatorStyle:SpanCheckboxIndicatorStyle=SpanCheckboxIndicatorStyle(),
    customIndicator:@Composable ((Boolean,Boolean)->Unit)?=null
){
    val interaction=remember{MutableInteractionSource()};val pressed by interaction.collectIsPressedAsState()
    val cfg=LocalViewConfiguration.current
    val adapted=remember(cfg,style.size){object:ViewConfiguration by cfg{
        override val minimumTouchTargetSize=DpSize(style.size+12.dp,style.size+12.dp)
    }}
    CompositionLocalProvider(LocalViewConfiguration provides adapted){
        SpanCheckboxVisual(checked,pressed&&enabled,modifier.semantics{contentDescription=label}.toggleable(
            value=checked,interactionSource=interaction,indication=null,enabled=enabled,role=Role.Checkbox,onValueChange=onCheckedChange
        ),enabled,invalid,secondary,disableAnimation,style,indicatorStyle,customIndicator)
    }
}

/** Control-field variant: entire row owns a single toggle semantic/press interaction. */
@Composable fun SpanCheckboxField(
    checked:Boolean,onCheckedChange:(Boolean)->Unit,title:String,description:String,modifier:Modifier=Modifier,
    enabled:Boolean=true,invalid:Boolean=false,disableAnimation:Boolean=false
){
    val interaction=remember{MutableInteractionSource()};val pressed by interaction.collectIsPressedAsState()
    val c=SpanTheme.colors
    Row(modifier.fillMaxWidth().toggleable(checked,interactionSource=interaction,indication=null,enabled=enabled,role=Role.Checkbox,onValueChange=onCheckedChange),
        verticalAlignment=Alignment.Top,horizontalArrangement=Arrangement.spacedBy(12.dp)){
        SpanCheckboxVisual(checked,pressed&&enabled,Modifier.padding(top=2.dp),enabled,invalid,true,disableAnimation,
            SpanCheckboxStyle(),SpanCheckboxIndicatorStyle(),null)
        Column(Modifier.weight(1f).alpha(if(enabled)1f else .5f)){
            HeroText(title,color=if(invalid)c.danger else c.foreground,size=18,line=28,weight=FontWeight.Medium)
            HeroText(description,color=if(invalid)c.danger else c.muted,size=16,line=24)
        }
    }
}

@Composable private fun SpanCheckboxVisual(
    checked:Boolean,pressed:Boolean,modifier:Modifier,enabled:Boolean,invalid:Boolean,secondary:Boolean,disableAnimation:Boolean,
    style:SpanCheckboxStyle,indicatorStyle:SpanCheckboxIndicatorStyle,customIndicator:@Composable ((Boolean,Boolean)->Unit)?
){
    val c=SpanTheme.colors;val noMotion=disableAnimation
    val shape=RoundedCornerShape(style.radius)
    val scale by animateFloatAsState(if(pressed&&style.rootPressAnimation).96f else 1f,
        if(noMotion||!style.rootPressAnimation)snap()else tween(150,easing=SpanHeroTiming.Default),label="checkbox press scale")
    val base=style.background?:when{invalid&&!checked->Color.Transparent;secondary->c.default;else->c.surface}
    val visual=Modifier.size(style.size).graphicsLayer{scaleX=scale;scaleY=scale;alpha=if(enabled)1f else .5f}
        .heroShadow(c,style.radius,!secondary).then(if(style.overflowVisible)Modifier else Modifier.clip(shape)).background(base,shape)
        .then(if(invalid)Modifier.border(1.dp,c.danger,shape)else Modifier)
    Box(modifier.then(visual),contentAlignment=Alignment.Center){
        if(customIndicator!=null)customIndicator(checked,pressed) else SpanCheckboxIndicatorVisual(checked,c,invalid,noMotion,indicatorStyle)
    }
}

@Composable private fun SpanCheckboxIndicatorVisual(checked:Boolean,c:SpanColors,invalid:Boolean,noMotion:Boolean,style:SpanCheckboxIndicatorStyle){
    val opacity by animateFloatAsState(if(checked)1f else 0f,if(noMotion)snap()else tween(100,easing=SpanHeroTiming.Default),label="checkbox indicator opacity")
    val radius by animateDpAsState(if(checked)0.dp else 8.dp,if(noMotion)snap()else tween(50,easing=SpanHeroTiming.Default),label="checkbox indicator radius")
    val x by animateDpAsState(if(checked)style.selectedX else style.unselectedX,if(noMotion)snap()else tween(100,easing=SpanHeroTiming.Default),label="checkbox indicator translateX")
    val scale by animateFloatAsState(if(checked)1f else .8f,if(noMotion)snap()else tween(100,easing=SpanHeroTiming.Default),label="checkbox indicator scale")
    val check by animateFloatAsState(if(checked)1f else 0f,if(noMotion)snap()else
        if(checked)tween(style.enterMillis,100,SpanHeroTiming.EaseOut)else tween(style.exitMillis,easing=SpanHeroTiming.Default),label="checkbox check path")
    val color=style.color?:c.accentForeground
    val fill=style.background?:if(invalid)c.danger else c.accent
    Box(Modifier.fillMaxSize().graphicsLayer{alpha=opacity;translationX=x.toPx();translationY=style.offsetY.toPx();scaleX=scale;scaleY=scale}
        .background(fill,RoundedCornerShape(radius)),contentAlignment=Alignment.Center){
        if(noMotion)SpanHeroSvgPath(staticCheckPath,24f,if(style.size==18.dp)16.dp else style.size,Modifier.offset(y=1.dp),color)
        else Canvas(Modifier.requiredSize(style.size)){
            val path=Path().apply{moveTo(4f,9.5f);lineTo(8f,13f);lineTo(14f,6f)}
            val partial=Path();val measure=PathMeasure().apply{setPath(path,false)}
            measure.getSegment(0f,(style.size.value*check).coerceIn(0f,measure.length),partial,true)
            scale(this.size.width/18f,this.size.height/18f,pivot=Offset.Zero){
                drawPath(partial,color,style=Stroke(style.strokeWidth,cap=StrokeCap.Round,join=StrokeJoin.Round))
            }
        }
    }
}
