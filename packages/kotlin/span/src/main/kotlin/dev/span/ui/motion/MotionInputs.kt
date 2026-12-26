package dev.span.ui.motion

import androidx.compose.animation.*
import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.*
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlin.math.roundToInt

@Composable fun MotionInput(value:String,onChange:(String)->Unit,modifier:Modifier=Modifier,placeholder:String="",enabled:Boolean=true,multiline:Boolean=false,prefix:String?=null,suffix:@Composable (() -> Unit)?=null){
    val c=MotionTheme.colors
    BasicTextField(value,onChange,modifier.fillMaxWidth().alpha(if(enabled)1f else .5f),enabled=enabled,singleLine=!multiline,textStyle=TextStyle(color=c.foreground,fontSize=15.sp),cursorBrush=SolidColor(c.primary),decorationBox={inner->Row(Modifier.fillMaxWidth().heightIn(min=40.dp).background(c.background,RoundedCornerShape(10.dp)).border(1.dp,c.borderStrong,RoundedCornerShape(10.dp)).padding(10.dp),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(5.dp)){prefix?.let{MotionText(it,color=c.muted)};Box(Modifier.weight(1f)){if(value.isEmpty())MotionText(placeholder,color=c.muted);inner()};suffix?.invoke()}})
}
@Composable fun MotionOtpInput(value:String,onChange:(String)->Unit,count:Int=6,modifier:Modifier=Modifier){
    val c=MotionTheme.colors
    BasicTextField(value,{onChange(it.filter(Char::isDigit).take(count))},modifier,singleLine=true,keyboardOptions=KeyboardOptions(keyboardType=KeyboardType.NumberPassword),decorationBox={inner->Box{Row(horizontalArrangement=Arrangement.spacedBy(6.dp)){repeat(count){i->Box(Modifier.size(40.dp,48.dp).background(c.surface,RoundedCornerShape(8.dp)).border(1.dp,if(i==value.length)c.primary else c.borderStrong,RoundedCornerShape(8.dp)),contentAlignment=Alignment.Center){MotionText(value.getOrNull(i)?.toString()?:"–",size=20)}}};Box(Modifier.matchParentSize().alpha(0f)){inner()}}})
}
@Composable fun MotionKeypad(onKey:(String)->Unit,onDelete:()->Unit,modifier:Modifier=Modifier){
    Column(modifier,verticalArrangement=Arrangement.spacedBy(6.dp)){listOf(listOf("1","2","3"),listOf("4","5","6"),listOf("7","8","9"),listOf("","0","⌫")).forEach{keys->Row(horizontalArrangement=Arrangement.spacedBy(8.dp)){keys.forEach{key->if(key.isEmpty())Spacer(Modifier.weight(1f))else MotionButton(key,{if(key=="⌫")onDelete()else onKey(key)},Modifier.weight(1f),MotionVariant.Secondary,size=48)}}}}
}
@Composable fun MotionPromptInput(value:String,onChange:(String)->Unit,onSend:(String)->Unit,modifier:Modifier=Modifier,attachments:List<String> = emptyList(),onAttach:(()->Unit)?=null,onRemove:((String)->Unit)?=null,running:Boolean=false,onStop:(()->Unit)?=null){
    MotionPanel(modifier){
        if(attachments.isNotEmpty())Row(Modifier.horizontalScroll(rememberScrollState()),horizontalArrangement=Arrangement.spacedBy(8.dp)){attachments.forEach{a->MotionButton("$a ×",{onRemove?.invoke(a)},variant=MotionVariant.Secondary)}}
        MotionInput(value,onChange,placeholder="Ask anything…",multiline=true)
        Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceBetween){if(onAttach!=null)MotionButton("+",onAttach,variant=MotionVariant.Ghost);Spacer(Modifier.weight(1f));MotionButton(if(running)"Stop" else "Send",{if(running)onStop?.invoke() else if(value.isNotBlank())onSend(value)},enabled=running||value.isNotBlank())}
    }
}
data class MotionOption(val value:String,val label:String,val disabled:Boolean=false)
@Composable fun MotionSelect(options:List<MotionOption>,selected:String?,onChange:(String)->Unit,modifier:Modifier=Modifier,placeholder:String="Choose an option"){
    var open by remember{mutableStateOf(false)};val c=MotionTheme.colors;val no=MotionTheme.disableAnimation
    val rotation by animateFloatAsState(if(open)180f else 0f,if(no)snap()else MotionPhysics.swap(),label="select chevron")
    Box(modifier.fillMaxWidth()){
        Row(Modifier.fillMaxWidth().height(48.dp).clip(RoundedCornerShape(10.dp)).border(1.dp,c.borderStrong,RoundedCornerShape(10.dp)).clickable(role=Role.Button){open=true}.padding(12.dp),verticalAlignment=Alignment.CenterVertically){MotionText(options.find{it.value==selected}?.label?:placeholder,Modifier.weight(1f));MotionText("⌄",Modifier.rotate(rotation))}
        DropdownMenu(open,{open=false},modifier=Modifier.heightIn(max=320.dp),containerColor=c.surface){options.forEach{option->DropdownMenuItem(text={MotionText(option.label)},enabled=!option.disabled,trailingIcon={if(option.value==selected)MotionText("✓",color=c.primary)},onClick={onChange(option.value);open=false})}}
    }
}
@Composable fun MotionMultiSelect(options:List<MotionOption>,selected:Set<String>,onChange:(Set<String>)->Unit,modifier:Modifier=Modifier){
    var open by remember{mutableStateOf(false)}
    Column(modifier){MotionButton(if(selected.isEmpty())"Choose options" else options.filter{it.value in selected}.joinToString(", "){it.label},{open=!open},variant=MotionVariant.Outline)
        AnimatedVisibility(open){MotionPanel{options.forEach{option->MotionCheckbox(option.value in selected,{onChange(if(it)selected+option.value else selected-option.value)},option.label,enabled=!option.disabled)};MotionButton("Done",{open=false})}}
    }
}
@Composable fun MotionTabs(labels:List<String>,selected:String,onChange:(String)->Unit,modifier:Modifier=Modifier,variant:String="pill",content:@Composable (String)->Unit={}){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation
    Column(modifier){Box(Modifier.horizontalScroll(rememberScrollState()).background(if(variant=="segment")c.surface else Color.Transparent,RoundedCornerShape(10.dp))){
        val x by animateDpAsState((labels.indexOf(selected).coerceAtLeast(0)*96).dp,if(no)snap()else MotionPhysics.physical(245f,36f,1.2f),label="tab indicator")
        Box(Modifier.offset(x=x,y=if(variant=="underline")42.dp else 2.dp).size(96.dp,if(variant=="underline")2.dp else 40.dp).clip(RoundedCornerShape(10.dp)).background(c.primary))
        Row(Modifier.selectableGroup()){labels.forEach{label->Box(Modifier.size(96.dp,44.dp).selectable(label==selected,role=Role.Tab,onClick={onChange(label)}),contentAlignment=Alignment.Center){MotionText(label,color=if(label==selected&&variant!="underline")c.onPrimary else c.foreground)}}}
    };AnimatedContent(selected,label="tab panel"){content(it)}}
}
@Composable fun MotionRangeSlider(value:Float,onChange:(Float)->Unit,modifier:Modifier=Modifier,min:Float=0f,max:Float=100f,step:Float=1f,onCommit:()->Unit={}){
    require(max>min&&step>0);val c=MotionTheme.colors
    Slider(value,onValueChange={onChange((min+((it-min)/step).roundToInt()*step).coerceIn(min,max))},modifier=modifier,valueRange=min..max,steps=(((max-min)/step).roundToInt()-1).coerceIn(0,50),onValueChangeFinished=onCommit,colors=SliderDefaults.colors(thumbColor=c.primary,activeTrackColor=c.primary,inactiveTrackColor=c.borderStrong))
}
@Composable fun MotionStarRating(value:Int,onChange:(Int)->Unit,modifier:Modifier=Modifier,max:Int=5,readOnly:Boolean=false){
    val c=MotionTheme.colors
    Row(modifier.semantics{progressBarRangeInfo=ProgressBarRangeInfo(value.toFloat(),0f..max.toFloat(),max-1);contentDescription="Rating";if(!readOnly)setProgress{onChange(it.roundToInt());true}}.then(if(readOnly)Modifier else Modifier.pointerInput(max){detectHorizontalDragGestures{change,_->onChange(((change.position.x/size.width)*max).toInt().plus(1).coerceIn(1,max));change.consume()}}),horizontalArrangement=Arrangement.spacedBy(6.dp)){
        repeat(max){i->val scale by animateFloatAsState(if(i<value)1f else .9f,MotionPhysics.swap(),label="star fill");MotionText(if(i<value)"★" else "☆",Modifier.scale(scale).then(if(readOnly)Modifier else Modifier.clickable{onChange(i+1)}),color=if(i<value)c.warning else c.muted,size=28)}
    }
}
@Composable fun MotionSlideButton(state:MotionState,onComplete:()->Unit,modifier:Modifier=Modifier,label:String="Slide to confirm",threshold:Float=.85f){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation;var p by remember{mutableFloatStateOf(0f)}
    LaunchedEffect(state){p=if(state==MotionState.Success||state==MotionState.Loading)1f else 0f}
    val f by animateFloatAsState(p,if(no)snap()else MotionPhysics.glide(),label="slide settle")
    BoxWithConstraints(modifier.fillMaxWidth().height(60.dp).clip(CircleShape).background(c.surface).semantics{contentDescription=label;onClick{if(state==MotionState.Idle)onComplete();true}}.pointerInput(state){if(state==MotionState.Idle)detectHorizontalDragGestures(onDragEnd={if(p>=threshold){p=1f;onComplete()}else p=0f},onDragCancel={p=0f}){change,amount->p=(p+amount/(size.width-52.dp.toPx()).coerceAtLeast(1f)).coerceIn(0f,1f);change.consume()}},contentAlignment=Alignment.Center){
        val travel=maxWidth-52.dp
        Box(Modifier.align(Alignment.CenterStart).width(52.dp+travel*f).fillMaxHeight().background(c.primary.copy(alpha=.18f),CircleShape))
        MotionText(when(state){MotionState.Loading->"Working";MotionState.Success->"Confirmed";else->label},Modifier.alpha((1f-f).coerceAtLeast(.15f)))
        Box(Modifier.align(Alignment.CenterStart).offset(x=travel*f).size(52.dp).clip(CircleShape).background(c.primary),contentAlignment=Alignment.Center){if(state==MotionState.Loading)CircularProgressIndicator(Modifier.size(22.dp),color=c.onPrimary,strokeWidth=2.dp)else MotionText(if(state==MotionState.Success)"✓" else "→",color=c.onPrimary,size=25)}
    }
}
@Composable fun MotionColorPicker(color:Color,onChange:(Color)->Unit,modifier:Modifier=Modifier){
    val presets=listOf(Color(0xFF0285F7),Color(0xFFDC2626),Color(0xFF059669),Color(0xFFD97706),Color(0xFF873BF4),Color.Black,Color.White)
    MotionPanel(modifier){Box(Modifier.fillMaxWidth().height(60.dp).background(color,RoundedCornerShape(8.dp)));Row(horizontalArrangement=Arrangement.spacedBy(8.dp)){presets.forEach{preset->Box(Modifier.size(30.dp).background(preset,CircleShape).border(if(preset==color)3.dp else 1.dp,MotionTheme.colors.borderStrong,CircleShape).clickable{onChange(preset)})}}
        listOf("Red" to color.red,"Green" to color.green,"Blue" to color.blue).forEachIndexed{i,(label,v)->MotionText(label);Slider(v,{n->onChange(when(i){0->color.copy(red=n);1->color.copy(green=n);else->color.copy(blue=n)})})}}
}
