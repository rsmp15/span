package dev.span.ui

import androidx.compose.animation.core.animateDpAsState
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

@Composable fun SpanCheckbox(checked:Boolean,onCheckedChange:(Boolean)->Unit,modifier:Modifier=Modifier,enabled:Boolean=true,invalid:Boolean=false,secondary:Boolean=false,label:String="Checkbox"){
    val c=SpanTheme.colors
    val shape=RoundedCornerShape(8.dp)
    Box(modifier.size(24.dp).alpha(if(enabled)1f else .5f).clip(shape).background(if(checked){if(invalid)c.danger else c.accent}else if(invalid)Color.Transparent else if(secondary)c.default else c.surface)
        .then(if(invalid)Modifier.border(1.dp,c.danger,shape) else Modifier.border(1.dp,c.border,shape))
        .semantics{ contentDescription=label }.toggleable(checked,enabled=enabled,role=Role.Checkbox,onValueChange=onCheckedChange),contentAlignment=Alignment.Center){
        if(checked) Text("✓",color=c.accentForeground,fontSize=18.sp)
    }
}
@Composable fun SpanRadio(selected:Boolean,onClick:()->Unit,modifier:Modifier=Modifier,enabled:Boolean=true,invalid:Boolean=false,secondary:Boolean=false,label:String="Radio"){
    val c=SpanTheme.colors
    Box(modifier.size(24.dp).alpha(if(enabled)1f else .5f).clip(CircleShape).background(
        if(selected){if(invalid)c.danger else c.accent}else if(invalid)Color.Transparent else if(secondary)c.default else c.surface
    ).border(1.dp,if(invalid)c.danger else if(selected)c.accent else c.border,CircleShape).semantics{contentDescription=label}.selectable(selected,enabled=enabled,role=Role.RadioButton,onClick=onClick),contentAlignment=Alignment.Center){
        if(selected) Box(Modifier.size(10.dp).clip(CircleShape).background(c.accentForeground))
    }
}
data class SpanOption(val id:String,val label:String,val description:String?=null,val enabled:Boolean=true)
@Composable fun SpanRadioGroup(options:List<SpanOption>,selected:String?,onSelected:(String)->Unit,modifier:Modifier=Modifier,enabled:Boolean=true,invalid:Boolean=false){
    Column(modifier.selectableGroup(),verticalArrangement=Arrangement.spacedBy(12.dp)){
        options.forEach{option->
            Row(Modifier.fillMaxWidth().selectable(selected==option.id,enabled=enabled&&option.enabled,role=Role.RadioButton,onClick={onSelected(option.id)}),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(12.dp)){
                Column(Modifier.weight(1f)){SpanText(option.label);option.description?.let{SpanDescription(it)}}
                SpanRadio(selected==option.id,{onSelected(option.id)},enabled=enabled&&option.enabled,invalid=invalid,label=option.label)
            }
        }
    }
}
@Composable fun SpanSwitch(checked:Boolean,onCheckedChange:(Boolean)->Unit,modifier:Modifier=Modifier,enabled:Boolean=true,label:String="Switch",thumbContent:@Composable (() -> Unit)?=null){
    val c=SpanTheme.colors
    val offset by animateDpAsState(if(checked)18.dp else 2.dp,label="switch thumb")
    Box(modifier.size(48.dp,24.dp).alpha(if(enabled)1f else .5f).clip(CircleShape).background(if(checked)c.accent else c.default).semantics{contentDescription=label}.toggleable(checked,enabled=enabled,role=Role.Switch,onValueChange=onCheckedChange)){
        Box(Modifier.offset(x=offset,y=2.dp).size(28.dp,20.dp).clip(CircleShape).background(c.accentForeground),contentAlignment=Alignment.Center){thumbContent?.invoke()}
    }
}
@Composable fun SpanSlider(value:Float,onValueChange:(Float)->Unit,modifier:Modifier=Modifier,range:ClosedFloatingPointRange<Float> = 0f..100f,steps:Int=0,enabled:Boolean=true,onValueChangeFinished:(()->Unit)?=null){
    val c=SpanTheme.colors
    Slider(value,onValueChange,modifier,enabled=enabled,valueRange=range,steps=steps,onValueChangeFinished=onValueChangeFinished,
        colors=SliderDefaults.colors(thumbColor=c.accent,activeTrackColor=c.accent,inactiveTrackColor=c.default))
}
@Composable fun SpanRangeSlider(value:ClosedFloatingPointRange<Float>,onValueChange:(ClosedFloatingPointRange<Float>)->Unit,modifier:Modifier=Modifier,range:ClosedFloatingPointRange<Float> = 0f..100f,steps:Int=0,enabled:Boolean=true){
    val c=SpanTheme.colors
    RangeSlider(value,onValueChange,modifier,enabled=enabled,valueRange=range,steps=steps,
        colors=SliderDefaults.colors(thumbColor=c.accent,activeTrackColor=c.accent,inactiveTrackColor=c.default))
}
enum class SpanSelectPresentation{Popover,Dialog,BottomSheet}
@OptIn(ExperimentalMaterial3Api::class)
@Composable fun SpanSelect(options:List<SpanOption>,selected:Set<String>,onSelected:(Set<String>)->Unit,
    modifier:Modifier=Modifier,multiple:Boolean=false,enabled:Boolean=true,placeholder:String="Select an option",presentation:SpanSelectPresentation=SpanSelectPresentation.Popover){
    var expanded by remember{mutableStateOf(false)}
    val c=SpanTheme.colors
    val choose:(String)->Unit={id->
        onSelected(if(multiple){if(id in selected)selected-id else selected+id}else setOf(id))
        if(!multiple)expanded=false
    }
    val items:@Composable ()->Unit={
        Column {
            options.forEach{option->DropdownMenuItem(text={Column{SpanText(option.label);option.description?.let{SpanDescription(it)}}},
                onClick={choose(option.id)},enabled=option.enabled,trailingIcon={if(option.id in selected)SpanText("✓",color=c.accent)})}
            if(multiple)SpanButton({expanded=false},variant=SpanVariant.Secondary){Text("Done")}
        }
    }
    Box(modifier){
        Row(Modifier.fillMaxWidth().heightIn(min=48.dp).alpha(if(enabled)1f else .5f).clip(RoundedCornerShape(14.dp)).background(c.surface).border(1.dp,c.border,RoundedCornerShape(14.dp)).clickable(enabled=enabled,role=Role.Button){expanded=true}.padding(horizontal=16.dp,vertical=12.dp),verticalAlignment=Alignment.CenterVertically){
            val label=options.filter{it.id in selected}.joinToString(", "){it.label}
            SpanText(label.ifEmpty{placeholder},Modifier.weight(1f),color=if(label.isEmpty())c.muted else c.foreground)
            SpanText(if(expanded)"⌃" else "⌄",color=c.muted)
        }
        if(presentation==SpanSelectPresentation.Popover)DropdownMenu(expanded,{expanded=false},containerColor=c.overlay){items()}
    }
    if(expanded&&presentation==SpanSelectPresentation.Dialog) AlertDialog(onDismissRequest={expanded=false},title={SpanText(placeholder)},text={items()},confirmButton={TextButton({expanded=false}){Text("Close")}})
    if(expanded&&presentation==SpanSelectPresentation.BottomSheet) ModalBottomSheet(onDismissRequest={expanded=false},containerColor=c.overlay){items()}
}
data class SpanTab(val id:String,val label:String)
@Composable fun SpanTabs(tabs:List<SpanTab>,selected:String,onSelected:(String)->Unit,modifier:Modifier=Modifier,secondary:Boolean=false,content:@Composable (String)->Unit={}){
    val c=SpanTheme.colors
    Column(modifier,verticalArrangement=Arrangement.spacedBy(8.dp)){
        Row(Modifier.horizontalScroll(rememberScrollState()).clip(if(secondary)RoundedCornerShape(0.dp)else RoundedCornerShape(24.dp)).background(if(secondary)Color.Transparent else c.fill).padding(if(secondary)0.dp else 3.dp).selectableGroup(),horizontalArrangement=Arrangement.spacedBy(4.dp)){
            tabs.forEach{tab->
                Column(horizontalAlignment=Alignment.CenterHorizontally,modifier=Modifier.clip(RoundedCornerShape(if(secondary)0.dp else 24.dp)).background(if(!secondary&&selected==tab.id)c.segment else Color.Transparent).selectable(selected==tab.id,role=Role.Tab,onClick={onSelected(tab.id)}).padding(horizontal=12.dp,vertical=6.dp)){
                    SpanText(tab.label,color=if(selected==tab.id)c.foreground else c.muted)
                    if(secondary)Box(Modifier.padding(top=4.dp).width(40.dp).height(2.dp).background(if(selected==tab.id)c.accent else Color.Transparent))
                }
            }
        }
        content(selected)
    }
}
@Composable fun SpanControlField(label:String,description:String?=null,modifier:Modifier=Modifier,control:@Composable ()->Unit){
    Row(modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(12.dp)){
        Column(Modifier.weight(1f)){SpanLabel(label); description?.let{SpanDescription(it)}}
        control()
    }
}
