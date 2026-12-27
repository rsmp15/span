package dev.span.ui

import android.os.Build
import android.view.Gravity
import android.view.WindowManager
import androidx.core.view.WindowCompat
import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.gestures.detectVerticalDragGestures
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.luminance
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.*
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import androidx.compose.ui.window.DialogWindowProvider
import androidx.compose.ui.window.Popup
import androidx.compose.ui.window.PopupPositionProvider
import androidx.compose.ui.window.PopupProperties
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlin.math.abs

/** Native source-backed popup timing from public Apache-2.0 HeroUI Native
 * 13a45304e1996711ab0dc15f700d24d2027a5b6a; see NOTICE.
 * Native Compose windows and springs have distinct platform semantics.
 */
enum class SpanPopupPlacement { Top, Bottom, Left, Right }
enum class SpanPopupAlignment { Start, Center, End }
private class SpanAnchorPositionProvider(
    private val placement:SpanPopupPlacement,private val align:SpanPopupAlignment,
    private val offset:Int,private val inset:Int,private val onResolved:(SpanPopupPlacement)->Unit
):PopupPositionProvider {
    override fun calculatePosition(anchorBounds:IntRect,windowSize:IntSize,layoutDirection:LayoutDirection,popupContentSize:IntSize):IntOffset{
        val w=popupContentSize.width;val h=popupContentSize.height
        val horizontal=when(align){
            SpanPopupAlignment.Center->anchorBounds.left+(anchorBounds.width-w)/2
            SpanPopupAlignment.Start->if(layoutDirection==LayoutDirection.Ltr)anchorBounds.left else anchorBounds.right-w
            SpanPopupAlignment.End->if(layoutDirection==LayoutDirection.Ltr)anchorBounds.right-w else anchorBounds.left
        }
        val vertical=when(align){SpanPopupAlignment.Start->anchorBounds.top;SpanPopupAlignment.Center->anchorBounds.top+(anchorBounds.height-h)/2;SpanPopupAlignment.End->anchorBounds.bottom-h}
        var side=placement
        fun position(p:SpanPopupPlacement)=when(p){
            SpanPopupPlacement.Top->IntOffset(horizontal,anchorBounds.top-offset-h)
            SpanPopupPlacement.Bottom->IntOffset(horizontal,anchorBounds.bottom+offset)
            SpanPopupPlacement.Left->IntOffset(anchorBounds.left-offset-w,vertical)
            SpanPopupPlacement.Right->IntOffset(anchorBounds.right+offset,vertical)
        }
        val preferred=position(side)
        when(side){
            SpanPopupPlacement.Bottom->if(preferred.y+h>windowSize.height-inset&&anchorBounds.top-offset-h>=inset)side=SpanPopupPlacement.Top
            SpanPopupPlacement.Top->if(preferred.y<inset&&anchorBounds.bottom+offset+h<=windowSize.height-inset)side=SpanPopupPlacement.Bottom
            SpanPopupPlacement.Right->if(preferred.x+w>windowSize.width-inset&&anchorBounds.left-offset-w>=inset)side=SpanPopupPlacement.Left
            SpanPopupPlacement.Left->if(preferred.x<inset&&anchorBounds.right+offset+w<=windowSize.width-inset)side=SpanPopupPlacement.Right
        }
        val p=position(side);onResolved(side)
        return IntOffset(p.x.coerceIn(inset,(windowSize.width-w-inset).coerceAtLeast(inset)),p.y.coerceIn(inset,(windowSize.height-h-inset).coerceAtLeast(inset)))
    }
}

@Composable internal fun SpanAnchoredPopup(open:Boolean,onDismiss:()->Unit,modifier:Modifier=Modifier,
    width:Dp?=null,placement:SpanPopupPlacement=SpanPopupPlacement.Bottom,alignment:SpanPopupAlignment=SpanPopupAlignment.Center,
    offset:Dp=9.dp,disableAnimation:Boolean=false,horizontalPadding:Dp=16.dp,verticalPadding:Dp=12.dp,
    content:@Composable ColumnScope.()->Unit){
    val c=SpanTheme.colors;val density=LocalDensity.current
    var mounted by remember{mutableStateOf(open)};var measured by remember{mutableStateOf(false)}
    var actualPlacement by remember{mutableStateOf(placement)}
    val progress=remember{Animatable(0f)}
    LaunchedEffect(open,measured,disableAnimation){
        if(open){
            mounted=true
            if(measured){if(disableAnimation)progress.snapTo(1f)else progress.animateTo(1f,tween(200,easing=SpanHeroTiming.EaseOut))}
        }else if(mounted){
            if(disableAnimation)progress.snapTo(0f)else progress.animateTo(0f,tween(150,easing=SpanHeroTiming.EaseOut))
            mounted=false;measured=false
        }
    }
    if(mounted){
        val gap=with(density){offset.toPx().toInt()};val inset=with(density){12.dp.toPx().toInt()}
        val provider=remember(placement,alignment,gap,inset){SpanAnchorPositionProvider(placement,alignment,gap,inset){side->if(actualPlacement!=side)actualPlacement=side}}
        val shape=RoundedCornerShape(24.dp);val distance=with(density){offset.coerceIn(0.dp,12.dp).toPx()}
        Popup(popupPositionProvider=provider,onDismissRequest={if(open)onDismiss()},properties=PopupProperties(focusable=true,dismissOnBackPress=true,dismissOnClickOutside=true)){
            Column(modifier.then(if(width!=null)Modifier.width(width)else Modifier.widthIn(min=120.dp,max=320.dp))
                .onGloballyPositioned{if(!measured&&it.size.width>0&&it.size.height>0)measured=true}
                .graphicsLayer{
                    val p=if(measured)progress.value.coerceIn(0f,1f)else 0f
                    alpha=p;scaleX=if(open).97f+.03f*p else 1f;scaleY=scaleX
                    transformOrigin=TransformOrigin(.5f,0f)
                    val travel=distance*(1f-p)
                    when(actualPlacement){SpanPopupPlacement.Top->translationY=travel;SpanPopupPlacement.Bottom->translationY=-travel;SpanPopupPlacement.Left->translationX=travel;SpanPopupPlacement.Right->translationX=-travel}
                }.shadow(9.dp,shape).clip(shape).background(c.overlay).padding(horizontal=horizontalPadding,vertical=verticalPadding),content=content)
        }
    }
}

@Composable internal fun SpanPopupMenuItem(option:SpanOption,onClick:()->Unit,selected:Boolean=false,disableAnimation:Boolean=false,selectItem:Boolean=false){
    // Select's pinned source differs from Menu: 48dp rows, 8/12dp inline/block padding.
    val c=SpanTheme.colors;val interaction=remember{MutableInteractionSource()};val pressed by interaction.collectIsPressedAsState()
    val scale by animateFloatAsState(if(pressed&&!disableAnimation).98f else 1f,if(disableAnimation)snap()else tween(150,easing=SpanHeroTiming.EaseOut),label="menu item scale")
    val tint by animateFloatAsState(if(pressed)1f else 0f,if(disableAnimation)snap()else tween(150,easing=SpanHeroTiming.EaseOut),label="menu item press")
    Row(Modifier.fillMaxWidth().heightIn(min=if(selectItem)48.dp else 40.dp).scale(scale).alpha(if(option.enabled)1f else .5f).clip(RoundedCornerShape(16.dp))
        .background(c.default.copy(alpha=tint)).semantics{option.accessibilityLabel?.let{contentDescription=it}}
        .clickable(enabled=option.enabled,role=Role.Button,interactionSource=interaction,indication=null,onClick=onClick)
        .padding(horizontal=if(selectItem)8.dp else 10.dp,vertical=if(selectItem)12.dp else 8.dp),horizontalArrangement=Arrangement.spacedBy(if(selectItem)8.dp else 10.dp),verticalAlignment=Alignment.CenterVertically){
        Column(Modifier.weight(1f)){HeroText(option.label,weight=FontWeight.Medium);option.description?.let{SpanDescription(it)}}
        if(selected)SpanText("✓",color=c.accent)
    }
}

/** A real Android modal window with explicitly driven entrance/exit and native downward pan.
 * Release beyond progress 1.1 dismisses; a short drag returns. The physical release
 * is a native Compose approximation of the pinned Reanimated spring, not frame parity.
 */
@Composable fun SpanDialogSurface(open:Boolean,onDismiss:()->Unit,modifier:Modifier=Modifier,swipeable:Boolean=true,
    disableAnimation:Boolean=false,content:@Composable ColumnScope.()->Unit){
    val c=SpanTheme.colors;val scope=rememberCoroutineScope();val density=LocalDensity.current
    val dismiss by rememberUpdatedState(onDismiss);val currentOpen by rememberUpdatedState(open)
    val entrance=remember{Animatable(0f)};var mounted by remember{mutableStateOf(open)}
    var rawY by remember{mutableFloatStateOf(0f)};var panelHeight by remember{mutableFloatStateOf(0f)}
    var releaseClosing by remember{mutableStateOf(false)};var gestureClosed by remember{mutableStateOf(false)}
    var releaseJob by remember{mutableStateOf<Job?>(null)}
    LaunchedEffect(open,disableAnimation){
        if(open){
            releaseJob?.cancel();rawY=0f;gestureClosed=false;releaseClosing=false;mounted=true
            if(disableAnimation)entrance.snapTo(1f)else entrance.animateTo(1f,tween(200,easing=SpanHeroTiming.EaseOut))
        }else if(mounted){
            releaseJob?.cancel()
            if(gestureClosed||disableAnimation)entrance.snapTo(0f)else entrance.animateTo(0f,tween(150,easing=SpanHeroTiming.Ease))
            mounted=false;rawY=0f;releaseClosing=false;gestureClosed=false
        }
    }
    if(mounted){
        Dialog(onDismissRequest={if(open&&!releaseClosing)dismiss()},
            properties=DialogProperties(dismissOnBackPress=true,dismissOnClickOutside=true,usePlatformDefaultWidth=false,decorFitsSystemWindows=false)){
            val view=LocalView.current
            SideEffect{
                (view.parent as? DialogWindowProvider)?.window?.let{window->
                    // A Pixel7 cutout can otherwise push the entire native Dialog window
                    // below the status area while retaining full physical height. Permit this
                    // full-screen modal to lay out in the display cutout, like the Activity.
                    WindowCompat.setDecorFitsSystemWindows(window,false)
                    val windowAttrs=window.attributes
                    if(Build.VERSION.SDK_INT>=30)windowAttrs.layoutInDisplayCutoutMode=WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS
                    else if(Build.VERSION.SDK_INT>=28)windowAttrs.layoutInDisplayCutoutMode=WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
                    windowAttrs.gravity=Gravity.CENTER;windowAttrs.x=0;windowAttrs.y=0
                    window.attributes=windowAttrs
                    window.addFlags(WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN)
                    window.setLayout(WindowManager.LayoutParams.MATCH_PARENT,WindowManager.LayoutParams.MATCH_PARENT)
                    window.setDimAmount(0f)
                    val insets=WindowCompat.getInsetsController(window,window.decorView)
                    insets.isAppearanceLightStatusBars=c.background.luminance()>.5f
                    insets.isAppearanceLightNavigationBars=c.background.luminance()>.5f
                }
            }
            BoxWithConstraints(Modifier.fillMaxSize()){
                val screenHeight=with(density){maxHeight.toPx()}
                val maxTravel=((screenHeight+panelHeight)/2f).coerceAtLeast(1f)
                val fraction=(rawY.coerceAtLeast(0f)/maxTravel).coerceIn(0f,1f)
                val overlayOpacity=entrance.value*(1f-fraction)
                val upCap=with(density){50.dp.toPx()}
                val translation=if(rawY>=0f)rawY.coerceAtMost(maxTravel)else -(abs(rawY)/screenHeight*upCap).coerceAtMost(upCap)
                val visualAlpha=if(releaseClosing)(1f-((fraction-.5f)/.25f).coerceIn(0f,1f))else 1f
                val visualScale=(.96f+.04f*entrance.value)*(if(releaseClosing)1f-.25f*fraction else 1f-.05f*fraction)
                Box(Modifier.fillMaxSize().background(Color.Black.copy(alpha=.2f*overlayOpacity))
                    .clickable(enabled=open&&!releaseClosing,interactionSource=remember{MutableInteractionSource()},indication=null){dismiss()})
                fun returnHome(){
                    releaseJob?.cancel();releaseClosing=false
                    val start=rawY
                    releaseJob=scope.launch{animate(start,0f,animationSpec=spring()){v,_->rawY=v}}
                }
                fun release(){
                    if(rawY/maxTravel>.1f&&swipeable&&!disableAnimation){
                        releaseJob?.cancel();releaseClosing=true
                        releaseJob=scope.launch{
                            launch{animate(rawY,maxTravel,animationSpec=SpanHeroTiming.physical(900f,120f,4f,.5f)){v,_->rawY=v}}
                            delay(300);gestureClosed=true;dismiss()
                            delay(80)
                            if(currentOpen){gestureClosed=false;rawY=0f;releaseClosing=false}
                        }
                    }else returnHome()
                }
                val shape=RoundedCornerShape(24.dp)
                Column(Modifier.align(Alignment.Center).padding(horizontal=20.dp).fillMaxWidth()
                    .onSizeChanged{if(panelHeight!=it.height.toFloat())panelHeight=it.height.toFloat()}
                    .then(modifier).graphicsLayer{translationY=translation;alpha=entrance.value*visualAlpha;scaleX=visualScale;scaleY=visualScale}
                    .shadow(12.dp,shape).clip(shape).background(c.overlay)
                    .pointerInput(open,swipeable,disableAnimation,maxTravel){
                        if(open&&swipeable&&!disableAnimation){
                            detectVerticalDragGestures(onDragStart={if(!releaseClosing){releaseJob?.cancel();rawY=0f}},onDragCancel={if(!releaseClosing)returnHome()},onDragEnd={if(!releaseClosing)release()}){change,delta->
                                if(!releaseClosing){rawY=(rawY+delta).coerceIn(-screenHeight,maxTravel);change.consume()}
                            }
                        }else awaitPointerEventScope{while(true)awaitPointerEvent()}
                    }.padding(20.dp),content=content)
            }
        }
    }
}
