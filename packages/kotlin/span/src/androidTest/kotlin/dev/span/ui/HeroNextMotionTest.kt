package dev.span.ui

import androidx.compose.foundation.layout.*
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createComposeRule
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test

class HeroNextMotionTest {
    @get:Rule val compose=createComposeRule()
    @Test fun buttonSwitchAndDisabledRemainNativeAndControlled(){
        compose.setContent { SpanTheme {
            var count by remember{mutableIntStateOf(0)}
            var checked by remember{mutableStateOf(false)}
            Column{
                SpanButton({count++},Modifier.testTag("button")){Text("Press")}
                SpanButton({count++},Modifier.testTag("disabled-button"),enabled=false){Text("Disabled")}
                Text("Count $count")
                SpanSwitch(checked,{checked=it},Modifier.testTag("switch"))
                SpanSwitch(true,{},Modifier.testTag("disabled-switch"),enabled=false)
            }
        }}
        compose.onNodeWithTag("button").performTouchInput{click()}
        compose.onNodeWithText("Count 1").assertExists()
        compose.onNodeWithTag("disabled-button").assertIsNotEnabled()
        compose.onNodeWithTag("switch").assertIsOff().performTouchInput{click()}
        compose.onNodeWithTag("switch").assertIsOn().performTouchInput{click()}
        compose.onNodeWithTag("switch").assertIsOff()
        compose.onNodeWithTag("disabled-switch").assertIsOn().assertIsNotEnabled()
    }
    @Test fun sliderDragChangesRealValueAndTabSelectTracksMeasurement(){
        compose.setContent { SpanTheme {
            var value by remember{mutableFloatStateOf(25f)}
            var tab by remember{mutableStateOf("short")}
            Column{
                SpanSlider(value,{value=it},Modifier.fillMaxWidth().testTag("slider"),steps=99)
                SpanTabs(listOf(SpanTab("short","Short"),SpanTab("long","Longer label")),tab,{tab=it})
                Text("Selected: $tab")
            }
        }}
        val slider=compose.onNodeWithTag("slider")
        slider.performTouchInput{swipe(Offset(width*.25f,center.y),Offset(width*.75f,center.y),durationMillis=400)}
        val actual=slider.fetchSemanticsNode().config[SemanticsProperties.ProgressBarRangeInfo].current
        assertTrue("Native drag must change approximately to 75; actual $actual",actual in 70f..80f)
        compose.onNodeWithText("Longer label").performTouchInput{click()}
        compose.onNodeWithText("Selected: long").assertExists()
        compose.onNodeWithText("Short").performTouchInput{click()}
        compose.onNodeWithText("Selected: short").assertExists()
    }
    @Test fun selectOpenAndRealOptionCallback(){
        compose.setContent { SpanTheme {
            var selected by remember{mutableStateOf(setOf("one"))}
            var open by remember{mutableStateOf(false)}
            Column{
                SpanSelect(listOf(SpanOption("one","One",accessibilityLabel="Option one"),SpanOption("two","Two",accessibilityLabel="Option two")),
                    selected,{selected=it},Modifier.fillMaxWidth(),accessibilityLabel="Choose",onOpenChange={open=it})
                Text(if(open)"Open"else"Closed")
                Text("Selected: ${selected.first()}")
            }
        }}
        compose.onNodeWithContentDescription("Choose").performClick()
        compose.onNodeWithText("Open").assertExists()
        compose.onNodeWithContentDescription("Option two").performClick()
        compose.onNodeWithText("Selected: two").assertExists()
        compose.onNodeWithText("Closed").assertExists()
    }
    @Test fun fullWidthAndIntrinsicButtonLabelsActuallyCenter(){
        compose.setContent{SpanTheme{
            Column(Modifier.fillMaxWidth()){
                SpanButton({},Modifier.fillMaxWidth().testTag("wide"),variant=SpanVariant.Secondary){Text("Wide content")}
                SpanButton({},Modifier.testTag("narrow")){Text("Narrow content")}
                SpanButton({},Modifier.testTag("icon"),iconOnly=true){Text("★")}
            }
        }}
        fun bounds(label:String,tag:Boolean=false)= (if(tag)compose.onNodeWithTag(label,useUnmergedTree=true)else compose.onNodeWithText(label,useUnmergedTree=true)).fetchSemanticsNode().boundsInRoot
        val wide=bounds("wide",true);val narrow=bounds("narrow",true);val icon=bounds("icon",true)
        assertTrue("Full width modifier must expand actual background",wide.width>narrow.width)
        assertTrue("Full width label must center on actual painted button",kotlin.math.abs(wide.center.x-bounds("Wide content").center.x)<=2f)
        assertTrue("Intrinsic-width label must remain centered",kotlin.math.abs(narrow.center.x-bounds("Narrow content").center.x)<=2f)
        assertTrue("Icon-only button must retain square geometry",kotlin.math.abs(icon.width-icon.height)<=2f)
        assertTrue("Icon-only content must stay centered",kotlin.math.abs(icon.center.x-bounds("★").center.x)<=2f)
    }
}
