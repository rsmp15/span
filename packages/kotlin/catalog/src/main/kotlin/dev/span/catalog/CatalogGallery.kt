package dev.span.catalog

import androidx.activity.compose.BackHandler
import android.app.Activity
import androidx.core.view.WindowCompat
import androidx.compose.animation.Crossfade
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.platform.LocalSoftwareKeyboardController
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import dev.span.ui.*
import dev.span.ui.motion.MotionTheme

internal enum class GalleryGroup(val label:String,val glyph:String){
    Glass("Glass","◇"), Advanced("Advanced","✣"), Actions("Actions","↗"), Forms("Forms","✓"), Layout("Layout","▦"), Overlays("Overlays","▤"),
    Display("Display","◐"), Motion("Motion","≈"), Agents("AI & Chat","✳")
}
internal data class GalleryEntry(val id:String,val title:String,val group:GalleryGroup,val motion:Boolean,val summary:String)
private val groupsBySlug=mapOf(
    GalleryGroup.Actions to setOf("button","close-button","link-button","pressable-feedback","add-to-cart","bookmark-button","copy-button","follow-button","like-button","lock-toggle","mute-toggle","notification-bell","upvote-button","slide-button","expandable-control"),
    GalleryGroup.Forms to setOf("checkbox","control-field","field-error","input","input-group","input-otp","label","radio","radio-group","search-field","select","slider","switch","text-area","text-field","color-picker","keypad","multi-select","otp-input","range-slider","star-rating","wheel-picker"),
    GalleryGroup.Layout to setOf("accordion","card","glass-view","list-group","scroll-shadow","separator","surface","tabs","theme-background","bouncy-accordion","sortable-stack","swipe-deck","swipeable-list"),
    GalleryGroup.Overlays to setOf("bottom-sheet","dialog","menu","popover","portal","sub-menu","toast","morphing-modal"),
    GalleryGroup.Motion to setOf("animated-badge","confetti","number","text-animation","loader","spinner","skeleton","skeleton-group"),
    GalleryGroup.Agents to setOf("agent-activity","approval-card","citations","code-block","file-diff","image-generation","loading-states","message","message-bubble","message-scroller","prompt-input","streaming-response","todo-list","tool-approval","tool-result","voice-orb")
)
private val summaries=mapOf(
    "accordion" to "Expandable sections", "add-to-cart" to "Quantity stepper", "agent-activity" to "Live activity log", "alert" to "Status feedback",
    "animated-badge" to "Animated status pill", "approval-card" to "Decision flow", "avatar" to "Profile identity",
    "avatar-group" to "Overlapping members", "before-after" to "Draggable comparison", "bookmark-button" to "Save and unsave",
    "bottom-sheet" to "Bottom-edge overlay", "bouncy-accordion" to "Spring disclosure", "button" to "Interactive action",
    "card" to "Grouped content", "checkbox" to "Boolean choice", "chip" to "Compact status", "citations" to "Source references",
    "close-button" to "Dismiss action", "code-block" to "Code and copy", "color-picker" to "Color selection",
    "confetti" to "Celebration particles", "control-field" to "Label and control", "copy-button" to "Clipboard confirmation",
    "description" to "Supporting text", "dialog" to "Focused confirmation", "donut" to "Circular progress",
    "expandable-control" to "Expanding actions", "field-error" to "Validation message", "file-diff" to "Text changes",
    "follow-button" to "Follow state", "glass-view" to "Translucent surface", "image-generation" to "Generation lifecycle",
    "image-viewer" to "Zoomable media", "input" to "Editable text", "input-group" to "Compound text field",
    "input-otp" to "Verification code", "keypad" to "Numeric input", "label" to "Accessible field name",
    "like-button" to "Reaction and count", "line-chart" to "Interactive data line", "link-button" to "Text action",
    "list-group" to "Grouped rows", "loader" to "Activity indicator", "loading-states" to "Agent progress",
    "lock-toggle" to "Lock state", "menu" to "Choice menu", "message" to "Chat message row",
    "message-bubble" to "Conversation bubble", "message-scroller" to "Follow the conversation", "morphing-modal" to "Expandable dialog",
    "multi-select" to "Multiple choices", "mute-toggle" to "Audio state", "notification-bell" to "Unread notifications",
    "number" to "Changing numbers", "otp-input" to "Verification code", "popover" to "Anchored overlay",
    "portal" to "Root overlay", "pressable-feedback" to "Touch response", "prompt-input" to "Message composer",
    "radio" to "Single choice", "radio-group" to "Grouped choices", "range-slider" to "Stepped adjustment",
    "scroll-shadow" to "Overflow hint", "search-field" to "Search input", "select" to "Option selection",
    "separator" to "Visual divider", "skeleton" to "Loading placeholder", "skeleton-group" to "Grouped placeholders",
    "slide-button" to "Swipe to confirm", "slider" to "Value adjustment", "sortable-stack" to "Drag to reorder",
    "sparkline" to "Compact data trend", "spinner" to "Loading progress", "star-rating" to "Rating control",
    "streaming-response" to "Streaming reply", "sub-menu" to "Nested options", "surface" to "Layered container",
    "swipe-deck" to "Swipe cards", "swipeable-list" to "Swipe actions", "switch" to "On and off",
    "tabs" to "Panel navigation", "tag-group" to "Removable tags", "text" to "Text hierarchy",
    "text-animation" to "Animated typography", "text-area" to "Multiline input", "text-field" to "Labeled field",
    "theme-background" to "Theme colors", "toast" to "Transient notification", "todo-list" to "Task progress",
    "tool-approval" to "Permission decision", "tool-result" to "Tool output", "upvote-button" to "Vote and count",
    "voice-orb" to "Voice activity", "wheel-picker" to "Scrollable choices"
)
private val glassSummaries=mapOf("glass-button" to "Glass action pill","glass-toolbar" to "Glass action toolbar","glass-tab-bar" to "Glass tab navigation","glass-navigation-bar" to "Glass navigation controls","glass-morphing-controls" to "Morphing glass actions","glass-sheet" to "Glass overlay panel","glass-search-bar" to "Glass search field","glass-segmented-control" to "Glass sliding selection","glass-slider" to "Glass value adjustment","glass-switch" to "Glass lens toggle","glass-menu" to "Glass action menu","glass-card" to "Glass content surface")
private val advancedSummaries=mapOf("autocomplete" to "Searchable suggestion list","combo-box" to "Editable choice with custom values","morph-tabs" to "Spring selection indicator","number-stepper" to "Bounded quantity","progress-bar" to "Determinate horizontal progress","progress-circle" to "Determinate circular progress","date-picker" to "Android calendar picker","flip-card" to "Animated two-sided card","timeline" to "Selectable event timeline","model-selector" to "Search and choose a model","chat-attachment" to "Android document picker","parallax-carousel" to "Swipe cards with parallax","stack-carousel" to "Layered swipe gallery","swipe-actions" to "Drag to reveal actions","draggable-card" to "Freeform bounded drag")
private fun galleryTitle(slug:String)=slug.split("-").joinToString(" "){if(it=="otp")"OTP" else it.replaceFirstChar(Char::uppercase)}
internal val galleryEntries=(componentIds+motionComponentIds+glassComponentIds+advancedComponentIds).map{id->
    val slug=id.removePrefix("motion-")
    GalleryEntry(id,galleryTitle(slug),if(id in glassComponentIds)GalleryGroup.Glass else if(id in advancedComponentIds)GalleryGroup.Advanced else groupsBySlug.entries.firstOrNull{slug in it.value}?.key?:GalleryGroup.Display,id.startsWith("motion-") && id !in advancedComponentIds,summaries[slug]?:if(id in glassComponentIds)glassSummaries[slug]?:"Android native glass" else if(id in advancedComponentIds)advancedSummaries[slug]?:"Original native control" else "Native component")
}
private val galleryAccent=Color(0xFF166BDA)
@Composable private fun LibraryPill(label:String,motion:Boolean,modifier:Modifier=Modifier){
    val c=SpanTheme.colors;val tint=if(motion)Color(0xFF7B51C4) else galleryAccent
    Box(modifier.clip(CircleShape).background(tint.copy(alpha=if(c.darkMode()).18f else .10f)).padding(horizontal=8.dp,vertical=3.dp)){
        Text(label,color=if(c.darkMode())if(motion)Color(0xFFC8AAFF)else Color(0xFF91BFFF) else tint,fontSize=10.sp,fontWeight=FontWeight.SemiBold)
    }
}
private fun SpanColors.darkMode()=background.red<.25f
@Composable private fun GalleryThumbnail(entry:GalleryEntry,modifier:Modifier=Modifier.fillMaxWidth()){
    val c=SpanTheme.colors
    val tone=if(entry.motion)Color(0xFF8963D1)else galleryAccent
    val slug=entry.id.removePrefix("motion-")
    val panel=if(c.darkMode())Color(0xFF24252A)else Color(0xFFF1F4F8)
    Box(modifier.height(56.dp).clip(RoundedCornerShape(10.dp)).background(panel),contentAlignment=Alignment.Center){
        when(slug){
            "button","add-to-cart","follow-button","slide-button","copy-button" -> Box(Modifier.clip(RoundedCornerShape(16.dp)).background(tone).padding(horizontal=14.dp,vertical=7.dp)){Text(if(slug=="add-to-cart")"＋ Add"else if(slug=="slide-button")"→ Slide"else"Action",color=Color.White,fontSize=12.sp,fontWeight=FontWeight.Medium)}
            "checkbox","radio","radio-group" -> Row(horizontalArrangement=Arrangement.spacedBy(7.dp),verticalAlignment=Alignment.CenterVertically){
                Box(Modifier.size(19.dp).clip(if(slug=="checkbox")RoundedCornerShape(5.dp)else CircleShape).background(tone),contentAlignment=Alignment.Center){Text(if(slug=="checkbox")"✓" else "•",color=Color.White,fontSize=14.sp)}
                Box(Modifier.width(38.dp).height(5.dp).clip(CircleShape).background(c.muted.copy(alpha=.35f)))
            }
            "switch","lock-toggle","mute-toggle" -> Box(Modifier.size(43.dp,24.dp).clip(CircleShape).background(tone)){Box(Modifier.align(Alignment.CenterEnd).padding(end=4.dp).size(16.dp).clip(CircleShape).background(Color.White))}
            "slider","range-slider","before-after" -> Box(Modifier.width(80.dp).height(24.dp),contentAlignment=Alignment.Center){Box(Modifier.fillMaxWidth().height(4.dp).clip(CircleShape).background(c.muted.copy(alpha=.25f)));Box(Modifier.align(Alignment.CenterStart).width(43.dp).height(4.dp).clip(CircleShape).background(tone));Box(Modifier.offset(x=3.dp).size(14.dp).clip(CircleShape).background(tone))}
            "input","text-field","input-group","search-field","prompt-input","text-area","otp-input","input-otp" -> Box(Modifier.width(100.dp).height(27.dp).clip(RoundedCornerShape(6.dp)).background(c.surface).border(1.dp,c.border,RoundedCornerShape(6.dp)).padding(start=8.dp),contentAlignment=Alignment.CenterStart){Text(if(slug=="search-field")"⌕ Search" else if(slug.contains("otp"))"• • • •" else "Aa  |",fontSize=12.sp,color=c.muted)}
            "avatar","avatar-group" -> Row(horizontalArrangement=Arrangement.spacedBy((-5).dp)){repeat(if(slug=="avatar")1 else 3){n->Box(Modifier.size(28.dp).clip(CircleShape).background(listOf(tone,Color(0xFF4A9E96),Color(0xFFD59A64))[n]).border(2.dp,panel,CircleShape),contentAlignment=Alignment.Center){Text(listOf("S","A","N")[n],fontSize=11.sp,color=Color.White)}}}
            "message","message-bubble","message-scroller","streaming-response" -> Column(verticalArrangement=Arrangement.spacedBy(3.dp),horizontalAlignment=Alignment.End){Box(Modifier.width(56.dp).height(13.dp).clip(RoundedCornerShape(8.dp)).background(tone));Box(Modifier.width(80.dp).height(13.dp).clip(RoundedCornerShape(8.dp)).background(c.muted.copy(alpha=.22f)))}
            "card","surface","glass-view","bottom-sheet","dialog","morphing-modal" -> Column(Modifier.width(80.dp).clip(RoundedCornerShape(7.dp)).background(c.surface).border(1.dp,c.border,RoundedCornerShape(7.dp)).padding(7.dp),verticalArrangement=Arrangement.spacedBy(4.dp)){Box(Modifier.width(44.dp).height(5.dp).clip(CircleShape).background(tone));Box(Modifier.fillMaxWidth().height(4.dp).clip(CircleShape).background(c.muted.copy(alpha=.28f)));Box(Modifier.width(36.dp).height(4.dp).clip(CircleShape).background(c.muted.copy(alpha=.28f)))}
            "star-rating" -> Text("★ ★ ★ ☆",color=Color(0xFFD99A24),fontSize=15.sp)
            "like-button" -> Text("♥  128",fontSize=17.sp,color=Color(0xFFE05B78))
            "number" -> Text("1,248",fontSize=23.sp,fontWeight=FontWeight.Bold,color=tone)
            "tabs","multi-select","tag-group","chip","animated-badge" -> Row(Modifier.clip(CircleShape).background(c.surface).padding(3.dp),horizontalArrangement=Arrangement.spacedBy(4.dp)){Box(Modifier.clip(CircleShape).background(tone).padding(horizontal=9.dp,vertical=4.dp)){Text("Active",fontSize=10.sp,color=Color.White)};Box(Modifier.padding(4.dp)){Text("Item",fontSize=10.sp,color=c.muted)}}
            else -> Text(entry.group.glyph,fontSize=25.sp,fontWeight=FontWeight.Medium,color=tone)
        }
    }
}
@Composable private fun EntryCard(entry:GalleryEntry,onOpen:()->Unit,modifier:Modifier=Modifier,compact:Boolean=false){
    val c=SpanTheme.colors;val shape=RoundedCornerShape(15.dp)
    val outer=modifier.testTag("catalog-${entry.id}").clip(shape).background(c.surface).border(1.dp,c.border,shape).padding(10.dp)
    if(compact){
        Row(outer,verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(10.dp)){
            GalleryThumbnail(entry,Modifier.width(62.dp))
            Column(Modifier.weight(1f),verticalArrangement=Arrangement.spacedBy(3.dp)){
                Row(verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(6.dp)){
                    LibraryPill(if(entry.group==GalleryGroup.Glass)"GLASS"else if(entry.group==GalleryGroup.Advanced)"ADVANCED"else if(entry.motion)"MOTION"else"CORE",entry.motion)
                    Text(entry.title,color=c.foreground,fontSize=14.sp,fontWeight=FontWeight.SemiBold,maxLines=1,overflow=TextOverflow.Ellipsis)
                }
                Text(entry.summary,color=c.muted,fontSize=11.sp,maxLines=1,overflow=TextOverflow.Ellipsis)
                OpenExampleAction(onOpen)
            }
        }
    }else Column(outer,verticalArrangement=Arrangement.spacedBy(7.dp)){
        GalleryThumbnail(entry)
        LibraryPill(if(entry.group==GalleryGroup.Glass)"GLASS"else if(entry.group==GalleryGroup.Advanced)"ADVANCED"else if(entry.motion)"MOTION"else"CORE",entry.motion)
        Text(entry.title,color=c.foreground,fontSize=15.sp,fontWeight=FontWeight.SemiBold,maxLines=1,overflow=TextOverflow.Ellipsis)
        Text(entry.summary,color=c.muted,fontSize=11.sp,maxLines=1,overflow=TextOverflow.Ellipsis)
        OpenExampleAction(onOpen)
    }
}
@Composable private fun OpenExampleAction(onOpen:()->Unit){
    val c=SpanTheme.colors
    Row(Modifier.fillMaxWidth().heightIn(min=36.dp).clip(RoundedCornerShape(8.dp)).clickable(role=Role.Button,onClick=onOpen),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.SpaceBetween){
        Text("Open example",fontSize=12.sp,color=if(c.darkMode())Color(0xFF91BFFF)else galleryAccent,fontWeight=FontWeight.Medium)
        Text("›",fontSize=20.sp,color=c.muted)
    }
}
@OptIn(ExperimentalMaterial3Api::class,ExperimentalLayoutApi::class)
@Composable fun Catalog(){
    var current by rememberSaveable{mutableStateOf<String?>(null)}
    var dark by rememberSaveable{mutableStateOf(false)}
    var query by rememberSaveable{mutableStateOf("")}
    var library by rememberSaveable{mutableStateOf("All")}
    var group by rememberSaveable{mutableStateOf<GalleryGroup?>(null)}
    var reset by remember{mutableIntStateOf(0)}
    val listState=rememberLazyListState()
    BackHandler(current!=null){current=null}
    SpanTheme(dark){
        val c=SpanTheme.colors
        val focus=LocalFocusManager.current
        val keyboard=LocalSoftwareKeyboardController.current
        val view=LocalView.current
        SideEffect {
            (view.context as? Activity)?.window?.let{window->
                val bars=WindowCompat.getInsetsController(window,view)
                bars.isAppearanceLightStatusBars=!dark
                bars.isAppearanceLightNavigationBars=!dark
            }
        }
        val selected=galleryEntries.find{it.id==current}
        Scaffold(containerColor=c.background,topBar={
            TopAppBar(colors=TopAppBarDefaults.topAppBarColors(containerColor=c.surface,titleContentColor=c.foreground),
                title={if(selected==null)Row(verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(10.dp)){
                    Box(Modifier.size(32.dp).clip(RoundedCornerShape(10.dp)).background(galleryAccent),contentAlignment=Alignment.Center){Text("S",color=Color.White,fontWeight=FontWeight.Bold,fontSize=19.sp)}
                    Column{Text("Span",fontSize=20.sp,fontWeight=FontWeight.Bold);Text("Component library",fontSize=11.sp,color=c.muted)}
                }else Column{Text(selected.title,fontSize=19.sp,fontWeight=FontWeight.SemiBold);Text(if(selected.group==GalleryGroup.Glass)"Glass / Native"else if(selected.group==GalleryGroup.Advanced)"Advanced / Native"else if(selected.motion)"Motion / ${selected.group.label}"else"Core / ${selected.group.label}",fontSize=11.sp,color=c.muted)}},
                navigationIcon={if(selected!=null)TextButton({current=null},Modifier.testTag("catalog-back")){Text("‹ Back")}},
                actions={TextButton({dark=!dark},Modifier.testTag("theme-toggle")){Text(if(dark)"☀ Light"else"◐ Dark",color=c.foreground)}})
        }){padding->
            if(selected==null){
                val results=remember(query,group,library){galleryEntries.filter{entry->
                    (library=="All"||(library=="Glass"&&entry.group==GalleryGroup.Glass)||(library=="Advanced"&&entry.group==GalleryGroup.Advanced)||(library=="Motion"&&entry.motion)||(library=="Core"&&!entry.motion&&entry.group!=GalleryGroup.Advanced&&entry.group!=GalleryGroup.Glass))&&(group==null||group==entry.group)&&
                    (query.isBlank()||listOf(entry.title,entry.id,entry.summary,entry.group.label).any{it.contains(query.trim(),ignoreCase=true)})
                }}
                Box(Modifier.padding(padding).fillMaxSize()){
                    val availableWidth=LocalConfiguration.current.screenWidthDp
                    val columns=if(availableWidth>=840)4 else if(availableWidth>=600)3 else if(availableWidth>=340)2 else 1
                    LazyColumn(Modifier.testTag("catalog-list").fillMaxSize().padding(horizontal=16.dp),state=listState,verticalArrangement=Arrangement.spacedBy(8.dp),contentPadding=PaddingValues(bottom=24.dp)){
                        item("intro"){
                            Column(Modifier.padding(top=14.dp,bottom=1.dp),verticalArrangement=Arrangement.spacedBy(6.dp)){
                                Text("Explore components",fontSize=27.sp,lineHeight=32.sp,fontWeight=FontWeight.Bold,color=c.foreground)
                                Text("Native Android · Jetpack Compose",fontSize=14.sp,color=c.muted)
                                FlowRow(horizontalArrangement=Arrangement.spacedBy(6.dp),verticalArrangement=Arrangement.spacedBy(5.dp)){LibraryPill("44 CORE",false);LibraryPill("62 MOTION",true);LibraryPill("12 GLASS",false);LibraryPill("15 ADVANCED",false)}
                            }
                        }
                        item("search"){OutlinedTextField(query,{query=it},Modifier.fillMaxWidth().testTag("catalog-search"),singleLine=true,placeholder={Text("Search ${galleryEntries.size} components",fontSize=14.sp)},leadingIcon={Text("⌕",fontSize=22.sp,color=c.muted)},trailingIcon={if(query.isNotEmpty())TextButton({query=""}){Text("Clear")}},shape=RoundedCornerShape(13.dp),colors=OutlinedTextFieldDefaults.colors(focusedContainerColor=c.surface,unfocusedContainerColor=c.surface,focusedBorderColor=galleryAccent,unfocusedBorderColor=c.border))}
                        item("library"){
                            FlowRow(Modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).background(c.surface).border(1.dp,c.border,RoundedCornerShape(12.dp)).padding(4.dp),horizontalArrangement=Arrangement.spacedBy(4.dp),verticalArrangement=Arrangement.spacedBy(3.dp),maxItemsInEachRow=if(availableWidth<390)3 else 5){
                                listOf("All","Core","Motion","Glass","Advanced").forEach{value->val chosen=library==value
                                    Box(Modifier.weight(1f).heightIn(min=40.dp).testTag("library-${value.lowercase()}").clip(RoundedCornerShape(9.dp)).background(if(chosen)c.foreground else Color.Transparent).clickable(role=Role.Tab){focus.clearFocus();keyboard?.hide();library=value},contentAlignment=Alignment.Center){Text(value,color=if(chosen)c.background else c.muted,fontWeight=if(chosen)FontWeight.SemiBold else FontWeight.Medium,fontSize=13.sp)}
                                }
                            }
                        }
                        item("filters"){
                            Column(verticalArrangement=Arrangement.spacedBy(9.dp)){
                                Row(Modifier.horizontalScroll(rememberScrollState()),horizontalArrangement=Arrangement.spacedBy(7.dp)){
                                    (listOf<GalleryGroup?>(null)+GalleryGroup.entries).forEach{entry->FilterChip(selected=group==entry,onClick={focus.clearFocus();keyboard?.hide();group=entry},label={Text(entry?.label?:"All categories",fontSize=12.sp)})}
                                }
                                Row(Modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.SpaceBetween){
                                    Text("${results.size} component" + if(results.size==1) "" else "s",fontSize=13.sp,fontWeight=FontWeight.SemiBold,color=c.foreground)
                                    if(query.isNotEmpty()||group!=null||library!="All")TextButton({query="";group=null;library="All"},Modifier.testTag("reset-filters")){Text("Reset filters")}
                                }
                            }
                        }
                        if(results.isEmpty())item("empty"){Column(Modifier.fillMaxWidth().padding(vertical=36.dp),horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(8.dp)){Text("No components found",fontWeight=FontWeight.SemiBold,color=c.foreground);Text("Try a different search or reset your filters.",fontSize=13.sp,color=c.muted);TextButton({query="";group=null;library="All"}){Text("Reset filters")}}}
                        items(results.chunked(columns),key={row->row.joinToString("|"){it.id}}){row->
                            Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(10.dp)){
                                row.forEach{entry->EntryCard(entry,{focus.clearFocus();keyboard?.hide();current=entry.id;reset=0},Modifier.weight(1f),compact=columns==1)}
                                repeat(columns-row.size){Spacer(Modifier.weight(1f))}
                            }
                        }
                    }
                }
            }else key(selected.id){
                Column(Modifier.padding(padding).fillMaxSize().verticalScroll(rememberScrollState()).padding(horizontal=16.dp,vertical=20.dp).testTag("example-"+selected.id),verticalArrangement=Arrangement.spacedBy(16.dp)){
                    Column(verticalArrangement=Arrangement.spacedBy(8.dp)){
                        LibraryPill(if(selected.group==GalleryGroup.Glass)"GLASS COMPONENT"else if(selected.group==GalleryGroup.Advanced)"ADVANCED COMPONENT"else if(selected.motion)"MOTION COMPONENT"else"CORE COMPONENT",selected.motion)
                        Text(selected.title,fontSize=28.sp,fontWeight=FontWeight.Bold,color=c.foreground)
                        Text(selected.summary+".",fontSize=14.sp,color=c.muted)
                    }
                    Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceBetween,verticalAlignment=Alignment.CenterVertically){
                        Column{Text("Live preview",fontSize=16.sp,fontWeight=FontWeight.SemiBold,color=c.foreground);Text("Try the native interactions below.",fontSize=12.sp,color=c.muted)}
                        OutlinedButton({reset++},Modifier.testTag("reset-preview"),shape=RoundedCornerShape(9.dp)){Text("Reset")}
                    }
                    val shape=RoundedCornerShape(18.dp)
                    // Preview framing only; original core and motion demo contents remain untouched.
                    Column(Modifier.fillMaxWidth().clip(shape).background(c.surface).border(1.dp,c.border,shape).padding(15.dp),verticalArrangement=Arrangement.spacedBy(16.dp)){
                        key(reset){if(selected.group==GalleryGroup.Glass)GlassExample(selected.id)else if(selected.group==GalleryGroup.Advanced)AdvancedExample(selected.id)else if(selected.motion)MotionTheme(dark){MotionExample(selected.id.removePrefix("motion-"))}else ComponentExample(selected.id)}
                    }
                    Text(if(selected.group==GalleryGroup.Glass)"Original Span Android glass"else if(selected.group==GalleryGroup.Advanced)"Original Span native design"else if(selected.motion)"Motion design · beUI Native adaptation"else"Core design · HeroUI Native adaptation",fontSize=11.sp,color=c.muted)
                }
            }
        }
    }
}
