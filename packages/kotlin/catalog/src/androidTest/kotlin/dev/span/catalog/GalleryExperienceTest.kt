package dev.span.catalog

import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.test.platform.app.InstrumentationRegistry
import android.os.ParcelFileDescriptor
import org.junit.Rule
import org.junit.Test

class GalleryExperienceTest {
    @get:Rule val compose=createAndroidComposeRule<MainActivity>()

    private fun screenshot(name:String){
        compose.waitForIdle()
        val automation=InstrumentationRegistry.getInstrumentation().uiAutomation
        ParcelFileDescriptor.AutoCloseInputStream(
            automation.executeShellCommand("screencap -p /sdcard/Download/span-$name.png")
        ).use{it.readBytes()}
    }

    @Test fun searchFiltersDetailResetAndTheme(){
        compose.onNodeWithText("Explore components").assertIsDisplayed()
        screenshot("gallery-light")
        compose.onNodeWithTag("catalog-search").performTextInput("checkbox")
        compose.onNodeWithText("2 components").assertExists()
        compose.onNodeWithTag("library-motion").performClick()
        compose.onNodeWithText("1 component").assertExists()
        compose.onNodeWithTag("catalog-list").performScrollToNode(hasTestTag("catalog-motion-checkbox"))
        compose.onNode(hasText("Open example") and hasAnyAncestor(hasTestTag("catalog-motion-checkbox"))).performClick()
        compose.onNodeWithTag("example-motion-checkbox").assertIsDisplayed()
        compose.onNodeWithText("Accept terms").performClick()
        compose.onNode(SemanticsMatcher.expectValue(androidx.compose.ui.semantics.SemanticsProperties.Role,androidx.compose.ui.semantics.Role.Checkbox)).assertIsOn()
        screenshot("checkbox-detail")
        compose.onNodeWithTag("reset-preview").performClick()
        compose.onNode(SemanticsMatcher.expectValue(androidx.compose.ui.semantics.SemanticsProperties.Role,androidx.compose.ui.semantics.Role.Checkbox)).assertIsOff()
        compose.onNodeWithTag("catalog-back").performClick()
        compose.onNodeWithText("1 component").assertExists()
        compose.onNodeWithTag("catalog-list").performScrollToNode(hasTestTag("reset-filters"))
        compose.onNodeWithTag("reset-filters").performClick()
        compose.onNodeWithTag("theme-toggle").performClick()
        compose.onNodeWithTag("catalog-list").performScrollToIndex(0)
        compose.onNodeWithText("Explore components").assertIsDisplayed()
        screenshot("gallery-dark")
    }
    @Test fun expandedLibraryFiltersHaveExactDistinctCounts(){
        org.junit.Assert.assertEquals(133,galleryEntries.map{it.id}.distinct().size)
        compose.onNodeWithTag("library-glass").performClick()
        compose.onNodeWithText("12 components").assertExists()
        compose.onNodeWithTag("library-advanced").performClick()
        compose.onNodeWithText("15 components").assertExists()
        compose.onNodeWithTag("library-core").performClick()
        compose.onNodeWithText("44 components").assertExists()
        compose.onNodeWithTag("library-motion").performClick()
        compose.onNodeWithText("62 components").assertExists()
        compose.onNodeWithTag("library-all").performClick()
        compose.onNodeWithText("133 components").assertExists()
    }
}
