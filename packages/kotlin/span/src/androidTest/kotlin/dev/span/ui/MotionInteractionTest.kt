package dev.span.ui

import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.*
import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.material3.Text
import dev.span.ui.motion.*
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import androidx.test.ext.junit.runners.AndroidJUnit4

@RunWith(AndroidJUnit4::class)
class MotionInteractionTest {
    @get:Rule val compose=createComposeRule()
    @Test fun cartStepperAndCheckboxChange(){
        compose.setContent{MotionTheme(disableAnimation=true){var q by remember{mutableIntStateOf(0)};var checked by remember{mutableStateOf(false)};Column{MotionAddToCart(q,{q=it});MotionCheckbox(checked,{checked=it},"Terms");Text("Quantity $q")}}}
        compose.onNodeWithText("Add to cart").performClick()
        compose.onNodeWithText("Quantity 1").assertExists()
        compose.onNodeWithContentDescription("Add one").performClick()
        compose.onNodeWithText("Quantity 2").assertExists()
        compose.onNodeWithText("Terms").performClick()
        compose.onNode(SemanticsMatcher.expectValue(androidx.compose.ui.semantics.SemanticsProperties.Role,androidx.compose.ui.semantics.Role.Checkbox)).assertIsOn()
    }
    @Test fun selectAndKeypadEmitValues(){
        compose.setContent{MotionTheme(disableAnimation=true){var value by remember{mutableStateOf<String?>(null)};var pin by remember{mutableStateOf("")};Column{MotionSelect(listOf(MotionOption("a","Alpha"),MotionOption("b","Beta")),value,{value=it});MotionKeypad({pin+=it},{pin=pin.dropLast(1)});Text("PIN $pin")}}}
        compose.onNodeWithText("Choose an option").performClick()
        compose.onNodeWithText("Beta").performClick().assertExists()
        compose.onNodeWithText("1").performClick()
        compose.onNodeWithText("2").performClick()
        compose.onNodeWithText("PIN 12").assertExists()
        compose.onNodeWithText("⌫").performClick()
        compose.onNodeWithText("PIN 1").assertExists()
    }
}
