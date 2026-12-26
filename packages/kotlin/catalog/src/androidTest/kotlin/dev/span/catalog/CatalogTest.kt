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
            compose.onNodeWithTag("catalog-list").performScrollToNode(hasTestTag("catalog-$id"))
            compose.onNode(hasText("Open example") and hasAnyAncestor(hasTestTag("catalog-$id"))).performClick()
            compose.onNodeWithTag("example-$id").assertIsDisplayed()
            compose.onNodeWithTag("catalog-back").performClick()
            compose.onNodeWithTag("catalog-list").assertIsDisplayed()
        }
    }
}
