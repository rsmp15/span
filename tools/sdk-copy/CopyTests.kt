package dev.span.catalog

import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test

class CopyTests {
    @get:Rule val compose = createAndroidComposeRule<MainActivity>()

    private fun show(id: String) {
        compose.runOnIdle { compose.activity.selection = id }
        val bounds = compose.onNodeWithTag("copy-root:$id").assertIsDisplayed().fetchSemanticsNode().boundsInRoot
        assertTrue("$id is empty", bounds.width > 0 && bounds.height > 0)

        if (id.startsWith("glass-") && id != "glass-view") {
            val scene = compose.onNodeWithTag("glass-scene").assertIsDisplayed().fetchSemanticsNode().boundsInRoot
            val feedback = compose.onNodeWithTag("glass-feedback").assertIsDisplayed().fetchSemanticsNode().boundsInRoot
            val caption = compose.onNodeWithText("Native glass", substring = true)
                .assertIsDisplayed().fetchSemanticsNode().boundsInRoot
            assertTrue("$id overlaps: $scene, $feedback, $caption",
                scene.bottom <= feedback.top && feedback.bottom <= caption.top)
        }

        when (id) {
            "link-button" -> {
                compose.onNodeWithText("Open resource").performClick()
                compose.onNodeWithText("Clicks: 1").assertIsDisplayed()
            }
            "motion-notification-bell" -> {
                compose.onNodeWithText("New notification").performClick()
                compose.onNodeWithText("Unread: 1").assertIsDisplayed()
            }
            "glass-button" -> {
                compose.onNodeWithText("Continue").performClick()
                compose.onNodeWithTag("glass-feedback").assertTextEquals("Pressed 1")
            }
            "number-stepper" -> {
                compose.onNodeWithTag("step-increase").performClick()
                compose.onNodeWithTag("advanced-feedback").assertTextEquals("Quantity: 3")
            }
            "flip-card" -> {
                compose.onNodeWithTag("advanced-feedback").assertTextEquals("Front")
                compose.onNodeWithTag("flip-card").performClick()
                compose.onNodeWithTag("advanced-feedback").assertTextEquals("Back")
            }
            "toast" -> {
                compose.onNodeWithText("Show toast").performClick()
                compose.onNodeWithText("Toasts: 1").assertIsDisplayed()
                compose.onNodeWithText("Dismiss all").performClick()
                compose.onNodeWithText("Toasts: 0").assertIsDisplayed()
            }
        }
    }

// TESTS
}
