package dev.span.ui

import androidx.compose.foundation.layout.*
import androidx.compose.material3.Text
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
class InteractionTest {
    @get:Rule val compose=createComposeRule()
    @Test fun checkboxAndSwitchChangeAndDisabledDoesNot() {
        compose.setContent {
            SpanTheme {
                var checked by remember { mutableStateOf(false) }
                var switched by remember { mutableStateOf(false) }
                Column {
                    SpanCheckbox(checked,{checked=it},modifier=Modifier.testTag("check"))
                    SpanSwitch(switched,{switched=it},modifier=Modifier.testTag("switch"))
                    SpanCheckbox(false,{},enabled=false,modifier=Modifier.testTag("disabled"))
                }
            }
        }
        compose.onNodeWithTag("check").assertIsOff().performClick().assertIsOn()
        compose.onNodeWithTag("switch").assertIsOff().performClick().assertIsOn()
        compose.onNodeWithTag("disabled").assertIsNotEnabled().assertIsOff()
    }
    @Test fun fieldAcceptsInputAndTabsChange() {
        compose.setContent {
            SpanTheme {
                var value by remember { mutableStateOf("") }
                var selected by remember { mutableStateOf("a") }
                Column {
                    SpanInput(value,{value=it},modifier=Modifier.testTag("input"))
                    SpanText(value,modifier=Modifier.testTag("output"))
                    SpanTabs(listOf(SpanTab("a","Alpha"),SpanTab("b","Beta")),selected,{selected=it}) {
                        SpanText("Panel "+it)
                    }
                }
            }
        }
        compose.onNodeWithTag("input").performTextInput("hello")
        compose.onNodeWithTag("output").assertTextEquals("hello")
        compose.onNodeWithText("Beta").performClick()
        compose.onNodeWithText("Panel b").assertExists()
    }
    @Test fun selectDialogAndDialogConfirmation() {
        compose.setContent {
            SpanTheme {
                var selected by remember { mutableStateOf(setOf<String>()) }
                var confirmed by remember { mutableStateOf(false) }
                var open by remember { mutableStateOf(false) }
                Column {
                    SpanSelect(listOf(SpanOption("a","Alpha"),SpanOption("b","Beta")),selected,{selected=it},presentation=SpanSelectPresentation.Dialog)
                    SpanButton({open=true}){Text("Show dialog")}
                    SpanDialog(open,{open=false},"Confirm action",onConfirm={confirmed=true;open=false})
                    if(confirmed)SpanText("Confirmed result")
                }
            }
        }
        compose.onNodeWithText("Select an option").performClick()
        compose.onNodeWithText("Beta").performClick()
        compose.onNodeWithText("Beta").assertIsDisplayed()
        compose.onNodeWithText("Show dialog").performClick()
        compose.onNodeWithText("Confirm").performClick()
        compose.onNodeWithText("Confirmed result").assertExists()
    }
}
