package dev.span.ui

import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.VisualTransformation
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

@Composable fun SpanInput(value:String,onValueChange:(String)->Unit,modifier:Modifier=Modifier,placeholder:String="",enabled:Boolean=true,invalid:Boolean=false,singleLine:Boolean=true,minLines:Int=1,maxLines:Int=if(singleLine)1 else Int.MAX_VALUE,keyboardOptions:KeyboardOptions=KeyboardOptions.Default,visualTransformation:VisualTransformation=VisualTransformation.None,prefix:@Composable (() -> Unit)?=null,suffix:@Composable (() -> Unit)?=null){
    val c=SpanTheme.colors
    val shape=RoundedCornerShape(14.dp)
    BasicTextField(value,onValueChange,modifier.fillMaxWidth().alpha(if(enabled)1f else .5f),enabled=enabled,singleLine=singleLine,minLines=minLines,maxLines=maxLines,textStyle=TextStyle(color=c.foreground,fontSize=16.sp),cursorBrush=SolidColor(c.accent),keyboardOptions=keyboardOptions,visualTransformation=visualTransformation,
        decorationBox={inner->
            Row(Modifier.background(c.surface,shape).border(1.dp,if(invalid)c.danger else c.border,shape).heightIn(min=48.dp).padding(horizontal=16.dp,vertical=12.dp),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(8.dp)){
                prefix?.invoke()
                Box(Modifier.weight(1f)){if(value.isEmpty())SpanText(placeholder,color=c.muted);inner()}
                suffix?.invoke()
            }
        })
}
@Composable fun SpanInputGroup(value:String,onValueChange:(String)->Unit,modifier:Modifier=Modifier,placeholder:String="",prefix:@Composable (() -> Unit)?=null,suffix:@Composable (() -> Unit)?=null,enabled:Boolean=true){
    SpanInput(value,onValueChange,modifier,placeholder,enabled,prefix=prefix,suffix=suffix)
}
@Composable fun SpanTextArea(value:String,onValueChange:(String)->Unit,modifier:Modifier=Modifier,placeholder:String="",enabled:Boolean=true,invalid:Boolean=false,minLines:Int=4,maxLines:Int=8){
    SpanInput(value,onValueChange,modifier,placeholder,enabled,invalid,singleLine=false,minLines=minLines,maxLines=maxLines)
}
@Composable fun SpanTextField(label:String,value:String,onValueChange:(String)->Unit,modifier:Modifier=Modifier,description:String?=null,error:String?=null,placeholder:String="",required:Boolean=false,enabled:Boolean=true){
    Column(modifier,verticalArrangement=Arrangement.spacedBy(6.dp)){
        SpanLabel(label,required)
        SpanInput(value,onValueChange,placeholder=placeholder,enabled=enabled,invalid=error!=null)
        description?.let{SpanDescription(it)}
        error?.let{SpanFieldError(it)}
    }
}
@Composable fun SpanSearchField(query:String,onQueryChange:(String)->Unit,modifier:Modifier=Modifier,placeholder:String="Search",enabled:Boolean=true){
    SpanInput(query,onQueryChange,modifier,placeholder,enabled,prefix={SpanText("⌕",color=SpanTheme.colors.muted,size=20)},suffix={if(query.isNotEmpty())SpanCloseButton({onQueryChange("")},enabled=enabled)})
}
@Composable fun SpanInputOtp(value:String,onValueChange:(String)->Unit,modifier:Modifier=Modifier,length:Int=6,enabled:Boolean=true){
    require(length>0)
    val c=SpanTheme.colors; val shape=RoundedCornerShape(10.dp)
    BasicTextField(value,{onValueChange(it.filter(Char::isDigit).take(length))},modifier,enabled=enabled,singleLine=true,keyboardOptions=KeyboardOptions(keyboardType=KeyboardType.NumberPassword),
        decorationBox={inner->
            Box{
                // The actual editable field covers the slots, preserving native focus and IME.
                Row(horizontalArrangement=Arrangement.spacedBy(6.dp)){
                    repeat(length){i->Box(Modifier.size(42.dp,48.dp).background(c.surface,shape).border(1.dp,if(i==value.length)c.accent else c.border,shape),contentAlignment=Alignment.Center){SpanText(value.getOrNull(i)?.toString()?:"–",color=if(i<value.length)c.foreground else c.muted)}}
                }
                Box(Modifier.matchParentSize().alpha(0f)){inner()}
            }
        })
}
