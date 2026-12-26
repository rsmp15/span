package dev.span.ui.motion

import androidx.compose.animation.*
import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlin.math.sqrt

/** Adapted from MIT beUI Native design tokens; physics converted to unit-mass Compose springs. */
data class MotionColors(val background:Color,val surface:Color,val foreground:Color,val muted:Color,val border:Color,val borderStrong:Color,val primary:Color,val onPrimary:Color,val destructive:Color,val success:Color,val warning:Color)
fun motionColors(dark:Boolean)=if(dark) MotionColors(Color(0xFF151515),Color(0xFF1C1C1C),Color(0xFFF2F2F2),Color(0xFF868686),Color.White.copy(alpha=.05f),Color.White.copy(alpha=.14f),Color(0xFF0285F7),Color.White,Color(0xFFF87171),Color(0xFF34D399),Color(0xFFFBBF24)) else MotionColors(Color(0xFFFCFCFC),Color(0xFFF5F5F5),Color(0xFF0C0C0C),Color(0xFF636363),Color.Black.copy(alpha=.06f),Color.Black.copy(alpha=.16f),Color(0xFF0285F7),Color.White,Color(0xFFDC2626),Color(0xFF059669),Color(0xFFD97706))
private val LocalMotionColors=staticCompositionLocalOf{motionColors(false)}
private val LocalMotionDisabled=staticCompositionLocalOf{false}
object MotionTheme {
    val colors:MotionColors @Composable get()=LocalMotionColors.current
    val disableAnimation:Boolean @Composable get()=LocalMotionDisabled.current
}
@Composable fun MotionTheme(dark:Boolean=isSystemInDarkTheme(),disableAnimation:Boolean=false,content:@Composable ()->Unit){
    CompositionLocalProvider(LocalMotionColors provides motionColors(dark),LocalMotionDisabled provides disableAnimation,content=content)
}
object MotionPhysics {
    val easeOut=CubicBezierEasing(.16f,1f,.3f,1f)
    val easeInOut=CubicBezierEasing(.77f,0f,.175f,1f)
    val easeIn=CubicBezierEasing(.55f,0f,1f,.45f)
    fun <T> physical(stiffness:Float,damping:Float,mass:Float):SpringSpec<T> = spring(dampingRatio=damping/(2*sqrt(stiffness*mass)),stiffness=stiffness/mass)
    fun <T> press()=physical<T>(500f,30f,.6f)
    fun <T> swap()=physical<T>(460f,30f,.55f)
    fun <T> layout()=physical<T>(360f,32f,.6f)
    fun <T> glide()=physical<T>(700f,50f,.5f)
}
@Composable internal fun MotionText(text:String,modifier:Modifier=Modifier,color:Color=MotionTheme.colors.foreground,size:Int=14){Text(text,modifier,color=color,fontSize=size.sp)}
@Composable internal fun MotionPanel(modifier:Modifier=Modifier,content:@Composable ColumnScope.()->Unit){
    val c=MotionTheme.colors
    Column(modifier.fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(c.surface).border(1.dp,c.border,RoundedCornerShape(16.dp)).padding(14.dp),verticalArrangement=Arrangement.spacedBy(8.dp),content=content)
}
enum class MotionVariant{Primary,Secondary,Outline,Ghost}
@Composable fun MotionButton(label:String,onClick:()->Unit,modifier:Modifier=Modifier,variant:MotionVariant=MotionVariant.Primary,size:Int=40,enabled:Boolean=true,pressScale:Float=.93f,leading:String?=null,trailing:String?=null){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation
    val interaction=remember{MutableInteractionSource()};val pressed by interaction.collectIsPressedAsState()
    val scale by animateFloatAsState(if(pressed&&!no)pressScale else 1f,if(no)snap()else MotionPhysics.press(),label="press")
    val shape=RoundedCornerShape(10.dp)
    Box(modifier.heightIn(min=48.dp).alpha(if(!enabled).5f else if(no&&pressed).8f else 1f).clickable(interactionSource=interaction,indication=null,enabled=enabled,role=Role.Button,onClick=onClick),contentAlignment=Alignment.Center){
        Row(Modifier.scale(scale).heightIn(min=size.dp).clip(shape).background(when(variant){MotionVariant.Primary->c.primary;MotionVariant.Secondary->c.surface;else->Color.Transparent}).then(if(variant==MotionVariant.Outline)Modifier.border(1.dp,c.borderStrong,shape)else Modifier).padding(horizontal=12.dp,vertical=6.dp),horizontalArrangement=Arrangement.spacedBy(6.dp),verticalAlignment=Alignment.CenterVertically){
            val fg=if(variant==MotionVariant.Primary)c.onPrimary else c.foreground
            leading?.let{MotionText(it,color=fg)}
            if(label.isNotEmpty())MotionText(label,color=fg)
            trailing?.let{MotionText(it,color=fg)}
        }
    }
}
enum class MotionState{Idle,Loading,Success,Error}
@Composable fun MotionStatefulButton(state:MotionState,onClick:()->Unit,idleText:String="Save",loadingText:String="Saving",successText:String="Saved",errorText:String="Try again"){
    val title=when(state){MotionState.Idle->idleText;MotionState.Loading->loadingText;MotionState.Success->successText;MotionState.Error->errorText}
    val icon=when(state){MotionState.Idle->null;MotionState.Loading->"◌";MotionState.Success->"✓";MotionState.Error->"×"}
    AnimatedContent(title,transitionSpec={fadeIn(tween(150))+slideInVertically{it/2} togetherWith fadeOut(tween(140))+slideOutVertically{-it/2}},label="state label"){MotionButton(it,onClick,enabled=state!=MotionState.Loading,leading=icon)}
}
