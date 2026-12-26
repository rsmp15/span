package dev.span.catalog

import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.test.platform.app.InstrumentationRegistry
import android.os.ParcelFileDescriptor
import org.junit.Rule
import org.junit.Test
import org.junit.Assert.assertEquals

class GlassCatalogTest {
    @get:Rule val compose=createAndroidComposeRule<MainActivity>()
    private fun open(id:String) {
        val columns=compose.runOnIdle {
            val width=compose.activity.resources.configuration.screenWidthDp
            if(width>=840)4 else if(width>=600)3 else if(width>=340)2 else 1
        }
        val index=(componentIds+motionComponentIds+glassComponentIds).indexOf(id)
        compose.onNodeWithTag("catalog-list").performScrollToIndex(4+index/columns)
        compose.waitForIdle()
        compose.onNode(hasText("Open example") and hasAnyAncestor(hasTestTag("catalog-$id"))).performClick()
        compose.onNodeWithTag("glass-scene").assertIsDisplayed()
    }
    private fun screenshot(name:String) {
        compose.waitForIdle()
        ParcelFileDescriptor.AutoCloseInputStream(InstrumentationRegistry.getInstrumentation().uiAutomation.executeShellCommand("screencap -p /sdcard/Download/span-glass-$name.png")).use{it.readBytes()}
    }
    @Test fun allGlassFamiliesOpenAndReact() {
        assertEquals(12,glassComponentIds.distinct().size)
        for(id in glassComponentIds){
            open(id)
            val expected=when(id){
                "glass-button"->{compose.onNodeWithText("Continue").performClick();"Pressed 1"}
                "glass-toolbar"->{compose.onNodeWithText("Share").performClick();"Share"}
                "glass-tab-bar"->{compose.onNodeWithText("Saved").performClick();"Saved"}
                "glass-navigation-bar"->{compose.onNodeWithText("Done").performClick();"Done"}
                "glass-morphing-controls"->{compose.onNodeWithText("+").performClick();compose.onNodeWithText("Photo").performClick();"Photo"}
                "glass-sheet"->{compose.onNodeWithText("Open panel").performClick();compose.onNodeWithText("Done").performClick();"Done"}
                "glass-search-bar"->{compose.onNode(hasSetTextAction()).performTextInput("Notes");"Search: Notes"}
                "glass-segmented-control"->{compose.onNodeWithText("Week").performClick();"Week"}
                "glass-slider"->{compose.onNode(SemanticsMatcher.keyIsDefined(SemanticsProperties.ProgressBarRangeInfo)).performTouchInput{click(centerRight)};null}
                "glass-switch"->{val n=compose.onNode(SemanticsMatcher.expectValue(SemanticsProperties.Role,Role.Switch));n.performClick();n.assertIsOn();"On"}
                "glass-menu"->{compose.onNodeWithText("Options").performClick();compose.onNodeWithText("Share").performClick();"Share"}
                "glass-card"->{compose.onNodeWithText("Details").performClick();"Details 1"}
                else->error(id)
            }
            if(expected!=null) compose.onNodeWithTag("glass-feedback").assertTextEquals(expected)
            else compose.onNodeWithTag("glass-feedback").assertTextContains("Volume",substring=true)
            if(id=="glass-tab-bar" || id=="glass-card" || id=="glass-switch") screenshot(id.removePrefix("glass-"))
            compose.onNodeWithTag("catalog-back").performClick()
            compose.waitForIdle()
        }
    }
}
