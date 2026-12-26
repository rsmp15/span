package dev.span.catalog

import android.os.Bundle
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
    override fun onCreate(savedInstanceState:Bundle?){super.onCreate(savedInstanceState);setContent{Catalog()}}
}
@OptIn(ExperimentalMaterial3Api::class)
@Composable fun Catalog(){
    var current by rememberSaveable{mutableStateOf<String?>(null)}
    var dark by rememberSaveable{mutableStateOf(false)}
    BackHandler(current!=null){current=null}
    SpanTheme(dark){
        Scaffold(containerColor=SpanTheme.colors.background,topBar={
            TopAppBar(title={SpanText(current?:"Span • Compose",size=20)},
                navigationIcon={if(current!=null)TextButton({current=null},modifier=Modifier.testTag("catalog-back")){Text("Back")}},
                actions={TextButton({dark=!dark}){Text(if(dark)"Light" else "Dark")}})
        }){padding->
            if(current==null) LazyColumn(Modifier.testTag("catalog-list").padding(padding).fillMaxSize().padding(horizontal=16.dp),verticalArrangement=Arrangement.spacedBy(8.dp)){
                items(componentIds+motionComponentIds){id->SpanCard(Modifier.testTag("catalog-$id"),title=id){SpanLinkButton("Open example",{current=id})}}
            }else key(current){Column(Modifier.padding(padding).fillMaxSize().verticalScroll(rememberScrollState()).padding(16.dp).testTag("example-"+current),verticalArrangement=Arrangement.spacedBy(16.dp)){
                SpanDescription("Native Jetpack Compose component • independent Span adaptation")
                if(current!!.startsWith("motion-")) MotionTheme(dark){MotionExample(current!!.removePrefix("motion-"))} else ComponentExample(current!!)
            }}
        }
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
        "accordion"->{
            SpanAccordion("What is Span?",open,{open=it}){SpanDescription("One design system across native frameworks.")}
            SpanAccordion("Can I theme it?",checked,{checked=it}){SpanDescription("Switch between light and dark from the catalog.")}
        }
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
        "checkbox"->{SpanControlField("Accept terms", "Required"){SpanCheckbox(checked,{checked=it})};SpanCheckbox(false,{},enabled=false);SpanCheckbox(false,{checked=it},invalid=true)}
        "chip"->{SpanStatus.entries.forEach{s->SpanChip(s.name,status=s)};if(!checked)SpanChip("Dismissible",onRemove={checked=true})}
        "close-button"->{if(!checked)SpanCloseButton({checked=true});SpanButton({checked=false}){Text("Reset")}}
        "control-field"->SpanControlField("Notifications","Manage notifications"){SpanSwitch(checked,{checked=it})}
        "description"->{SpanLabel("Email address");SpanDescription("We will never share your email.")}
        "dialog"->{SpanButton({open=true}){Text("Open dialog")};SpanDialog(open,{open=false},"Confirm deletion","This is an example.",onConfirm={open=false;count++});SpanText("Confirmed: "+count)}
        "field-error"->{SpanInput(text,{text=it},placeholder="Required",invalid=text.isBlank());if(text.isBlank())SpanFieldError("Please enter a value")}
        "glass-view"->Box(Modifier.fillMaxWidth().background(SpanTheme.colors.accent).padding(16.dp)){SpanGlassView{SpanText("Translucent surface")}}
        "input"->SpanInput(text,{text=it},placeholder="Enter text")
        "input-group"->SpanInputGroup(text,{text=it},placeholder="Your username",prefix={SpanText("@")},suffix={SpanText(".com")})
        "input-otp"->SpanInputOtp(text,{text=it})
        "label"->{SpanLabel("Name",required=true);SpanInput(text,{text=it},placeholder="Full name")}
        "link-button"->{SpanLinkButton("Open resource",{count++});SpanText("Clicks: "+count)}
        "list-group"->{SpanListGroup(options,onItemClick={selection=it});SpanText("Selected: "+selection)}
        "menu"->{Box{SpanButton({open=true}){Text("Open menu")};SpanMenu(open,{open=false},options,{selection=it})};SpanText("Selected: "+selection)}
        "popover"->Box{SpanButton({open=true}){Text("Show details")};SpanPopover(open,{open=false}){SpanDescription("Anchored details");TextButton({open=false}){Text("Close")}}}
        "portal"->{SpanButton({open=true}){Text("Open portal")};SpanPortal(open,{open=false}){SpanCard(title="Portal content"){SpanButton({open=false}){Text("Close")}}}}
        "pressable-feedback"->{SpanPressableFeedback({count++}){SpanCard(title="Press me")};SpanText("Clicks: "+count)}
        "radio"->{SpanRadio(checked,{checked=!checked});SpanRadio(false,{},enabled=false);SpanRadio(true,{},invalid=true)}
        "radio-group"->SpanRadioGroup(options,selection,{selection=it})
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
        "toast"->{val host=remember{SnackbarHostState()};val scope=rememberCoroutineScope();SpanButton({scope.launch{host.showSnackbar("Changes saved",actionLabel="Dismiss")}}){Text("Show toast")};SpanToast(host)}
    }
}
