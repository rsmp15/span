package dev.span.ui

import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.window.Popup
import androidx.compose.ui.window.PopupProperties

@Composable fun SpanAlert(title:String,message:String,modifier:Modifier=Modifier,status:SpanStatus=SpanStatus.Default,onDismiss:(()->Unit)?=null){
    val c=SpanTheme.colors; val tone=c.status(status);val shape=RoundedCornerShape(16.dp)
    Row(modifier.fillMaxWidth().background(tone.copy(alpha=.09f),shape).border(1.dp,tone.copy(alpha=.3f),shape).padding(12.dp),horizontalArrangement=Arrangement.spacedBy(10.dp),verticalAlignment=Alignment.Top){
        SpanText(when(status){SpanStatus.Success->"✓";SpanStatus.Warning,SpanStatus.Danger->"!";SpanStatus.Default->"i"},color=tone)
        Column(Modifier.weight(1f),verticalArrangement=Arrangement.spacedBy(4.dp)){SpanText(title,weight=androidx.compose.ui.text.font.FontWeight.SemiBold);SpanDescription(message)}
        if(onDismiss!=null)SpanCloseButton(onDismiss)
    }
}
@Composable fun SpanDialog(open:Boolean,onDismiss:()->Unit,title:String,description:String?=null,confirmLabel:String="Confirm",onConfirm:(()->Unit)?=null,content:@Composable (() -> Unit)?=null){
    SpanDialogSurface(open,onDismiss){
        Column(verticalArrangement=Arrangement.spacedBy(12.dp)){
            SpanText(title,size=20,weight=androidx.compose.ui.text.font.FontWeight.Medium)
            description?.let{SpanDescription(it)};content?.invoke()
            Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.End,verticalAlignment=Alignment.CenterVertically){
                SpanButton(onDismiss,variant=SpanVariant.Ghost){Text("Cancel")}
                SpanButton(onConfirm?:onDismiss){Text(confirmLabel)}
            }
        }
    }
}
@OptIn(ExperimentalMaterial3Api::class)
@Composable fun SpanBottomSheet(open:Boolean,onDismiss:()->Unit,content:@Composable ColumnScope.()->Unit){
    if(open) ModalBottomSheet(onDismissRequest=onDismiss,containerColor=SpanTheme.colors.overlay,shape=RoundedCornerShape(topStart=24.dp,topEnd=24.dp)){Column(Modifier.fillMaxWidth().padding(20.dp),verticalArrangement=Arrangement.spacedBy(12.dp),content=content)}
}
@Composable fun SpanMenu(expanded:Boolean,onDismiss:()->Unit,options:List<SpanOption>,onSelected:(String)->Unit,modifier:Modifier=Modifier,
    width:Dp?=null,placement:SpanPopupPlacement=SpanPopupPlacement.Bottom,alignment:SpanPopupAlignment=SpanPopupAlignment.Center,disableAnimation:Boolean=false){
    SpanAnchoredPopup(expanded,onDismiss,modifier,width,placement,alignment,disableAnimation=disableAnimation,horizontalPadding=6.dp){
        options.forEach{item->SpanPopupMenuItem(item,{onSelected(item.id);onDismiss()},disableAnimation=disableAnimation)}
    }
}
@Composable fun SpanSubMenu(label:String,expanded:Boolean,onExpandedChange:(Boolean)->Unit,options:List<SpanOption>,onSelected:(String)->Unit,modifier:Modifier=Modifier){
    Column(modifier){
        DropdownMenuItem(text={SpanText(label)},onClick={onExpandedChange(!expanded)},trailingIcon={SpanText(if(expanded)"⌃" else "›")})
        if(expanded)Column(Modifier.padding(start=16.dp)){options.forEach{item->DropdownMenuItem(text={SpanText(item.label)},enabled=item.enabled,onClick={onSelected(item.id);onExpandedChange(false)})}}
    }
}
@Composable fun SpanPortal(open:Boolean,onDismiss:()->Unit,alignment:Alignment=Alignment.Center,content:@Composable ()->Unit){
    if(open)Popup(alignment=alignment,onDismissRequest=onDismiss,properties=PopupProperties(focusable=true)){content()}
}
@Composable fun SpanPopover(open:Boolean,onDismiss:()->Unit,width:Dp?=null,
    placement:SpanPopupPlacement=SpanPopupPlacement.Bottom,alignment:SpanPopupAlignment=SpanPopupAlignment.Center,disableAnimation:Boolean=false,
    content:@Composable ColumnScope.()->Unit){
    SpanAnchoredPopup(open,onDismiss,width=width,placement=placement,alignment=alignment,disableAnimation=disableAnimation,content=content)
}
@Composable fun SpanToast(hostState:SnackbarHostState,modifier:Modifier=Modifier){
    val c=SpanTheme.colors
    SnackbarHost(hostState,modifier){data->Snackbar(snackbarData=data,containerColor=c.overlay,contentColor=c.foreground,actionColor=c.accent,shape=RoundedCornerShape(16.dp))}
}
