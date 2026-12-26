package dev.span.host

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.material3.Surface
import androidx.compose.material3.LocalContentColor
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import dev.span.ui.*

private val focusedVariants=mapOf("button" to setOf("sizes","variants","disabled-state","width-alignment","with-icons","icon-only"),"checkbox" to setOf("basic-usage","states"),"switch" to setOf("default","states"),"accordion" to setOf("default-variant","surface-variant","multiple-selection","without-separators"))
fun hasFocusedVariant(id:String,variant:String)=focusedVariants[id]?.contains(variant)==true

/** Original compact vector icons drawn by the native Compose canvas. */
@Composable private fun FocusIcon(kind:String, dimension:Int = 16, tint:Color = LocalContentColor.current){
    Canvas(Modifier.size(dimension.dp)){
        val u=size.width/24f
        fun point(x:Float,y:Float)=Offset(x*u,y*u)
        fun line(x:Float,y:Float,x2:Float,y2:Float)=
            drawLine(tint,point(x,y),point(x2,y2),2*u,StrokeCap.Round)
        fun outline(p:Path)=drawPath(p,tint,style=Stroke(width=1.8f*u,cap=StrokeCap.Round))
        when(kind){
            "add"->{line(12f,4f,12f,20f);line(4f,12f,20f,12f)}
            "download"->{line(12f,3f,12f,15f);line(7f,10f,12f,15f);line(12f,15f,17f,10f)
                val p=Path().apply{moveTo(4*u,16*u);lineTo(4*u,21*u);lineTo(20*u,21*u);lineTo(20*u,16*u)};outline(p)}
            "delete"->{line(4f,6f,20f,6f);line(9f,3f,15f,3f);line(9f,9f,9f,18f);line(15f,9f,15f,18f)
                val p=Path().apply{moveTo(6*u,6*u);lineTo(7*u,21*u);lineTo(17*u,21*u);lineTo(18*u,6*u)};outline(p)}
            "attach"->{val p=Path().apply{moveTo(18*u,7*u);lineTo(10*u,15*u);cubicTo(7*u,18*u,4*u,15*u,7*u,12*u)
                lineTo(15*u,4*u);cubicTo(20*u,-1*u,25*u,5*u,20*u,10*u)
                lineTo(11*u,19*u);cubicTo(5*u,25*u,-1*u,18*u,4*u,13*u);lineTo(12*u,5*u)};outline(p)}
            "favorite"->{val p=Path().apply{moveTo(12*u,21*u);cubicTo(-5*u,11*u,4*u,-2*u,12*u,6*u)
                cubicTo(20*u,-2*u,29*u,11*u,12*u,21*u);close()};drawPath(p,tint)}
            "bag"->{val p=Path().apply{moveTo(5*u,8*u);lineTo(19*u,8*u);lineTo(21*u,21*u);lineTo(3*u,21*u);close()
                moveTo(8*u,9*u);lineTo(8*u,5*u);cubicTo(8*u,1*u,16*u,1*u,16*u,5*u);lineTo(16*u,9*u)};outline(p)}
            "receipt"->{val p=Path().apply{moveTo(5*u,3*u);lineTo(19*u,3*u);lineTo(19*u,21*u);lineTo(15*u,18*u);lineTo(12*u,21*u);lineTo(9*u,18*u);lineTo(5*u,21*u);close()};outline(p)
                line(8f,8f,16f,8f);line(8f,12f,16f,12f)}
            "box"->{val p=Path().apply{moveTo(12*u,3*u);lineTo(21*u,7*u);lineTo(21*u,17*u);lineTo(12*u,22*u);lineTo(3*u,17*u);lineTo(3*u,7*u);close()
                moveTo(3*u,7*u);lineTo(12*u,12*u);lineTo(21*u,7*u);moveTo(12*u,12*u);lineTo(12*u,22*u)};outline(p)}
            "globe"->{drawCircle(tint,radius=9*u,style=Stroke(1.8f*u));drawOval(tint,topLeft=point(8f,3f),size=Size(8*u,18*u),style=Stroke(1.5f*u));line(3f,12f,21f,12f)}
        }
    }
}
private data class FocusField(val title:String,val detail:String,val initial:Boolean,val disabled:Boolean=false)

@Composable private fun FocusedFields(values:List<FocusField>,checkbox:Boolean,usage:String){
    val fields=remember(usage){mutableStateMapOf<String,Boolean>()}
    Surface(Modifier.fillMaxWidth(),shape=RoundedCornerShape(16.dp),color=SpanTheme.colors.surface){
        Column(Modifier.padding(16.dp),verticalArrangement=Arrangement.spacedBy(13.dp)){
            values.forEachIndexed{index,field->
                if(index>0) androidx.compose.material3.HorizontalDivider(color=SpanTheme.colors.border)
                val checked=fields[field.title]?:field.initial
                val toggle:(Boolean)->Unit={if(!field.disabled)fields[field.title]=it}
                Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(12.dp),
                    verticalAlignment=if(checkbox)Alignment.Top else Alignment.CenterVertically){
                    if(checkbox) SpanCheckbox(checked,toggle,enabled=!field.disabled,secondary=true,label=field.title)
                    Column(Modifier.weight(1f).alpha(if(field.disabled).5f else 1f)
                        .clickable(enabled=!field.disabled){toggle(!checked)}){
                        SpanLabel(field.title);SpanDescription(field.detail)
                    }
                    if(!checkbox) SpanSwitch(checked,toggle,enabled=!field.disabled,label=field.title)
                }
            }
        }
    }
}

private data class FocusFaq(val id:String,val title:String,val detail:String,val icon:String)
private val focusFaqRows=listOf(
    FocusFaq("1","How do I place an order?","Add items to your cart, then open checkout to pay by card or wallet. We'll email your confirmation within a few minutes.","bag"),
    FocusFaq("2","Can I modify or cancel my order?","You can change or cancel an order free of charge within two hours of placing it. After that your parcel may already be packed, so contact support and we'll help where we can.","receipt"),
    FocusFaq("3","How much does shipping cost?","Standard delivery is free on orders over \$50. Below that it's a flat \$4.99.","box"),
    FocusFaq("4","Do you ship internationally?","We deliver to more than 60 countries, usually within 7 to 14 business days. Any customs duties are calculated and shown at checkout before you pay.","globe")
)

/** Dedicated root configurations delegate selection and measured springs to the
 * verified library's actual SpanAccordionGroup, rather than copying animation. */
@Composable private fun FocusedFaq(usage:String){
    val multiple=usage=="multiple-selection"
    val noSeparators=usage=="without-separators"
    val surface=usage=="surface-variant"||multiple
    var selected by remember(usage){mutableStateOf(when{
        usage=="default-variant"->setOf("2")
        multiple->setOf("1","3")
        else->emptySet()
    })}
    SpanAccordionGroup(
        entries=focusFaqRows.take(if(multiple||noSeparators)3 else 4).map{row->
            SpanAccordionEntry(row.id,row.title,leading={FocusIcon(row.icon,16,SpanTheme.colors.muted)},
                leadingSpacing=12.dp,accessibilityLabel=row.title,
                content={Text(row.detail,Modifier.padding(horizontal=28.dp),color=SpanTheme.colors.muted,fontSize=16.sp,lineHeight=24.sp)})
        },selected=selected,onSelectedChange={selected=it},
        variant=if(surface)SpanAccordionVariant.Surface else SpanAccordionVariant.Default,
        selection=if(multiple)SpanAccordionSelection.Multiple else SpanAccordionSelection.Single,
        hideSeparator=noSeparators
    )
}

/** Native Compose ports of the specified distinct reference usage examples. */
@Composable fun FocusedSpanExample(id:String,usage:String){
    var count by remember(usage){mutableIntStateOf(0)}
    var selected by remember(usage){mutableStateOf(true)}
    var invalid by remember(usage){mutableStateOf(true)}
    if(id=="accordion"){FocusedFaq(usage);return}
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
    if(id=="checkbox"&&usage=="basic-usage"){
        FocusedFields(listOf(
            FocusField("Subscribe to newsletter","Get weekly updates about new features and tips",true),
            FocusField("Marketing communications","Receive promotional emails and special offers",false),
            FocusField("Accept terms and conditions","Agree to our Terms of Service and Privacy Policy",false)
        ),checkbox=true,usage=usage)
        return
    }
    if(id=="switch"){
        val values=if(usage=="states")listOf(
            FocusField("Email notifications","Receive notifications via email",true),
            FocusField("Push notifications","This feature is currently unavailable",false,disabled=true)
        )else listOf(
            FocusField("Enable notifications","Receive push notifications about your account activity",false),
            FocusField("Dark mode","Switch between light and dark theme",false),
            FocusField("Auto-update","Automatically download and install updates",true)
        )
        FocusedFields(values,checkbox=false,usage=usage);return
    }
    Column(Modifier.fillMaxWidth(),verticalArrangement=Arrangement.spacedBy(16.dp)){
        when(usage){
            "width-alignment"->{
                SpanButton({count++},modifier=Modifier.fillMaxWidth()){Box(Modifier.fillMaxWidth(),contentAlignment=Alignment.Center){Text("Full Width Button")}}
                listOf("Start" to Alignment.Start,"Center" to Alignment.CenterHorizontally,"End" to Alignment.End).forEach{(label,align)->
                    SpanButton({count++},modifier=Modifier.align(align),variant=SpanVariant.Secondary,size=SpanSize.Small){Text(label,color=SpanTheme.colors.accent)}
                }
            }
            "with-icons"->{
                SpanButton({count++},modifier=Modifier.fillMaxWidth()){
                    Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(8.dp,Alignment.CenterHorizontally),verticalAlignment=Alignment.CenterVertically){
                        FocusIcon("add");Text("Add Member")
                    }
                }
                SpanButton({count++},modifier=Modifier.fillMaxWidth(),variant=SpanVariant.Secondary){
                    Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(8.dp,Alignment.CenterHorizontally),verticalAlignment=Alignment.CenterVertically){
                        Text("Download",color=SpanTheme.colors.accent);FocusIcon("download",tint=SpanTheme.colors.accent)
                    }
                }
                SpanButton({count++},modifier=Modifier.fillMaxWidth(),variant=SpanVariant.Danger){
                    Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(8.dp,Alignment.CenterHorizontally),verticalAlignment=Alignment.CenterVertically){
                        FocusIcon("delete",15);Text("Delete")
                    }
                }
            }
            "icon-only"->{
                Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceEvenly,verticalAlignment=Alignment.CenterVertically){
                    SpanButton({count++},modifier=Modifier.semantics{contentDescription="Attach file"},size=SpanSize.Small,iconOnly=true){FocusIcon("attach")}
                    SpanButton({count++},modifier=Modifier.semantics{contentDescription="Favorite"},variant=SpanVariant.Secondary,iconOnly=true){FocusIcon("favorite",18,SpanTheme.colors.danger)}
                    SpanButton({count++},modifier=Modifier.semantics{contentDescription="Delete"},variant=SpanVariant.Danger,size=SpanSize.Large,iconOnly=true){FocusIcon("delete",18)}
                }
            }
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
