package dev.span.catalog

import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test

class CopyTests {
    @get:Rule val compose = createAndroidComposeRule<MainActivity>()

    private fun show(id: String, family: String) {
        compose.runOnIdle { compose.activity.selection = id }
        val bounds = compose.onNodeWithTag("copy-root:$id").assertIsDisplayed().fetchSemanticsNode().boundsInRoot
        assertTrue("$id is empty", bounds.width > 0 && bounds.height > 0)

        if (family == "glass") {
            val scene = compose.onNodeWithTag("glass-scene").assertIsDisplayed().fetchSemanticsNode().boundsInRoot
            val feedback = compose.onNodeWithTag("glass-feedback").assertIsDisplayed().fetchSemanticsNode().boundsInRoot
            val caption = compose.onNodeWithText("Native glass", substring = true)
                .assertIsDisplayed().fetchSemanticsNode().boundsInRoot
            assertTrue("$id overlaps: $scene, $feedback, $caption",
                scene.bottom <= feedback.top && feedback.bottom <= caption.top)
            verifyGlass(id)
        } else if (family == "advanced") {
            verifyAdvanced(id)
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
            "toast" -> {
                compose.onNodeWithText("Show toast").performClick()
                compose.onNodeWithText("Toasts: 1").assertIsDisplayed()
                compose.onNodeWithText("Dismiss all").performClick()
                compose.onNodeWithText("Toasts: 0").assertIsDisplayed()
            }
        }
    }

    // Adapted from Span's GlassCatalogTest and AdvancedCatalogTest at
    // 3831c7a17e81. Run the gestures against the standalone copy, with no
    // gallery navigation, helper views, screenshot or recording tasks.
    private fun tap(label: String) {
        compose.onNodeWithText(label).assertIsDisplayed().performClick()
    }

    private fun verifyGlass(id: String) {
        val expected = when (id) {
            "glass-button" -> { tap("Continue"); "Pressed 1" }
            "glass-toolbar" -> { tap("Share"); "Share" }
            "glass-tab-bar" -> { tap("Saved"); "Saved" }
            "glass-navigation-bar" -> { tap("Done"); "Done" }
            "glass-morphing-controls" -> { tap("+"); tap("Photo"); "Photo" }
            "glass-sheet" -> { tap("Open panel"); tap("Done"); "Done" }
            "glass-search-bar" -> { compose.onNode(hasSetTextAction()).performTextInput("Notes"); "Search: Notes" }
            "glass-segmented-control" -> { tap("Week"); "Week" }
            "glass-slider" -> {
                val range = SemanticsProperties.ProgressBarRangeInfo
                val slider = compose.onNode(SemanticsMatcher.keyIsDefined(range))
                val start = slider.fetchSemanticsNode().config[range].current
                slider.performTouchInput {
                    swipe(Offset(width * .45f, center.y), Offset(width * .82f, center.y), durationMillis = 420)
                }
                val moved = slider.fetchSemanticsNode().config[range].current
                assertTrue("Slider did not move", moved > start + .15f)
                compose.onNodeWithTag("glass-feedback").assertTextEquals("Volume ${(moved * 100).toInt()}%")
                slider.performSemanticsAction(SemanticsActions.SetProgress) { action -> assertTrue(action(.65f)) }
                "Volume 65%"
            }
            "glass-switch" -> {
                val toggle = compose.onNode(SemanticsMatcher.expectValue(SemanticsProperties.Role, Role.Switch))
                toggle.performClick().assertIsOn()
                "On"
            }
            "glass-menu" -> { tap("Options"); tap("Share"); "Share" }
            "glass-card" -> { tap("Details"); "Details 1" }
            else -> error(id)
        }
        compose.onNodeWithTag("glass-feedback").assertTextEquals(expected)
    }

    private fun verifyAdvanced(id: String) {
        val expected = when (id) {
            "autocomplete" -> {
                compose.onNodeWithTag("advanced-choice-input").performTextInput("Te")
                compose.onNodeWithTag("choice-us-tx").assertIsDisplayed().performClick()
                compose.onNodeWithTag("advanced-choice-input").assertTextContains("Texas")
                "Selected: Texas"
            }
            "combo-box" -> {
                compose.onNodeWithTag("advanced-choice-input").performTextInput("Lisbon")
                compose.onNodeWithTag("custom-choice").assertIsDisplayed().performClick()
                "Selected: Lisbon"
            }
            "morph-tabs" -> { tap("Week"); "View: week" }
            "number-stepper" -> {
                compose.onNodeWithTag("step-increase").performClick()
                compose.onNodeWithTag("step-value").assertTextEquals("3")
                "Quantity: 3"
            }
            "progress-bar", "progress-circle" -> {
                tap("Advance")
                compose.onNodeWithTag("progress-label").assertTextEquals("55%")
                "Progress: 55%"
            }
            "date-picker" -> {
                compose.onNodeWithTag("date-trigger").performClick()
                compose.onNodeWithTag("date-confirm").assertIsEnabled().performClick()
                "Date selected"
            }
            "flip-card" -> {
                compose.onNodeWithTag("advanced-feedback").assertTextEquals("Front")
                compose.onNodeWithTag("flip-card").performClick()
                compose.onNodeWithText("Answer").assertIsDisplayed()
                "Back"
            }
            "timeline" -> { tap("Shipped"); "Selected: shipped" }
            "model-selector" -> {
                compose.onNodeWithTag("model-trigger").performClick()
                compose.onNodeWithTag("model-deep").performClick()
                "Mode: deep"
            }
            "chat-attachment" -> { compose.onNodeWithTag("attachment-remove-sample").performClick(); "0 attachment(s)" }
            "motion-parallax-carousel", "motion-stack-carousel" -> {
                compose.onNodeWithTag("advanced-carousel").performTouchInput {
                    swipe(Offset(width * .78f, center.y), Offset(width * .18f, center.y), durationMillis = 650)
                }
                compose.onNodeWithTag("carousel-page").assertTextEquals("2 / 3")
                "Page: summit"
            }
            "motion-swipe-actions" -> {
                compose.onNodeWithTag("swipe-row").performTouchInput {
                    swipe(Offset(width * .8f, center.y), Offset(width * .16f, center.y), durationMillis = 550)
                }
                compose.onNodeWithTag("swipe-save").assertIsDisplayed().performClick()
                "Saved"
            }
            "motion-draggable-card" -> {
                compose.onNodeWithTag("draggable-card").performTouchInput {
                    swipe(center, Offset(center.x + 60f, center.y + 70f), durationMillis = 480)
                }
                val result = compose.onNodeWithTag("advanced-feedback").fetchSemanticsNode().config[SemanticsProperties.Text]
                val message = result.single().text
                assertTrue("Expected card movement", message.startsWith("Dropped: ") && message != "Dropped: 0, 0")
                tap("Reset position")
                "Not moved"
            }
            else -> error(id)
        }
        compose.onNodeWithTag("advanced-feedback").assertTextEquals(expected)
    }

// TESTS
}
