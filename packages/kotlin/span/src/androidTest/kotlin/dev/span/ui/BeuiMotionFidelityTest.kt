package dev.span.ui

import androidx.compose.foundation.layout.*
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.unit.dp
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.layout.boundsInRoot
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createComposeRule
import dev.span.ui.motion.*
import org.junit.Rule
import org.junit.Test

class BeuiMotionFidelityTest {
    @get:Rule val compose=createComposeRule()
    @Test fun actualCartMorphCheckboxAndAccordion(){
        compose.setContent{MotionTheme{
            var qty by remember{mutableIntStateOf(0)}
            var checked by remember{mutableStateOf(false)}
            var expanded by remember{mutableStateOf(false)}
            Column{
                MotionAddToCart(qty,{qty=it},max=2)
                MotionCheckbox(checked,{checked=it},"Accept")
                MotionBouncyAccordion("Disclosure",expanded,{expanded=it}){Text("Real content")}
                Text("Quantity $qty")
            }
        }}
        compose.onNodeWithText("Add to cart").performTouchInput{click()}
        compose.onNodeWithContentDescription("Remove from cart").assertIsDisplayed()
        compose.onNodeWithContentDescription("Add one").performTouchInput{click()}
        compose.onNodeWithText("Quantity 2").assertExists()
        compose.onNodeWithContentDescription("Add one").assertIsNotEnabled()
        compose.onNodeWithContentDescription("Remove one").performTouchInput{click()}
        compose.onNodeWithContentDescription("Remove from cart").performTouchInput{click()}
        compose.onNodeWithText("Add to cart").assertIsDisplayed()
        compose.onNodeWithText("Accept").performTouchInput{click()}
        compose.onNode(SemanticsMatcher.expectValue(SemanticsProperties.Role,androidx.compose.ui.semantics.Role.Checkbox)).assertIsOn()
        compose.onNodeWithText("Disclosure").performTouchInput{click()}
        compose.onNodeWithText("Real content").assertIsDisplayed()
        compose.onNodeWithText("Disclosure").performTouchInput{click()}
        compose.onNodeWithText("Real content").assertDoesNotExist()
    }
    @Test fun actualDeckGestureDismissesTopCard(){
        compose.setContent{MotionTheme{
            var cards by remember{mutableStateOf(listOf("First","Second","Third"))}
            var direction by remember{mutableStateOf("No swipe")}
            Column{
                MotionSwipeDeck(cards,{item,right->cards=cards-item;direction=if(right)"Right"else"Left"},Modifier.testTag("deck"))
                Text(direction)
            }
        }}
        compose.onNodeWithTag("deck").performTouchInput{swipe(Offset(width*.25f,height*.3f),Offset(width*.85f,height*.3f),durationMillis=430)}
        compose.waitForIdle()
        compose.onNodeWithText("Right").assertExists()
        compose.onNodeWithText("First").assertDoesNotExist()
        compose.onNodeWithText("Second").assertIsDisplayed()
    }
    @Test fun actualListRevealThenDelete(){
        compose.setContent{MotionTheme{
            var rows by remember{mutableStateOf(listOf("First","Second","Third"))}
            Column{
                MotionSwipeableList(rows,{rows=rows-it},Modifier.testTag("list"))
                Text("Count ${rows.size}")
            }
        }}
        compose.onNodeWithTag("list").performTouchInput{swipe(Offset(width*.65f,height*.14f),Offset(width*.45f,height*.14f),durationMillis=450)}
        compose.waitForIdle()
        compose.onNodeWithText("Delete").assertIsDisplayed().performTouchInput{click()}
        compose.onNodeWithText("Count 2").assertExists()
        compose.onNodeWithText("First").assertDoesNotExist()
    }
    @Test fun actualLongPressDragReordersMeasuredSlots(){
        compose.setContent{MotionTheme{
            var rows by remember{mutableStateOf(listOf("First","Second","Third"))}
            Column{
                MotionSortableStack(rows,{rows=it},Modifier.testTag("sort"))
                Text("Order: "+rows.joinToString(","))
            }
        }}
        compose.onNodeWithTag("sort").performTouchInput{
            val start=Offset(width*.38f,height*.14f)
            down(start);advanceEventTime(320)
            moveTo(Offset(start.x,height*.46f));advanceEventTime(180)
            moveTo(Offset(start.x,height*.84f));advanceEventTime(180);up()
        }
        compose.waitForIdle()
        compose.onNodeWithText("Order: Second,Third,First").assertExists()
    }
    @Test fun visualCheckboxKeepsAccessibleHitAreaAndAccordionGroupSingleState(){
        var visual=Rect.Zero
        compose.setContent{MotionTheme(disableAnimation=true){
            var checked by remember{mutableStateOf(false)}
            var selected by remember{mutableStateOf<String?>(null)}
            Column(Modifier.fillMaxWidth().padding(top=24.dp)){
                MotionCheckbox(checked,{checked=it},"Accept small",Modifier.onGloballyPositioned{visual=it.boundsInRoot()})
                Spacer(Modifier.height(30.dp))
                MotionBouncyAccordionGroup(listOf(
                    MotionAccordionEntry("first","First group"){Text("First content")},
                    MotionAccordionEntry("second","Second group"){Text("Second content")}),selected,{selected=it})
            }
        }}
        compose.waitForIdle()
        val maxVisual=with(compose.density){24.dp.toPx()}
        org.junit.Assert.assertTrue("Visual checkbox layout stays source-sized instead of occupying touch slop: ${visual.height}",visual.height in 1f..maxVisual)
        // Native Compose's extended touch target must still react outside the visual rectangle.
        val extra=with(compose.density){8.dp.toPx()}
        compose.onRoot().performTouchInput{click(Offset(visual.center.x,visual.top-extra))}
        compose.onNode(SemanticsMatcher.expectValue(SemanticsProperties.Role,androidx.compose.ui.semantics.Role.Checkbox)).assertIsOn()
        compose.onNodeWithText("First group").performClick()
        compose.onNodeWithText("First content").assertExists()
        compose.onNodeWithText("Second group").performClick()
        compose.onNodeWithText("First content").assertDoesNotExist()
        compose.onNodeWithText("Second content").assertExists()
        compose.onNodeWithText("Second group").performClick()
        compose.onNodeWithText("Second content").assertDoesNotExist()
    }
}
