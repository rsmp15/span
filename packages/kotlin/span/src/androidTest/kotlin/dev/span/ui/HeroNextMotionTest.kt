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
}
