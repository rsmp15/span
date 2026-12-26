package dev.span.host

import androidx.compose.foundation.layout.*
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import dev.span.ui.*

private val focusedVariants=mapOf("button" to setOf("sizes","variants","disabled-state"),"checkbox" to setOf("states"))
fun hasFocusedVariant(id:String,variant:String)=focusedVariants[id]?.contains(variant)==true

/** Native Compose ports of the specified distinct reference usage examples. */
@Composable fun FocusedSpanExample(id:String,usage:String){
    var count by remember(usage){mutableIntStateOf(0)}
    var selected by remember(usage){mutableStateOf(true)}
    var invalid by remember(usage){mutableStateOf(true)}
    if(id=="checkbox"&&usage=="states"){
        Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceEvenly){
            Column(horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(8.dp)){
                SpanCheckbox(selected,{selected=it},label="Default");SpanDescription("Default")
            }
            Column(horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(8.dp)){
                SpanCheckbox(invalid,{invalid=it},invalid=true,label="Invalid");SpanDescription("Invalid")
            }
            Column(horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(8.dp)){
                SpanCheckbox(true,{},enabled=false,label="Disabled");SpanDescription("Disabled")
            }
        }
        return
    }
    Column(Modifier.fillMaxWidth(),verticalArrangement=Arrangement.spacedBy(16.dp)){
        when(usage){
            "sizes"->SpanSize.entries.forEach{size->
                SpanButton({count++},modifier=Modifier.fillMaxWidth(),size=size){
                    Box(Modifier.fillMaxWidth(),contentAlignment=Alignment.Center){Text(size.name+" Button")}
                }
            }
            "variants"->SpanVariant.entries.forEach{variant->
                SpanButton({count++},modifier=Modifier.fillMaxWidth(),variant=variant){
                    Box(Modifier.fillMaxWidth(),contentAlignment=Alignment.Center){Text(if(variant==SpanVariant.DangerSoft)"Danger Soft" else variant.name)}
                }
            }
            "disabled-state"->{
                SpanButton({},modifier=Modifier.fillMaxWidth(),enabled=false,loading=true){Text("Loading")}
                SpanButton({},modifier=Modifier.fillMaxWidth(),variant=SpanVariant.Secondary,enabled=false,loading=true){Text("Loading")}
                SpanButton({},modifier=Modifier.fillMaxWidth(),variant=SpanVariant.Tertiary,enabled=false){Text("Access Denied")}
            }
            else->error("Unsupported focused usage variant")
        }
        if(usage!="disabled-state")SpanDescription("Clicks: "+count)
    }
}
