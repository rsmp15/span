package dev.span.catalog

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.*
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import dev.span.ui.*

val glassComponentIds = listOf("glass-button","glass-toolbar","glass-tab-bar","glass-navigation-bar","glass-morphing-controls","glass-sheet","glass-search-bar","glass-segmented-control","glass-slider","glass-switch","glass-menu","glass-card")

@Composable private fun GlassScene() {
    Canvas(Modifier.fillMaxSize()){
        drawRect(Brush.linearGradient(listOf(Color(0xFF86B7D7),Color(0xFFBFE1C5),Color(0xFFFAD7B1)),end=Offset(size.width,size.height)))
        rotate(-18f,Offset(size.width*.5f,size.height*.5f)){
            for(i in -2..6)drawRect(if(i%2==0)Color(0xFF486CB0)else Color(0xFFF5A887),topLeft=Offset(i*size.width*.24f,-size.height*.15f),size=androidx.compose.ui.geometry.Size(size.width*.09f,size.height*1.3f),alpha=.55f)
        }
        drawCircle(Color(0xFF7C82D7),size.minDimension*.18f,Offset(size.width*.80f,size.height*.25f))
        drawCircle(Color(0xFFE4B47D),size.minDimension*.25f,Offset(size.width*.15f,size.height*.78f))
    }
}
@Composable fun GlassExample(id:String) {
    var count by rememberSaveable{mutableIntStateOf(0)}
    var selection by rememberSaveable{mutableIntStateOf(0)}
    var enabled by rememberSaveable{mutableStateOf(false)}
    var open by rememberSaveable{mutableStateOf(false)}
    var text by rememberSaveable{mutableStateOf("")}
    var feedback by rememberSaveable{mutableStateOf("Ready")}
    var value by rememberSaveable{mutableFloatStateOf(.45f)}
    val tabs=listOf("Home","Explore","Saved","Profile")
    SpanGlassBackdrop(Modifier.fillMaxWidth().height(310.dp).testTag("glass-scene"),backdrop={GlassScene()}){
        Column(Modifier.fillMaxSize().padding(18.dp),verticalArrangement=Arrangement.Center,horizontalAlignment=Alignment.CenterHorizontally){
            when(id){
                "glass-button"->SpanGlassButton("Continue",{count++;feedback="Pressed $count"})
                "glass-toolbar"->SpanGlassToolbar(listOf("Copy","Share","Edit"),{feedback=it})
                "glass-tab-bar"->SpanGlassTabBar(tabs,selection,{selection=it;feedback=tabs[it]},Modifier.fillMaxWidth())
                "glass-navigation-bar"->SpanGlassNavigationBar("Library",{feedback="Back"},{feedback="Done"})
                "glass-morphing-controls"->SpanGlassMorphingControls(open,{open=it},{feedback=it;open=false})
                "glass-sheet"->{SpanGlassButton(if(open)"Hide panel"else"Open panel",{open=!open});AnimatedVisibility(open){SpanGlassSheet(Modifier.padding(top=12.dp)){Text("Quick actions",fontWeight=FontWeight.Bold,color=SpanTheme.colors.foreground);SpanGlassButton("Done",{open=false;feedback="Done"})}}}
                "glass-search-bar"->SpanGlassSearchBar(text,{text=it;feedback=if(it.isEmpty())"Ready" else "Search: $it"})
                "glass-segmented-control"->SpanGlassSegmentedControl(listOf("Day","Week","Month"),selection,{selection=it;feedback=listOf("Day","Week","Month")[it]})
                "glass-slider"->{SpanGlassSlider(value,{value=it;feedback="Volume ${(it*100).toInt()}%"})}
                "glass-switch"->SpanGlassSwitch(enabled,{enabled=it;feedback=if(it)"On"else"Off"})
                "glass-menu"->{SpanGlassButton("Options",{open=!open});AnimatedVisibility(open){SpanGlassMenu(listOf("Copy","Share","Delete"),{feedback=it;open=false},Modifier.padding(top=10.dp))}}
                "glass-card"->SpanGlassCard("Today","Your daily overview"){Text("24°",fontSize=42.sp,fontWeight=FontWeight.Light,color=SpanTheme.colors.foreground);SpanGlassButton("Details",{count++;feedback="Details $count"})}
            }
        }
    }
    SpanText(feedback,Modifier.testTag("glass-feedback"))
    SpanDescription("Native glass · aligned backdrop · Android 33+ refraction, 31+ blur")
}
