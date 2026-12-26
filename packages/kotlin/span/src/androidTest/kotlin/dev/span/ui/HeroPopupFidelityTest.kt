package dev.span.ui
import androidx.compose.foundation.layout.*
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.unit.dp
import org.junit.Rule
import org.junit.Test

class HeroPopupFidelityTest {
    @get:Rule val compose=createComposeRule()
    @Test fun radioGroupExposesOneActualSelectionTargetPerOption(){
        compose.setContent{SpanTheme(false){
            var value by remember{mutableStateOf("a")}
            SpanRadioGroup(listOf(SpanOption("a","Radio A"),SpanOption("b","Radio B")),value,{value=it})
        }}
        compose.onAllNodes(SemanticsMatcher.expectValue(SemanticsProperties.Role,Role.RadioButton),useUnmergedTree=true).assertCountEquals(2)
        compose.onNodeWithText("Radio B").performTouchInput{click()}
        compose.onNodeWithText("Radio B").assertIsSelected()
        compose.onNodeWithText("Radio A").assertIsNotSelected()
    }
    @Test fun measuredNativePopoverAndMenuReallyOpenAndClose(){
        compose.setContent{SpanTheme(false){
            var popover by remember{mutableStateOf(false)};var menu by remember{mutableStateOf(false)};var state by remember{mutableStateOf("Closed")}
            Column(Modifier.padding(20.dp),verticalArrangement=Arrangement.spacedBy(20.dp)){
                Box{
                    SpanButton({popover=true}){Text("Open popover")}
                    SpanPopover(popover,{popover=false},width=240.dp){Text("Popover content");SpanButton({popover=false}){Text("Close popover")}}
                }
                Box{
                    SpanButton({menu=true}){Text("Open menu")}
                    SpanMenu(menu,{menu=false},listOf(SpanOption("one","First option"),SpanOption("two","Second option")),{state=it},width=240.dp,alignment=SpanPopupAlignment.Start)
                }
                Text("Choice: $state")
            }
        }}
        compose.onNodeWithText("Open popover").performTouchInput{click()}
        compose.onNodeWithText("Popover content").assertIsDisplayed()
        compose.onNodeWithText("Close popover").performTouchInput{click()}
        compose.onNodeWithText("Popover content").assertDoesNotExist()
        compose.onNodeWithText("Open menu").performTouchInput{click()}
        compose.onNodeWithText("Second option").performTouchInput{click()}
        compose.onNodeWithText("Choice: two").assertExists()
        compose.onNodeWithText("First option").assertDoesNotExist()
    }
    @Test fun actualShortDialogDragReturnsAndLongDragDismisses(){
        compose.setContent{SpanTheme(false){
            var open by remember{mutableStateOf(false)}
            Column{
                SpanButton({open=true}){Text("Open dialog")}
                Text(if(open)"Dialog status Open"else"Dialog status Closed")
                SpanDialogSurface(open,{open=false},Modifier.testTag("actual-panel")){
                    Box(Modifier.fillMaxWidth().height(80.dp)){Text("Dialog surface")}
                    SpanButton({open=false}){Text("Close dialog")}
                }
            }
        }}
        compose.onNodeWithText("Open dialog").performTouchInput{click()}
        compose.onNodeWithText("Dialog surface").assertIsDisplayed()
        val short=with(compose.density){20.dp.toPx()};val long=with(compose.density){120.dp.toPx()}
        compose.onNodeWithTag("actual-panel").performTouchInput{
            val start=Offset(width*.5f,height*.23f);swipe(start,start+Offset(0f,short),durationMillis=350)
        }
        compose.waitForIdle()
        compose.onNodeWithText("Dialog surface").assertIsDisplayed()
        compose.onNodeWithTag("actual-panel").performTouchInput{
            val start=Offset(width*.5f,height*.23f);swipe(start,start+Offset(0f,long),durationMillis=350)
        }
        compose.waitUntil(5000){compose.onAllNodesWithText("Dialog surface").fetchSemanticsNodes().isEmpty()}
        compose.onNodeWithText("Dialog status Closed").assertExists()
    }
    @Test fun selectUsesSourceSpecificPopoverRowsAndActualSelection(){
        compose.setContent{SpanTheme(false){
            var selected by remember{mutableStateOf(setOf("one"))}
            Column(Modifier.padding(20.dp)){
                SpanSelect(listOf(SpanOption("one","One",accessibilityLabel="geometry one"),SpanOption("two","Two",accessibilityLabel="geometry two")),
                    selected,{selected=it},accessibilityLabel="geometry select")
                Text("Choice: "+selected.single())
            }
        }}
        val trigger=compose.onNodeWithContentDescription("geometry select")
        val triggerWidth=trigger.fetchSemanticsNode().boundsInRoot.width
        trigger.performTouchInput{click()}
        val option=compose.onNodeWithContentDescription("geometry two")
        option.assertIsDisplayed()
        val bounds=option.fetchSemanticsNode().boundsInRoot
        val expectedInset=with(compose.density){24.dp.toPx()}
        val expectedHeight=with(compose.density){48.dp.toPx()}
        val tolerance=with(compose.density){2.dp.toPx()}
        check(kotlin.math.abs(triggerWidth-bounds.width-expectedInset)<=tolerance){"Select width inset: "+(triggerWidth-bounds.width)}
        check(kotlin.math.abs(bounds.height-expectedHeight)<=tolerance){"Select row height: "+bounds.height}
        option.performTouchInput{click()}
        compose.onNodeWithText("Choice: two").assertExists()
        option.assertDoesNotExist()
    }
}
