package dev.span.catalog

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.core.view.WindowCompat
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.PlatformTextStyle
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import dev.span.ui.*

/** Debug-only original matched fixture, using real Span widgets, not a replacement rendering. */
class MotionParityActivity : ComponentActivity(){
    override fun onCreate(savedInstanceState:Bundle?){
        super.onCreate(savedInstanceState)
        WindowCompat.setDecorFitsSystemWindows(window,false)
        WindowCompat.getInsetsController(window,window.decorView).isAppearanceLightStatusBars=true
        WindowCompat.getInsetsController(window,window.decorView).isAppearanceLightNavigationBars=true
        val fixture=intent.getStringExtra("fixture")
        setContent{SpanTheme(false){when(fixture){
            "motion-reference-v2"->MotionParityFixtureV2()
            "beui-gesture-reference-v1"->BeuiGestureFixture()
            "motion-popup-source-v1"->PopupParityFixture()
            "motion-toast-source-v1"->ToastParityFixture()
            else->MotionParityFixture()
        }}}
    }
}

@Composable private fun FixtureText(text:String,modifier:Modifier=Modifier,size:Int=16){
    Text(text,modifier,color=Color(0xFF111111),style=TextStyle(fontFamily=FontFamily.SansSerif,fontSize=size.sp,
        letterSpacing=0.sp,platformStyle=PlatformTextStyle(includeFontPadding=true)))
}

@Composable private fun MotionParityFixture(){
    var selected by remember{mutableStateOf(setOf<String>())}
    var checked by remember{mutableStateOf(false)}
    Box(Modifier.fillMaxSize().background(Color.White)){
        Column(Modifier.fillMaxWidth().padding(start=20.dp,end=20.dp,top=90.dp)){
            FixtureText("Accordion · normal motion",size=18)
            Spacer(Modifier.height(12.dp))
            SpanAccordionGroup(
                entries=listOf(
                    SpanAccordionEntry("one","Motion probe",titleContent={FixtureText("Motion probe",it)},accessibilityLabel="motion accordion"){
                        Box(Modifier.fillMaxWidth().height(96.dp).background(Color(0xFFD600A6)))
                    },
                    SpanAccordionEntry("two","Follower",leading={Box(Modifier.size(24.dp,12.dp).background(Color(0xFF00A050)))},
                        leadingSpacing=24.dp,titleContent={FixtureText("Follower",it)},accessibilityLabel="motion follower"){
                        FixtureText("Second item")
                    }),
                selected=selected,onSelectedChange={selected=it}
            )
        }
        Column(Modifier.align(Alignment.BottomStart).fillMaxWidth().padding(start=20.dp,end=20.dp,bottom=130.dp)){
            FixtureText("Checkbox · normal motion",size=18)
            Spacer(Modifier.height(20.dp))
            SpanCheckbox(checked,{checked=it},label="motion checkbox")
        }
    }
}

/** Same real controls and deterministic section geometry as reference MotionReferenceV2.tsx. */
@Composable private fun FixtureSection(title:String,state:String,content:@Composable ()->Unit){
    Column(Modifier.fillMaxWidth(),verticalArrangement=Arrangement.spacedBy(8.dp)){
        Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceBetween,verticalAlignment=Alignment.CenterVertically){
            FixtureText(title,size=18)
            FixtureText(state,Modifier.semantics{contentDescription="$title state: $state"},size=14)
        }
        content()
    }
}
@Composable private fun MotionParityFixtureV2(){
    var count by remember{mutableIntStateOf(0)}
    var checked by remember{mutableStateOf(false)}
    var slider by remember{mutableFloatStateOf(25f)}
    var tab by remember{mutableStateOf("short")}
    var option by remember{mutableStateOf("one")}
    var open by remember{mutableStateOf(false)}
    val options=listOf(SpanOption("one","One",accessibilityLabel="motion option one"),SpanOption("two","Two",accessibilityLabel="motion option two"))
    Box(Modifier.fillMaxSize().background(Color.White)){
        Column(Modifier.fillMaxWidth().padding(start=20.dp,end=20.dp,top=90.dp),verticalArrangement=Arrangement.spacedBy(24.dp)){
            FixtureSection("Button","Count $count"){
                SpanButton({count++},Modifier.fillMaxWidth().semantics{contentDescription="motion button"}){Text("Press")}
            }
            FixtureSection("Switch",if(checked)"On"else"Off"){
                SpanSwitch(checked,{checked=it},label="motion switch")
            }
            FixtureSection("Slider",slider.toInt().toString()){
                SpanSlider(slider,{slider=it},Modifier.fillMaxWidth().semantics{contentDescription="motion slider track"},range=0f..100f,steps=99)
            }
            FixtureSection("Tabs",if(tab=="short")"Short"else"Longer label"){
                SpanTabs(listOf(SpanTab("short","Short","motion tab short"),SpanTab("long","Longer label","motion tab long")),tab,{tab=it})
            }
            FixtureSection("Select",(if(open)"Open "else"Closed ")+(if(option=="one")"One"else"Two")){
                SpanSelect(options,setOf(option),{option=it.firstOrNull()?:"one"},Modifier.fillMaxWidth(),accessibilityLabel="motion select",onOpenChange={open=it})
            }
        }
    }
}
