package dev.span.ui

import android.os.Build
import android.graphics.RuntimeShader
import android.graphics.Shader
import androidx.compose.animation.animateContentSize
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.asComposeRenderEffect
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.layout.positionInRoot
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlin.math.roundToInt

private class GlassBackdrop(val origin: Offset, val size: IntSize, val draw: @Composable BoxScope.() -> Unit)
private val LocalGlassBackdrop = staticCompositionLocalOf<GlassBackdrop?> { null }

/** Real aligned backdrop. Supply visual, non-interactive content; interactive controls belong in [content]. */
@Composable fun SpanGlassBackdrop(modifier: Modifier = Modifier, backdrop: @Composable BoxScope.() -> Unit, content: @Composable BoxScope.() -> Unit) {
    var origin by remember { mutableStateOf(Offset.Zero) }
    var size by remember { mutableStateOf(IntSize.Zero) }
    Box(modifier.onGloballyPositioned { origin = it.positionInRoot(); size = it.size }) {
        // Bound only the visual backdrop; interactive content and optical sampling stay unchanged.
        Box(Modifier.matchParentSize().clipToBounds(), content = backdrop)
        CompositionLocalProvider(LocalGlassBackdrop provides GlassBackdrop(origin, size, backdrop)) { content() }
    }
}

private const val LENS = """
uniform shader content;
uniform float2 size;
half4 main(float2 p) {
    float2 uv = p / max(size, float2(1.0));
    float2 z = uv * 2.0 - 1.0;
    float edge = pow(clamp(max(abs(z.x), abs(z.y)), 0.0, 1.0), 4.0);
    float2 shift = z * edge * min(size.x, size.y) * 0.075;
    return content.eval(p - shift);
}
"""
private fun nativeEffect(size: IntSize, blurRadiusPx: Float): androidx.compose.ui.graphics.RenderEffect? {
    if (Build.VERSION.SDK_INT < 31 || size.width < 2 || size.height < 2) return null
    val blur = android.graphics.RenderEffect.createBlurEffect(blurRadiusPx, blurRadiusPx, Shader.TileMode.CLAMP)
    if (Build.VERSION.SDK_INT >= 33) {
        return try {
            val shader = RuntimeShader(LENS)
            shader.setFloatUniform("size", size.width.toFloat(), size.height.toFloat())
            android.graphics.RenderEffect.createChainEffect(
                android.graphics.RenderEffect.createRuntimeShaderEffect(shader, "content"), blur
            ).asComposeRenderEffect()
        } catch (_: IllegalArgumentException) { blur.asComposeRenderEffect() }
    }
    return blur.asComposeRenderEffect()
}

/** Android API 33+ refracts a real aligned backdrop with AGSL, API 31+ blurs it; older APIs tint. */
@Composable fun SpanLiquidGlassSurface(modifier: Modifier = Modifier, shape: Shape = RoundedCornerShape(26.dp), content: @Composable BoxScope.() -> Unit) {
    val source = LocalGlassBackdrop.current
    val c = SpanTheme.colors
    val dark = c.background.red < .25f
    val density = LocalDensity.current
    var origin by remember { mutableStateOf(Offset.Zero) }
    var size by remember { mutableStateOf(IntSize.Zero) }
    val blurRadiusPx=with(density){6.dp.toPx()}
    val effect = remember(size,blurRadiusPx) { nativeEffect(size,blurRadiusPx) }
    Box(modifier.onGloballyPositioned { origin = it.positionInRoot(); size = it.size }.clip(shape)) {
        if (source != null && source.size.width > 0 && size.width > 0 && effect != null) {
            val offset = origin - source.origin
            Box(Modifier.matchParentSize().graphicsLayer { renderEffect = effect; clip = true }) {
                Box(Modifier.wrapContentSize(Alignment.TopStart, unbounded = true)
                    .offset { IntOffset(-offset.x.roundToInt(), -offset.y.roundToInt()) }
                    .requiredSize(with(density){ source.size.width.toDp() }, with(density){ source.size.height.toDp() }), content = source.draw)
            }
        }
        val tint = if (dark) Color(0xFF14161C) else Color.White
        Box(Modifier.matchParentSize().background(tint.copy(alpha = if(effect != null && source != null) (if(dark).54f else .42f) else .88f)))
        Box(Modifier.matchParentSize().background(Brush.verticalGradient(listOf(Color.White.copy(alpha=.30f),Color.Transparent,Color.White.copy(alpha=.08f)))).border(1.dp, Brush.verticalGradient(listOf(Color.White.copy(alpha=.88f),Color.White.copy(alpha=.16f),Color.White.copy(alpha=.42f))),shape))
        content()
    }
}
private val GlassAccent = Color(0xFF0577E8)

@Composable fun SpanGlassButton(label:String,onClick:()->Unit,modifier:Modifier=Modifier,enabled:Boolean=true) {
    SpanLiquidGlassSurface(modifier.clip(CircleShape).clickable(enabled=enabled,role=Role.Button,onClick=onClick),CircleShape) {
        Text(label,Modifier.align(Alignment.Center).padding(horizontal=24.dp,vertical=14.dp),fontWeight=FontWeight.SemiBold,color=if(enabled)GlassAccent else SpanTheme.colors.muted)
    }
}
@Composable fun SpanGlassToolbar(actions:List<String>,onAction:(String)->Unit,modifier:Modifier=Modifier) {
    SpanLiquidGlassSurface(modifier, CircleShape) {
        Row(Modifier.padding(5.dp),horizontalArrangement=Arrangement.spacedBy(5.dp),verticalAlignment=Alignment.CenterVertically){
            actions.forEach { action-> Text(action,Modifier.clip(CircleShape).clickable(role=Role.Button){onAction(action)}.padding(horizontal=14.dp,vertical=13.dp),fontWeight=FontWeight.Medium,color=SpanTheme.colors.foreground) }
        }
    }
}
@Composable fun SpanGlassTabBar(tabs:List<String>,selected:Int,onSelect:(Int)->Unit,modifier:Modifier=Modifier) {
    SpanLiquidGlassSurface(modifier,CircleShape) {
        Row(Modifier.fillMaxWidth().padding(5.dp),horizontalArrangement=Arrangement.spacedBy(3.dp)){
            tabs.forEachIndexed { index,label ->
                Column(Modifier.weight(1f).clip(CircleShape).background(if(index==selected)GlassAccent.copy(alpha=.17f)else Color.Transparent).selectable(index==selected,role=Role.Tab){onSelect(index)}.padding(vertical=7.dp),horizontalAlignment=Alignment.CenterHorizontally){
                    Text(listOf("⌂","◉","♡","≡")[index%4],fontSize=23.sp,color=if(index==selected)GlassAccent else SpanTheme.colors.foreground)
                    Text(label,fontSize=11.sp,color=if(index==selected)GlassAccent else SpanTheme.colors.foreground)
                }
            }
        }
    }
}
@Composable fun SpanGlassNavigationBar(title:String,onBack:()->Unit,onAction:()->Unit,modifier:Modifier=Modifier) {
    SpanLiquidGlassSurface(modifier.fillMaxWidth(),CircleShape){Row(Modifier.fillMaxWidth().padding(5.dp),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.SpaceBetween){
        Text("‹ Back",Modifier.clip(CircleShape).clickable(role=Role.Button,onClick=onBack).padding(12.dp),color=GlassAccent)
        Text(title,fontSize=17.sp,fontWeight=FontWeight.SemiBold,color=SpanTheme.colors.foreground)
        Text("Done",Modifier.clip(CircleShape).clickable(role=Role.Button,onClick=onAction).padding(12.dp),color=GlassAccent)
    }}
}
@Composable fun SpanGlassMorphingControls(expanded:Boolean,onExpand:(Boolean)->Unit,onAction:(String)->Unit,modifier:Modifier=Modifier) {
    SpanLiquidGlassSurface(modifier.animateContentSize(spring(stiffness=500f,dampingRatio=.8f)),CircleShape){Row(Modifier.padding(5.dp),verticalAlignment=Alignment.CenterVertically){
        if(expanded)listOf("Photo","Camera","File").forEach{label->Text(label,Modifier.clip(CircleShape).clickable{onAction(label)}.padding(12.dp),color=SpanTheme.colors.foreground,fontSize=13.sp)}
        Text(if(expanded)"×" else "+",Modifier.clip(CircleShape).clickable(role=Role.Button){onExpand(!expanded)}.padding(horizontal=18.dp,vertical=8.dp),fontSize=24.sp,color=GlassAccent)
    }}
}
@Composable fun SpanGlassSheet(modifier:Modifier=Modifier,content:@Composable ColumnScope.()->Unit) {
    SpanLiquidGlassSurface(modifier.fillMaxWidth(),RoundedCornerShape(topStart=32.dp,topEnd=32.dp,bottomEnd=20.dp,bottomStart=20.dp)){
        Column(Modifier.fillMaxWidth().padding(20.dp),horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(12.dp)){
            Box(Modifier.width(36.dp).height(4.dp).clip(CircleShape).background(SpanTheme.colors.muted));content()
        }
    }
}
@Composable fun SpanGlassSearchBar(query:String,onQueryChange:(String)->Unit,modifier:Modifier=Modifier) {
    SpanLiquidGlassSurface(modifier.fillMaxWidth(),CircleShape){Row(Modifier.fillMaxWidth().padding(horizontal=16.dp,vertical=13.dp),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(10.dp)){
        Text("⌕",fontSize=24.sp,color=SpanTheme.colors.muted)
        BasicTextField(query,onQueryChange,Modifier.weight(1f),singleLine=true,textStyle=TextStyle(color=SpanTheme.colors.foreground,fontSize=16.sp),cursorBrush=SolidColor(GlassAccent),decorationBox={inner->Box{if(query.isEmpty())Text("Search",color=SpanTheme.colors.muted);inner()}})
        if(query.isNotEmpty())Text("×",Modifier.clickable(role=Role.Button){onQueryChange("")}.padding(5.dp),fontSize=20.sp,color=SpanTheme.colors.muted)
    }}
}
@Composable fun SpanGlassSegmentedControl(items:List<String>,selected:Int,onSelect:(Int)->Unit,modifier:Modifier=Modifier) {
    SpanLiquidGlassSurface(modifier.fillMaxWidth(),CircleShape){
        BoxWithConstraints(Modifier.fillMaxWidth().padding(5.dp)){
            val fraction by animateFloatAsState(selected.toFloat(),spring(stiffness=500f,dampingRatio=.8f),label="glass segment")
            Box(Modifier.offset(x=maxWidth/items.size*fraction).width(maxWidth/items.size).height(40.dp).clip(CircleShape).background(Color.White.copy(alpha=.56f)))
            Row(Modifier.fillMaxWidth()){items.forEachIndexed{i,label->Box(Modifier.weight(1f).height(40.dp).selectable(i==selected,role=Role.Tab){onSelect(i)},contentAlignment=Alignment.Center){Text(label,color=if(i==selected)GlassAccent else SpanTheme.colors.foreground,fontWeight=FontWeight.Medium)}}}
        }
    }
}
@Composable fun SpanGlassSlider(value:Float,onValueChange:(Float)->Unit,modifier:Modifier=Modifier) {
    SpanLiquidGlassSurface(modifier.fillMaxWidth(),CircleShape){
        Slider(value,onValueChange,Modifier.fillMaxWidth().padding(horizontal=14.dp),colors=SliderDefaults.colors(thumbColor=Color.White,activeTrackColor=GlassAccent,inactiveTrackColor=GlassAccent.copy(alpha=.17f)))
    }
}
@Composable fun SpanGlassSwitch(checked:Boolean,onChange:(Boolean)->Unit,modifier:Modifier=Modifier) {
    SpanLiquidGlassSurface(modifier.size(62.dp,36.dp).toggleable(checked,role=Role.Switch,onValueChange=onChange),CircleShape){
        val position by animateFloatAsState(if(checked)1f else 0f,spring(stiffness=550f,dampingRatio=.8f),label="glass switch")
        // Keep the underlying glass visible even in the selected state.
        Box(Modifier.matchParentSize().padding(2.dp).clip(CircleShape).background(Brush.horizontalGradient(listOf(
            GlassAccent.copy(alpha=position*.44f),GlassAccent.copy(alpha=position*.27f)
        ))).border(1.dp,GlassAccent.copy(alpha=position*.35f),CircleShape))
        Box(Modifier.align(Alignment.CenterStart).offset(x=4.dp+26.dp*position).size(28.dp).shadow(2.dp,CircleShape).clip(CircleShape)
            .background(Brush.verticalGradient(listOf(Color.White.copy(alpha=.99f),Color.White.copy(alpha=.77f))))
            .border(1.dp,Color.White.copy(alpha=.94f),CircleShape))
    }
}
@Composable fun SpanGlassMenu(items:List<String>,onSelect:(String)->Unit,modifier:Modifier=Modifier) {
    SpanLiquidGlassSurface(modifier,RoundedCornerShape(22.dp)){Column(Modifier.width(200.dp).padding(6.dp)){items.forEachIndexed { i,label->
        Text(label,Modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).clickable(role=Role.Button){onSelect(label)}.padding(14.dp),color=SpanTheme.colors.foreground)
        if(i!=items.lastIndex)HorizontalDivider(color=SpanTheme.colors.separator.copy(alpha=.4f))
    }}}
}
@Composable fun SpanGlassCard(title:String,subtitle:String,modifier:Modifier=Modifier,content:@Composable ColumnScope.()->Unit) {
    SpanLiquidGlassSurface(modifier.fillMaxWidth(),RoundedCornerShape(26.dp)){
        Column(Modifier.fillMaxWidth().padding(22.dp),verticalArrangement=Arrangement.spacedBy(10.dp)){
            Text(title,fontSize=25.sp,fontWeight=FontWeight.Bold,color=SpanTheme.colors.foreground)
            Text(subtitle,color=SpanTheme.colors.muted);content()
        }
    }
}
