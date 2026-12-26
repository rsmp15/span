package dev.span.ui

import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createComposeRule
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import androidx.test.ext.junit.runners.AndroidJUnit4

@RunWith(AndroidJUnit4::class)
class HeroCoreParityTest {
    @get:Rule val compose=createComposeRule()
    @Test fun singleAccordionClosesPriorItemAndCollapsesActive(){
        compose.setContent{SpanTheme{
            var selected by remember{mutableStateOf(setOf("one"))}
            SpanAccordionGroup(listOf(SpanAccordionEntry("one","One"){SpanText("First body")},SpanAccordionEntry("two","Two"){SpanText("Second body")}),
                selected,{selected=it},disableAnimation=true)
        }}
        compose.onNodeWithText("First body").assertExists()
        compose.onNodeWithText("Two").performClick()
        compose.onNodeWithText("First body").assertDoesNotExist()
        compose.onNodeWithText("Second body").assertExists()
        compose.onNodeWithText("Two").performClick()
        compose.onNodeWithText("Second body").assertDoesNotExist()
    }
    @Test fun surfaceMultipleAccordionAndDisabledOption(){
        compose.setContent{SpanTheme{
            var selected by remember{mutableStateOf(setOf("one"))}
            SpanAccordionGroup(listOf(SpanAccordionEntry("one","One"){SpanText("First body")},SpanAccordionEntry("two","Two"){SpanText("Second body")},
                SpanAccordionEntry("three","Three",enabled=false){SpanText("Third body")}),
                selected,{selected=it},variant=SpanAccordionVariant.Surface,selection=SpanAccordionSelection.Multiple,disableAnimation=true)
        }}
        compose.onNodeWithText("Two").performClick()
        compose.onNodeWithText("First body").assertExists()
        compose.onNodeWithText("Second body").assertExists()
        compose.onNodeWithText("Three").assertIsNotEnabled()
        compose.onNodeWithText("Third body").assertDoesNotExist()
    }
    @Test fun checkboxControlledSelectionFieldAndDisabledSemanticState(){
        compose.setContent{SpanTheme{
            var checked by remember{mutableStateOf(false)}
            var field by remember{mutableStateOf(false)}
            Column{
                SpanCheckbox(checked,{checked=it},Modifier.testTag("primary"),disableAnimation=true)
                SpanCheckbox(true,{},Modifier.testTag("disabled"),enabled=false,secondary=true)
                SpanCheckboxField(field,{field=it},"Subscribe","Native field",Modifier.testTag("field"),disableAnimation=true)
            }
        }}
        compose.onNodeWithTag("primary").assertIsOff().performClick().assertIsOn()
        compose.onNodeWithTag("primary").performClick().assertIsOff()
        compose.onNodeWithTag("disabled").assertIsNotEnabled().assertIsOn()
        compose.onNodeWithTag("field").assertIsOff().performClick().assertIsOn()
    }
}
