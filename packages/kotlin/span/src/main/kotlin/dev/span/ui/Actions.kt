package dev.span.ui

import androidx.compose.animation.core.animateFloatAsState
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
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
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

@Composable fun SpanPressableFeedback(onClick: () -> Unit, modifier: Modifier=Modifier, enabled:Boolean=true, content:@Composable ()->Unit) {
    val interaction=remember { MutableInteractionSource() }
    val pressed by interaction.collectIsPressedAsState()
    val scale by animateFloatAsState(if(pressed) .985f else 1f,label="press")
    Box(modifier.scale(scale).alpha(if(enabled) 1f else .5f).clickable(interactionSource=interaction, indication=null, enabled=enabled, role=Role.Button,onClick=onClick)){content()}
}

@Composable fun SpanButton(onClick: () -> Unit, modifier: Modifier=Modifier, variant:SpanVariant=SpanVariant.Primary,size:SpanSize=SpanSize.Medium, enabled:Boolean=true, loading:Boolean=false, iconOnly:Boolean=false, content:@Composable RowScope.()->Unit) {
    val c=SpanTheme.colors
    val bg=when(variant){SpanVariant.Primary->c.accent;SpanVariant.Secondary,SpanVariant.Tertiary->c.default;SpanVariant.Danger->c.danger;SpanVariant.DangerSoft->c.danger.copy(alpha=.12f);else->Color.Transparent}
    val fg=when(variant){SpanVariant.Primary,SpanVariant.Danger->c.accentForeground;SpanVariant.DangerSoft->c.danger;else->c.foreground}
    val height=when(size){SpanSize.Small->40;SpanSize.Medium->48;SpanSize.Large->56}
    val shape=RoundedCornerShape(if(size==SpanSize.Large)32.dp else 24.dp)
    val sizing=if(iconOnly) Modifier.size(height.dp) else Modifier.height(height.dp)
    SpanPressableFeedback(onClick,modifier.then(sizing).clip(shape).background(bg).then(if(variant==SpanVariant.Outline) Modifier.border(1.dp,c.border,shape) else Modifier),enabled&&!loading){
        Box(Modifier.fillMaxHeight().padding(horizontal=if(iconOnly)0.dp else 16.dp),contentAlignment=Alignment.Center){
            CompositionLocalProvider(LocalContentColor provides fg){ Row(verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(8.dp)){
                if(loading) CircularProgressIndicator(Modifier.size(18.dp),color=fg,strokeWidth=2.dp)
                content()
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
