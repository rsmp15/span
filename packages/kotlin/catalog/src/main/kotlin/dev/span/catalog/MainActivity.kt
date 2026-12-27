package dev.span.catalog

import android.os.Bundle
import android.content.pm.ApplicationInfo
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import dev.span.ui.*
import dev.span.ui.motion.MotionTheme
import kotlinx.coroutines.launch

val componentIds = listOf(
    "accordion","alert","avatar","bottom-sheet","button","card","checkbox","chip","close-button","control-field",
    "description","dialog","field-error","glass-view","input","input-group","input-otp","label","link-button","list-group",
    "menu","popover","portal","pressable-feedback","radio","radio-group","scroll-shadow","search-field","select","separator",
    "skeleton","skeleton-group","slider","spinner","sub-menu","surface","switch","tabs","tag-group","text","text-area",
    "text-field","theme-background","toast"
)
class MainActivity : ComponentActivity(){
    override fun onCreate(savedInstanceState:Bundle?){
        super.onCreate(savedInstanceState)
        // Same real catalog composables, available without navigation chrome only in debug capture builds.
        val captureId=if((applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE)!=0)
            intent.getStringExtra("span_capture_component")?.takeIf{it in componentIds+motionComponentIds+glassComponentIds+advancedComponentIds}
        else null
        val captureDark=intent.getStringExtra("span_capture_theme")=="dark"
        setContent{if(captureId!=null)CaptureCatalog(captureId,captureDark)else Catalog()}
    }
}
private val options=listOf(SpanOption("standard","Standard","5–7 business days"),SpanOption("express","Express","2–3 business days"),SpanOption("next","Next-day",enabled=false))

@Composable fun ComponentExample(id:String){
    var enabled by rememberSaveable{mutableStateOf(true)}
    var checked by rememberSaveable{mutableStateOf(false)}
    var open by rememberSaveable{mutableStateOf(false)}
    var text by rememberSaveable{mutableStateOf("")}
    var detail by rememberSaveable{mutableStateOf("")}
    var count by rememberSaveable{mutableIntStateOf(0)}
    var selection by rememberSaveable{mutableStateOf("standard")}
    var amount by rememberSaveable{mutableFloatStateOf(30f)}
    var selectedItems by remember{mutableStateOf(setOf<String>())}
    var tags by remember{mutableStateOf(listOf("Design","Kotlin","Compose"))}
    var range by remember{mutableStateOf(20f..75f)}
    when(id){
        "accordion"->HeroAccordionVariants()
        "alert"->{
            SpanAlert("Information","Review this notice.",onDismiss={checked=true})
            if(!checked)SpanAlert("Success","Your changes were saved.",status=SpanStatus.Success,onDismiss={checked=true})
            SpanAlert("Warning","Check your details.",status=SpanStatus.Warning)
            SpanAlert("Error","Please try again.",status=SpanStatus.Danger)
        }
        "avatar"->Row(horizontalArrangement=Arrangement.spacedBy(12.dp)){SpanAvatar("SP",size=SpanSize.Small);SpanAvatar("SP");SpanAvatar("SP",size=SpanSize.Large)}
        "bottom-sheet"->{SpanButton({open=true}){Text("Open bottom sheet")};SpanBottomSheet(open,{open=false}){SpanText("Choose action");SpanButton({open=false}){Text("Done")}}}
        "button"->{
            SpanVariant.entries.forEach{v->SpanButton({count++},variant=v){Text(v.name)}}
            SpanButton({count++},size=SpanSize.Small){Text("Small")}
            SpanButton({count++},size=SpanSize.Large){Text("Large")}
            SpanButton({},enabled=false){Text("Disabled")}
            SpanButton({},loading=true){Text("Loading")}
            SpanText("Clicks: "+count)
        }
        "card"->SpanCard(title="Design system",description="A card body and footer"){SpanText("Reusable content");SpanButton({count++}){Text("Action "+count)}}
        "checkbox"->HeroCheckboxVariants()
        "chip"->{SpanStatus.entries.forEach{s->SpanChip(s.name,status=s)};if(!checked)SpanChip("Dismissible",onRemove={checked=true})}
        "close-button"->{if(!checked)SpanCloseButton({checked=true});SpanButton({checked=false}){Text("Reset")}}
        "control-field"->SpanControlField("Notifications","Manage notifications"){SpanSwitch(checked,{checked=it})}
        "description"->{SpanLabel("Email address");SpanDescription("We will never share your email.")}
        "dialog"->{SpanButton({open=true;detail="Open"}){Text("Open dialog")}
            SpanDialog(open,{open=false;detail="Dismissed"},"Confirm deletion","This is an example.",onConfirm={open=false;detail="Confirmed";count++})
            SpanText("Dialog: "+detail.ifEmpty{"Closed"});SpanText("Confirmed: "+count)}
        "field-error"->{SpanInput(text,{text=it},placeholder="Required",invalid=text.isBlank());if(text.isBlank())SpanFieldError("Please enter a value")}
        "glass-view"->Box(Modifier.fillMaxWidth().background(SpanTheme.colors.accent).padding(16.dp)){SpanGlassView{SpanText("Translucent surface")}}
        "input"->SpanInput(text,{text=it},placeholder="Enter text")
        "input-group"->SpanInputGroup(text,{text=it},placeholder="Your username",prefix={SpanText("@")},suffix={SpanText(".com")})
        "input-otp"->SpanInputOtp(text,{text=it})
        "label"->{SpanLabel("Name",required=true);SpanInput(text,{text=it},placeholder="Full name")}
        "link-button"->{SpanLinkButton("Open resource",{count++});SpanText("Clicks: "+count)}
        "list-group"->{SpanListGroup(options,onItemClick={selection=it});SpanText("Selected: "+selection)}
        "menu"->{Box{SpanButton({open=true}){Text("Open menu")};SpanMenu(open,{open=false},options,{selection=it})};SpanText("Selected: "+selection)}
        "popover"->{Box{SpanButton({open=true}){Text("Show details")};SpanPopover(open,{open=false},width=240.dp){SpanDescription("Anchored details");SpanButton({open=false},variant=SpanVariant.Ghost){Text("Close")}}};SpanText(if(open)"Popover: Open"else"Popover: Closed")}
        "portal"->{SpanButton({open=true}){Text("Open portal")};SpanPortal(open,{open=false}){SpanCard(title="Portal content"){SpanButton({open=false}){Text("Close")}}}}
        "pressable-feedback"->{SpanPressableFeedback({count++}){SpanCard(title="Press me")};SpanText("Clicks: "+count)}
        "radio"->{
            Row(verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(12.dp)){SpanRadio(checked,{checked=!checked},label="Default radio");SpanText("Default")}
            Row(verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(12.dp)){SpanRadio(false,{},enabled=false,label="Disabled radio");SpanText("Disabled")}
            Row(verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(12.dp)){SpanRadio(true,{},invalid=true,label="Invalid radio");SpanText("Invalid")}
            SpanText(if(checked)"Radio: On"else"Radio: Off")
        }
        "radio-group"->{SpanRadioGroup(options,selection,{selection=it});SpanText("Radio group: "+selection)}
        "scroll-shadow"->SpanScrollShadow{repeat(15){SpanText("Row "+it,Modifier.padding(12.dp));SpanSeparator()}}
        "search-field"->{SpanSearchField(text,{text=it});options.filter{it.label.contains(text,ignoreCase=true)}.forEach{SpanText(it.label)}}
        "select"->{SpanSelect(options,selectedItems,{selectedItems=it},multiple=true);SpanSelect(options,setOf(selection),{selection=it.firstOrNull().orEmpty()},presentation=SpanSelectPresentation.Dialog);SpanSelect(options,setOf(selection),{selection=it.firstOrNull().orEmpty()},presentation=SpanSelectPresentation.BottomSheet)}
        "separator"->{SpanText("Section A");SpanSeparator();SpanText("Section B");Row(horizontalArrangement=Arrangement.spacedBy(12.dp)){SpanText("One");SpanSeparator(vertical=true);SpanText("Two")}}
        "skeleton"->{SpanSkeleton(Modifier.fillMaxWidth(),height=40.dp,animated=!checked);SpanButton({checked=!checked}){Text("Toggle animation")}}
        "skeleton-group"->SpanSkeletonGroup()
        "slider"->{SpanText("Volume "+amount.toInt());SpanSlider(amount,{amount=it});SpanRangeSlider(range,{range=it})}
        "spinner"->Row(horizontalArrangement=Arrangement.spacedBy(12.dp)){SpanSpinner(size=16.dp);SpanSpinner();SpanSpinner(size=40.dp)}
        "sub-menu"->{SpanSubMenu("Share",open,{open=it},options,{selection=it});SpanText(selection)}
        "surface"->SpanSurfaceVariant.entries.forEach{v->SpanSurface(Modifier.fillMaxWidth(),variant=v){SpanText(v.name,Modifier.padding(16.dp))}}
        "switch"->{SpanControlField("Airplane mode"){SpanSwitch(checked,{checked=it})};SpanSwitch(true,{},enabled=false)}
        "tabs"->{
            val tabs=listOf(SpanTab("standard","General"),SpanTab("appearance","Appearance"),SpanTab("profile","Profile"))
            SpanTabs(tabs,selection,{selection=it}){SpanText("Tab: "+it)}
            SpanTabs(tabs,selection,{selection=it},secondary=true){SpanDescription("Panel: "+it)}
        }
        "tag-group"->{SpanTagGroup(tags,onRemove={tags=tags-it});SpanButton({tags=tags+("Tag "+tags.size)}){Text("Add tag")}}
        "text"->{SpanText("Heading",size=24);SpanText("Body");SpanDescription("Muted supporting text")}
        "text-area"->SpanTextArea(text,{text=it},placeholder="Write a message")
        "text-field"->SpanTextField("Email",text,{text=it},placeholder="name@example.com",required=true,error=if(text.isNotEmpty()&&!text.contains('@'))"Enter a valid email" else null)
        "theme-background"->SpanThemeBackground(Modifier.fillMaxWidth().height(100.dp)){SpanText("The current theme background",Modifier.padding(16.dp))}
        "toast"->{
            val host=rememberSpanToastState()
            SpanButton({count++;host.show(SpanToastMessage("Changes saved $count","A real stacked notification.",SpanStatus.Success,durationMillis=null,dismissButton=true))}){Text("Show toast")}
            SpanButton({host.hideAll()},variant=SpanVariant.Ghost){Text("Dismiss all")}
            SpanText("Toasts: "+host.activeCount)
            SpanToastHost(host)
        }
    }
}
