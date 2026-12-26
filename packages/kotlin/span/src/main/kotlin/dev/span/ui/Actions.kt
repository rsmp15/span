package dev.span.ui

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.snap
import androidx.compose.animation.core.tween
import androidx.compose.foundation.*
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.PlatformTextStyle
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

@Composable fun SpanText(text: String, modifier: Modifier = Modifier, color: Color = SpanTheme.colors.foreground, size: Int = 16, weight: FontWeight = FontWeight.Normal) {
    Text(text, modifier, color=color, fontSize=size.sp, fontWeight=weight)
}
@Composable fun SpanDescription(text: String, modifier: Modifier = Modifier) { SpanText(text, modifier, SpanTheme.colors.muted, 14) }
@Composable fun SpanLabel(text: String, required: Boolean = false, modifier: Modifier = Modifier) {
    Row(modifier, horizontalArrangement=Arrangement.spacedBy(4.dp)) {
        SpanText(text, size=14, weight=FontWeight.Medium)
        if(required) SpanText("*", color=SpanTheme.colors.danger, size=14)
    }
}
@Composable fun SpanFieldError(text: String, modifier: Modifier = Modifier) { SpanText(text, modifier, SpanTheme.colors.danger, 14) }

@Composable fun SpanPressableFeedback(onClick: () -> Unit, modifier: Modifier=Modifier, enabled:Boolean=true, content:@Composable ()->Unit) =
    HeroPressableFeedback(onClick,modifier,enabled,SpanTheme.colors.foreground.copy(alpha=.12f),content=content)

@Composable private fun HeroPressableFeedback(onClick:()->Unit,modifier:Modifier,enabled:Boolean,highlightColor:Color,contentAlignment:Alignment=Alignment.TopStart,content:@Composable ()->Unit) {
    val interaction=remember { MutableInteractionSource() }
    val pressed by interaction.collectIsPressedAsState()
    val scale by animateFloatAsState(if(pressed&&enabled) .985f else 1f,
        if(enabled)tween(300,easing=SpanHeroTiming.EaseOut)else snap(),label="press scale")
    val highlight by animateFloatAsState(if(pressed&&enabled)1f else 0f,
        if(enabled)tween(200,easing=SpanHeroTiming.Default)else snap(),label="press highlight")
    // Scale the complete background/shape rather than just its child.
    Box(Modifier.scale(scale).alpha(if(enabled)1f else .5f).then(modifier).drawBehind{
        if(highlight>0f)drawRect(highlightColor.copy(alpha=highlightColor.alpha*highlight))
    }.clickable(interactionSource=interaction,indication=null,enabled=enabled,role=Role.Button,onClick=onClick),contentAlignment=contentAlignment){content()}
}

@Composable fun SpanButton(onClick: () -> Unit, modifier: Modifier=Modifier, variant:SpanVariant=SpanVariant.Primary,size:SpanSize=SpanSize.Medium, enabled:Boolean=true, loading:Boolean=false, iconOnly:Boolean=false, content:@Composable RowScope.()->Unit) {
    val c=SpanTheme.colors
    val bg=when(variant){SpanVariant.Primary->c.accent;SpanVariant.Secondary,SpanVariant.Tertiary->c.default;SpanVariant.Danger->c.danger;SpanVariant.DangerSoft->c.danger.copy(alpha=.12f);else->Color.Transparent}
    val fg=when(variant){SpanVariant.Primary,SpanVariant.Danger->c.accentForeground;SpanVariant.Secondary->c.accent;SpanVariant.DangerSoft->c.danger;else->c.foreground}
    val height=when(size){SpanSize.Small->40;SpanSize.Medium->48;SpanSize.Large->56}
    val shape=RoundedCornerShape(if(size==SpanSize.Large)32.dp else 24.dp)
    val sizing=if(iconOnly) Modifier.size(height.dp) else Modifier.height(height.dp)
    val highlight=when(variant) {
        SpanVariant.Primary->lerp(c.accent,c.foreground,.11f)
        SpanVariant.Secondary,SpanVariant.Tertiary->lerp(c.default,c.foreground,.10f)
        SpanVariant.Outline,SpanVariant.Ghost->lerp(c.default,c.foreground,.10f).copy(alpha=.3f)
        SpanVariant.Danger->lerp(c.danger,c.foreground,.10f)
        SpanVariant.DangerSoft->c.danger.copy(alpha=.20f)
    }
    HeroPressableFeedback(onClick,modifier.then(sizing).clip(shape).background(bg).then(if(variant==SpanVariant.Outline) Modifier.border(1.dp,c.border,shape) else Modifier),enabled&&!loading,highlight,contentAlignment=Alignment.Center){
        val padding=when(size){SpanSize.Small->14.dp;SpanSize.Medium->16.dp;SpanSize.Large->20.dp}
        val gap=when(size){SpanSize.Small->6.dp;SpanSize.Medium->8.dp;SpanSize.Large->10.dp}
        val labelSize=when(size){SpanSize.Small->14.sp;SpanSize.Medium->16.sp;SpanSize.Large->18.sp}
        val lineHeight=when(size){SpanSize.Small->20.sp;SpanSize.Medium->24.sp;SpanSize.Large->28.sp}
        Box(Modifier.fillMaxHeight().padding(horizontal=if(iconOnly)0.dp else padding),contentAlignment=Alignment.Center){
            CompositionLocalProvider(LocalContentColor provides fg){ ProvideTextStyle(TextStyle(fontSize=labelSize,lineHeight=lineHeight,fontWeight=FontWeight.Medium,fontFamily=FontFamily.SansSerif,letterSpacing=0.sp,platformStyle=PlatformTextStyle(includeFontPadding=true))){
                Row(verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(gap)){
                    if(loading) CircularProgressIndicator(Modifier.size(18.dp),color=fg,strokeWidth=2.dp)
                    content()
                }
            }}
        }
    }
}
@Composable fun SpanCloseButton(onClick:()->Unit, modifier:Modifier=Modifier, enabled:Boolean=true) {
    SpanButton(onClick, modifier, SpanVariant.Secondary, SpanSize.Small, enabled, iconOnly=true){ Text("×",fontSize=22.sp) }
}
@Composable fun SpanLinkButton(text:String,onClick:()->Unit,modifier:Modifier=Modifier,enabled:Boolean=true) {
    Text(text,modifier.alpha(if(enabled)1f else .5f).clickable(enabled=enabled,role=Role.Button,onClick=onClick),color=SpanTheme.colors.accent,textDecoration=TextDecoration.Underline)
}
@Composable fun SpanAvatar(initials:String,modifier:Modifier=Modifier,size:SpanSize=SpanSize.Medium,content:@Composable (() -> Unit)?=null) {
    val dimension=when(size){SpanSize.Small->32;SpanSize.Medium->40;SpanSize.Large->56}
    Box(modifier.size(dimension.dp).clip(CircleShape).background(SpanTheme.colors.default),contentAlignment=Alignment.Center){ if(content!=null) content() else SpanText(initials,weight=FontWeight.Medium) }
}
@Composable fun SpanChip(text:String,modifier:Modifier=Modifier,status:SpanStatus=SpanStatus.Default,onRemove:(()->Unit)?=null) {
    val c=SpanTheme.colors;val fg=if(status==SpanStatus.Default)c.foreground else c.status(status)
    Row(modifier.clip(RoundedCornerShape(999.dp)).background(if(status==SpanStatus.Default)c.default else fg.copy(alpha=.13f)).padding(horizontal=12.dp,vertical=6.dp),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(6.dp)){
        SpanText(text,color=fg,size=14,weight=FontWeight.Medium)
        if(onRemove!=null) Text("×",Modifier.clickable(role=Role.Button,onClick=onRemove),color=fg)
    }
}
@OptIn(ExperimentalLayoutApi::class)
@Composable fun SpanTagGroup(tags:List<String>,modifier:Modifier=Modifier,onRemove:((String)->Unit)?=null) {
    FlowRow(modifier,horizontalArrangement=Arrangement.spacedBy(8.dp),verticalArrangement=Arrangement.spacedBy(8.dp)){tags.forEach{tag->SpanChip(tag,onRemove=if(onRemove==null)null else { { onRemove(tag) } })}}
}
