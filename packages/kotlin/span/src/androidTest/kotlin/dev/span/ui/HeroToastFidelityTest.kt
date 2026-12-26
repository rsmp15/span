package dev.span.ui
import androidx.compose.foundation.layout.*
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.unit.dp
import org.junit.Rule
import org.junit.Test

class HeroToastFidelityTest {
    @get:Rule val compose=createComposeRule()
    @Test fun actualStackSwipeRevealsPreviousAndExplicitClose(){
        compose.setContent{SpanTheme(false){
            val state=rememberSpanToastState()
            Column(Modifier.fillMaxWidth().padding(20.dp),verticalArrangement=Arrangement.spacedBy(16.dp)){
                SpanButton({state.show(SpanToastMessage("First toast","Persistent original",durationMillis=null,dismissButton=true))}){Text("Show first")}
                SpanButton({state.show(SpanToastMessage("Second toast","Newest notification",durationMillis=null,dismissButton=true))}){Text("Show second")}
                Text("Active: ${state.activeCount}")
                SpanToastHost(state)
            }
        }}
        compose.onNodeWithText("Show first").performTouchInput{click()}
        compose.onNodeWithContentDescription("First toast").assertIsDisplayed()
        compose.onNodeWithText("Show second").performTouchInput{click()}
        compose.onNodeWithText("Active: 2").assertExists()
        compose.onNodeWithContentDescription("Second toast").assertIsDisplayed()
        compose.onNodeWithContentDescription("First toast").assertDoesNotExist()
        val amount=with(compose.density){85.dp.toPx()}
        compose.onNodeWithContentDescription("Second toast").performTouchInput{val start=Offset(width*.5f,height*.6f);swipe(start,start-Offset(0f,amount),durationMillis=350)}
        compose.waitUntil(5000){compose.onAllNodesWithText("Active: 1").fetchSemanticsNodes().isNotEmpty()}
        compose.onNodeWithContentDescription("First toast").assertIsDisplayed()
        compose.onNodeWithContentDescription("Second toast").assertDoesNotExist()
        compose.onNodeWithContentDescription("Dismiss First toast").performTouchInput{click()}
        compose.onNodeWithText("Active: 0").assertExists()
    }
    @Test fun actualTimeoutAndMaximumKeepPersistentCorrectly(){
        compose.setContent{SpanTheme(false){
            val state=rememberSpanToastState(maxToasts=2)
            Column(Modifier.padding(20.dp)){
                SpanButton({state.show(SpanToastMessage("Old",durationMillis=null));state.show(SpanToastMessage("Persistent",durationMillis=null));state.show(SpanToastMessage("Timed",durationMillis=600L))}){Text("Insert")}
                SpanButton({state.hideAll()}){Text("Clear")}
                Text("Count: ${state.activeCount}")
                SpanToastHost(state)
            }
        }}
        compose.onNodeWithText("Insert").performTouchInput{click()}
        compose.waitUntil(5000){compose.onAllNodesWithText("Count: 1").fetchSemanticsNodes().isNotEmpty()}
        compose.onNodeWithContentDescription("Persistent").assertIsDisplayed()
        compose.onNodeWithContentDescription("Timed").assertDoesNotExist()
        compose.onNodeWithText("Clear").performTouchInput{click()}
        compose.onNodeWithText("Count: 0").assertExists()
    }
    @Test fun duplicateIdAndEvictionUseRealLifecycleCallbacks(){
        compose.setContent{SpanTheme(false){
            val state=rememberSpanToastState(maxToasts=1)
            var events by remember{mutableStateOf(listOf<String>())}
            Column(Modifier.padding(20.dp)){
                SpanButton({
                    val first=SpanToastMessage("First",durationMillis=null,id="first",onShow={events=events+"Shown first"},onHide={events=events+"Hidden first"})
                    state.show(first);state.show(first)
                    state.show(SpanToastMessage("Second",durationMillis=null,id="second",onShow={events=events+"Shown second"}))
                }){Text("Insert")}
                Text(events.joinToString(","));Text("Count: ${state.activeCount}");SpanToastHost(state)
            }
        }}
        compose.onNodeWithText("Insert").performTouchInput{click()}
        compose.onNodeWithText("Shown first,Hidden first,Shown second").assertExists()
        compose.onNodeWithText("Count: 1").assertExists()
        compose.onNodeWithContentDescription("Second").assertIsDisplayed()
    }
}
