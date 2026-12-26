package dev.span.catalog

import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import org.junit.Rule
import org.junit.Test
import org.junit.Assert.assertEquals

class CatalogTest {
    @get:Rule val compose = createAndroidComposeRule<MainActivity>()
    @Test fun everyFamilyOpensItsIndividualExample() {
        assertEquals(44, componentIds.distinct().size)
        for (id in componentIds) {
            val columns=compose.runOnIdle {
                val width=compose.activity.resources.configuration.screenWidthDp
                if(width>=840)4 else if(width>=600)3 else if(width>=340)2 else 1
            }
            val index=(componentIds+motionComponentIds).indexOf(id)
            compose.onNodeWithTag("catalog-list").performScrollToIndex(4+index/columns)
            compose.waitForIdle()
            compose.onNode(hasText("Open example") and hasAnyAncestor(hasTestTag("catalog-$id"))).performClick()
            compose.onNodeWithTag("example-$id").assertIsDisplayed()
            compose.onNodeWithTag("catalog-back").performClick()
            compose.waitForIdle()
            compose.onNodeWithTag("catalog-list").assertIsDisplayed()
        }
    }
}
