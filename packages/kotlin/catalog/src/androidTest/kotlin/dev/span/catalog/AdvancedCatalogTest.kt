package dev.span.catalog

import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.test.platform.app.InstrumentationRegistry
import android.os.ParcelFileDescriptor
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test

class AdvancedCatalogTest {
    @get:Rule val compose=createAndroidComposeRule<MainActivity>()
    private fun open(id:String) {
        val columns=compose.runOnIdle {
            val width=compose.activity.resources.configuration.screenWidthDp
            if(width>=840)4 else if(width>=600)3 else if(width>=340)2 else 1
        }
        val index=(componentIds+motionComponentIds+glassComponentIds+advancedComponentIds).indexOf(id)
        compose.onNodeWithTag("catalog-list").performScrollToIndex(4+index/columns)
        compose.waitForIdle()
        compose.onNode(hasText("Open example") and hasAnyAncestor(hasTestTag("catalog-$id"))).performClick()
        compose.onNodeWithTag("advanced-scene").assertIsDisplayed()
    }
    private fun screenshot(name:String) {
        compose.waitForIdle()
        ParcelFileDescriptor.AutoCloseInputStream(InstrumentationRegistry.getInstrumentation().uiAutomation.executeShellCommand("screencap -p /sdcard/Download/span-advanced-$name.png")).use{it.readBytes()}
    }
    @Test fun everyAdvancedFamilyRespondsToNativeInput() {
        assertEquals(15,advancedComponentIds.distinct().size)
        for(id in advancedComponentIds) {
            open(id)
            val expected=when(id) {
                "autocomplete" -> {
                    compose.onNodeWithTag("advanced-choice-input").performTextInput("Te")
                    compose.onNodeWithTag("choice-us-tx").assertIsDisplayed().performClick()
                    compose.onNodeWithTag("advanced-choice-input").assertTextContains("Texas")
                    screenshot("autocomplete")
                    "Selected: Texas"
                }
                "combo-box" -> {
                    compose.onNodeWithTag("advanced-choice-input").performTextInput("Lisbon")
                    compose.onNodeWithTag("custom-choice").assertIsDisplayed().performClick()
                    "Selected: Lisbon"
                }
                "morph-tabs" -> { compose.onNodeWithText("Week").performClick(); "View: week" }
                "number-stepper" -> { compose.onNodeWithTag("step-increase").performClick(); compose.onNodeWithTag("step-value").assertTextEquals("3"); "Quantity: 3" }
                "progress-bar","progress-circle" -> { compose.onNodeWithText("Advance").performClick(); compose.onNodeWithTag("progress-label").assertTextEquals("55%"); "Progress: 55%" }
                "date-picker" -> { compose.onNodeWithTag("date-trigger").performClick(); compose.onNodeWithTag("date-confirm").assertIsEnabled().performClick(); "Date selected" }
                "flip-card" -> { compose.onNodeWithTag("flip-card").performClick(); compose.waitForIdle(); compose.onNodeWithText("Answer").assertIsDisplayed(); screenshot("flip-card"); "Back" }
                "timeline" -> { compose.onNodeWithText("Shipped").performClick(); "Selected: shipped" }
                "model-selector" -> { compose.onNodeWithTag("model-trigger").performClick(); compose.onNodeWithTag("model-deep").performClick(); "Mode: deep" }
                "chat-attachment" -> { compose.onNodeWithTag("attachment-remove-sample").performClick(); "0 attachment(s)" }
                "motion-parallax-carousel", "motion-stack-carousel" -> {
                    compose.onNodeWithTag("advanced-carousel").performTouchInput { swipe(Offset(width*.78f,center.y),Offset(width*.18f,center.y),durationMillis=650) }
                    compose.waitForIdle()
                    compose.onNodeWithTag("carousel-page").assertTextEquals("2 / 3")
                    if(id=="motion-stack-carousel") screenshot("carousel")
                    "Page: summit"
                }
                "motion-swipe-actions" -> {
                    compose.onNodeWithTag("swipe-row").performTouchInput { swipe(Offset(width*.8f,center.y),Offset(width*.16f,center.y),durationMillis=550) }
                    compose.waitForIdle()
                    compose.onNodeWithTag("swipe-save").assertIsDisplayed().performClick()
                    "Saved"
                }
                "motion-draggable-card" -> {
                    compose.onNodeWithTag("draggable-card").performTouchInput { swipe(center,Offset(center.x+60f,center.y+70f),durationMillis=480) }
                    compose.waitForIdle()
                    val feedback=compose.onNodeWithTag("advanced-feedback").fetchSemanticsNode().config[SemanticsProperties.Text].joinToString { it.text }
                    assertTrue("Actual card movement required: $feedback",feedback.startsWith("Dropped: ") && feedback!="Dropped: 0, 0")
                    screenshot("drag")
                    feedback
                }
                else -> error(id)
            }
            compose.onNodeWithTag("advanced-feedback").assertTextEquals(expected)
            compose.onNodeWithTag("catalog-back").performClick()
            compose.waitForIdle()
        }
    }
}
