package dev.span.ui.motion

import androidx.compose.animation.*
import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.gestures.detectDragGesturesAfterLongPress
import androidx.compose.foundation.gestures.detectVerticalDragGestures
import androidx.compose.foundation.gestures.detectTransformGestures
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.*
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Dialog
import kotlinx.coroutines.delay

@Composable fun MotionAlert(open:Boolean,onChange:(Boolean)->Unit,title:String,description:String,modifier:Modifier=Modifier,status:String="info"){
    val c=MotionTheme.colors;val no=MotionTheme.disableAnimation
    val tone=when(status){"success"->c.success;"warning"->c.warning;"danger"->c.destructive;else->c.primary}
    AnimatedVisibility(open,modifier,enter=fadeIn(tween(if(no)0 else 180))+expandVertically(tween(if(no)0 else 200))+slideInVertically{if(no)0 else -6},exit=fadeOut(tween(if(no)0 else 120))+shrinkVertically(tween(if(no)0 else 220))){
        Row(Modifier.fillMaxWidth().background(tone.copy(alpha=.09f),RoundedCornerShape(12.dp)).padding(12.dp),horizontalArrangement=Arrangement.spacedBy(8.dp),verticalAlignment=Alignment.CenterVertically){
            MotionText(if(status=="success")"✓" else "!",color=tone,size=20);Column(Modifier.weight(1f)){MotionText(title,color=tone,size=16);MotionText(description,color=c.muted)};MotionButton("×",{onChange(false)},variant=MotionVariant.Ghost,size=32)
        }
    }
}
@Composable fun MotionCard(title:String,description:String,modifier:Modifier=Modifier,selected:Boolean=false,onClick:(()->Unit)?=null,content:@Composable ColumnScope.()->Unit={}){
    val c=MotionTheme.colors
    MotionPanel(modifier.then(if(onClick!=null)Modifier.clickable(role=Role.Button,onClick=onClick)else Modifier).border(if(selected)2.dp else 0.dp,if(selected)c.primary else Color.Transparent,RoundedCornerShape(16.dp))){MotionText(title,size=18);MotionText(description,color=c.muted);content()}
}
@Composable fun MotionBouncyAccordion(title:String,expanded:Boolean,onChange:(Boolean)->Unit,modifier:Modifier=Modifier,content:@Composable ()->Unit){
    val no=MotionTheme.disableAnimation;val rotation by animateFloatAsState(if(expanded)180f else 0f,if(no)snap()else MotionPhysics.swap(),label="accordion chevron")
    MotionPanel(modifier){Row(Modifier.fillMaxWidth().clickable(role=Role.Button){onChange(!expanded)},verticalAlignment=Alignment.CenterVertically){MotionText(title,Modifier.weight(1f),size=16);MotionText("⌄",Modifier.rotate(rotation))};AnimatedVisibility(expanded,enter=expandVertically(if(no)snap()else MotionPhysics.layout())+fadeIn(),exit=shrinkVertically(tween(if(no)0 else 200))+fadeOut()){content()}}
}
@Composable fun MotionExpandableControl(label:String,expanded:Boolean,onChange:(Boolean)->Unit,modifier:Modifier=Modifier,content:@Composable RowScope.()->Unit){
    val no=MotionTheme.disableAnimation
    Row(modifier.clip(CircleShape).background(MotionTheme.colors.surface).animateContentSize(if(no)snap()else MotionPhysics.layout()),verticalAlignment=Alignment.CenterVertically){MotionButton(if(expanded)"×" else label,{onChange(!expanded)},variant=MotionVariant.Ghost);AnimatedVisibility(expanded){Row(horizontalArrangement=Arrangement.spacedBy(4.dp),content=content)}}
}
@Composable fun MotionExpandableButton(label:String,expanded:Boolean,onChange:(Boolean)->Unit,content:@Composable RowScope.()->Unit)=MotionExpandableControl(label,expanded,onChange,content=content)
@Composable fun MotionExpandableChip(label:String,expanded:Boolean,onChange:(Boolean)->Unit,content:@Composable RowScope.()->Unit)=MotionExpandableControl(label,expanded,onChange,content=content)
@OptIn(ExperimentalMaterial3Api::class)
@Composable fun MotionBottomSheet(open:Boolean,onDismiss:()->Unit,title:String,content:@Composable ColumnScope.()->Unit){
    if(open)ModalBottomSheet(onDismissRequest=onDismiss,containerColor=MotionTheme.colors.background,shape=RoundedCornerShape(topStart=22.dp,topEnd=22.dp)){Column(Modifier.fillMaxWidth().padding(16.dp),verticalArrangement=Arrangement.spacedBy(8.dp)){MotionText(title,size=18);content()}}
}
@Composable fun MotionMorphingModal(open:Boolean,onChange:(Boolean)->Unit,label:String,content:@Composable ColumnScope.()->Unit){
    MotionButton(label,{onChange(true)})
    if(open)Dialog(onDismissRequest={onChange(false)}){MotionPanel(Modifier.animateContentSize()){MotionText(label,size=20);content();MotionButton("Close",{onChange(false)},variant=MotionVariant.Outline)}}
}
@Composable fun MotionMenu(options:List<MotionOption>,onSelect:(String)->Unit,modifier:Modifier=Modifier,label:String="Actions"){
    var open by remember{mutableStateOf(false)}
    Box(modifier){MotionButton(label,{open=true},variant=MotionVariant.Outline);DropdownMenu(open,{open=false},containerColor=MotionTheme.colors.surface){options.forEach{option->DropdownMenuItem(text={MotionText(option.label)},enabled=!option.disabled,onClick={onSelect(option.value);open=false})}}}
}
@Composable fun MotionAvatarGroup(members:List<String>,modifier:Modifier=Modifier,max:Int=4,size:Int=36,onMember:((String)->Unit)?=null){
    val c=MotionTheme.colors;var selected by remember{mutableStateOf<String?>(null)};var open by remember{mutableStateOf(false)}
    LaunchedEffect(selected){if(selected!=null){delay(1300);selected=null}}
    Column(modifier){selected?.let{MotionText(it)};Row(horizontalArrangement=Arrangement.spacedBy((-8).dp),verticalAlignment=Alignment.CenterVertically){members.take(max).forEach{name->val lift by animateDpAsState(if(selected==name)(-8).dp else 0.dp,MotionPhysics.swap(),label="avatar lift");Box(Modifier.offset(y=lift).size(size.dp).clip(CircleShape).background(c.primary.copy(alpha=.18f)).border(2.dp,c.background,CircleShape).clickable{selected=name;onMember?.invoke(name)}.semantics{contentDescription=name},contentAlignment=Alignment.Center){MotionText(name.split(" ").mapNotNull{it.firstOrNull()}.joinToString("").take(2))}}
        if(members.size>max)Box(Modifier.size(size.dp).clip(CircleShape).background(c.surface).clickable{open=true},contentAlignment=Alignment.Center){MotionText("+${members.size-max}")}}
    }
    MotionBottomSheet(open,{open=false},"Members"){members.forEach{name->MotionButton(name,{onMember?.invoke(name);open=false},variant=MotionVariant.Ghost)}}
}
@Composable fun MotionImageViewer(open:Boolean,onDismiss:()->Unit,images:List<@Composable ()->Unit>,initial:Int=0){
    if(!open||images.isEmpty())return
    var index by remember{mutableIntStateOf(initial.coerceIn(images.indices))};var zoom by remember{mutableFloatStateOf(1f)};var panX by remember{mutableFloatStateOf(0f)};var panY by remember{mutableFloatStateOf(0f)}
    Dialog(onDismissRequest=onDismiss){MotionPanel{Box(Modifier.fillMaxWidth().aspectRatio(1f).clip(RoundedCornerShape(12.dp)).pointerInput(index){detectTransformGestures{_,pan,z,_->zoom=(zoom*z).coerceIn(1f,4f);panX+=pan.x;panY+=pan.y}}){Box(Modifier.fillMaxSize().graphicsLayer{scaleX=zoom;scaleY=zoom;translationX=panX;translationY=panY}){images[index]()}}
        Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceBetween){MotionButton("Previous",{index=(index-1).coerceAtLeast(0);zoom=1f;panX=0f;panY=0f},enabled=index>0);MotionText("${index+1}/${images.size}");MotionButton("Next",{index=(index+1).coerceAtMost(images.lastIndex);zoom=1f;panX=0f;panY=0f},enabled=index<images.lastIndex)};MotionButton("Close",onDismiss)}}
}
@Composable fun MotionSwipeDeck(cards:List<String>,onSwipe:(String,Boolean)->Unit,modifier:Modifier=Modifier){
    val c=MotionTheme.colors;var dx by remember{mutableFloatStateOf(0f)};val slide by animateFloatAsState(dx,MotionPhysics.glide(),label="deck slide")
    Box(modifier.fillMaxWidth().height(170.dp)){cards.take(3).reversed().forEachIndexed{i,item->val front=item==cards.firstOrNull();Box(Modifier.fillMaxWidth(.9f).height(130.dp).align(Alignment.TopCenter).offset(y=((2-i)*9).dp).graphicsLayer{if(front){translationX=slide;rotationZ=slide/30f}}.clip(RoundedCornerShape(16.dp)).background(c.surface).border(1.dp,c.borderStrong,RoundedCornerShape(16.dp)).then(if(front)Modifier.pointerInput(item){detectHorizontalDragGestures(onDragEnd={if(kotlin.math.abs(dx)>size.width*.25f)onSwipe(item,dx>0);dx=0f}){change,amount->dx+=amount;change.consume()}}else Modifier),contentAlignment=Alignment.Center){MotionText(item,size=22)}}}
}
@Composable fun MotionSwipeableList(items:List<String>,onRemove:(String)->Unit,modifier:Modifier=Modifier,onAction:((String)->Unit)?=null){
    Column(modifier){items.forEach{item->key(item){var dx by remember{mutableFloatStateOf(0f)};val offset by animateFloatAsState(dx,MotionPhysics.glide(),label="swipe row")
        Box(Modifier.fillMaxWidth().height(54.dp).background(MotionTheme.colors.destructive,RoundedCornerShape(10.dp)),contentAlignment=Alignment.CenterEnd){MotionText("Delete",Modifier.padding(10.dp),Color.White);Row(Modifier.fillMaxSize().graphicsLayer{translationX=offset}.background(MotionTheme.colors.surface,RoundedCornerShape(10.dp)).pointerInput(item){detectHorizontalDragGestures(onDragEnd={if(dx < -size.width*.35f)onRemove(item)else if(dx>size.width*.35f)onAction?.invoke(item);dx=0f}){change,amount->dx+=amount;change.consume()}}.padding(12.dp),verticalAlignment=Alignment.CenterVertically){MotionText(item)}}
    }}}
}
@Composable fun MotionSortableStack(items:List<String>,onReorder:(List<String>)->Unit,modifier:Modifier=Modifier){
    Column(modifier,verticalArrangement=Arrangement.spacedBy(5.dp)){items.forEachIndexed{i,item->key(item){var dy by remember{mutableFloatStateOf(0f)}
        Row(Modifier.fillMaxWidth().height(50.dp).graphicsLayer{translationY=dy}.background(MotionTheme.colors.surface,RoundedCornerShape(10.dp)).pointerInput(items,i){detectDragGesturesAfterLongPress(onDragEnd={val target=(i+(dy/50.dp.toPx()).toInt()).coerceIn(items.indices);if(target!=i)onReorder(items.toMutableList().also{it.add(target,it.removeAt(i))});dy=0f}){change,amount->dy+=amount.y;change.consume()}}.padding(12.dp),verticalAlignment=Alignment.CenterVertically){MotionText(item,Modifier.weight(1f));MotionText("☰")}
    }}}
}
@Composable fun MotionWheelPicker(options:List<String>,selected:String,onChange:(String)->Unit,modifier:Modifier=Modifier,visibleCount:Int=7,itemHeight:Int=36){
    val c=MotionTheme.colors;val center=options.indexOf(selected).coerceAtLeast(0);var accumulated by remember{mutableFloatStateOf(0f)}
    Column(modifier.pointerInput(options,selected){detectVerticalDragGestures(onDragEnd={accumulated=0f}){change,amount->accumulated+=amount;if(kotlin.math.abs(accumulated)>itemHeight.dp.toPx()){val next=(center+if(accumulated<0)1 else -1).coerceIn(options.indices);onChange(options[next]);accumulated=0f};change.consume()}},horizontalAlignment=Alignment.CenterHorizontally){
        repeat(visibleCount){i->val index=center+i-visibleCount/2;Box(Modifier.fillMaxWidth().height(itemHeight.dp).background(if(i==visibleCount/2)c.surface else Color.Transparent,RoundedCornerShape(8.dp)).clickable(enabled=index in options.indices){onChange(options[index])},contentAlignment=Alignment.Center){if(index in options.indices)MotionText(options[index],color=if(i==visibleCount/2)c.foreground else c.muted)}}
    }
}
@Composable fun MotionDateWheelPicker(year:Int,month:Int,day:Int,onChange:(Int,Int,Int)->Unit,modifier:Modifier=Modifier,minYear:Int=1900,maxYear:Int=2100){
    fun days(y:Int,m:Int)=java.util.GregorianCalendar(y,m-1,1).getActualMaximum(java.util.Calendar.DAY_OF_MONTH)
    Row(modifier){MotionWheelPicker((1..12).map{it.toString()},month.toString(),{val m=it.toInt();onChange(year,m,day.coerceAtMost(days(year,m)))},Modifier.weight(1f))
        MotionWheelPicker((1..days(year,month)).map{it.toString()},day.toString(),{onChange(year,month,it.toInt())},Modifier.weight(1f));MotionWheelPicker((minYear..maxYear).map{it.toString()},year.toString(),{val y=it.toInt();onChange(y,month,day.coerceAtMost(days(y,month)))},Modifier.weight(1f))}
}
