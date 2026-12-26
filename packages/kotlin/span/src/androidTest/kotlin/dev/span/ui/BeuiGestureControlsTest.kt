package dev.span.ui

import androidx.compose.foundation.layout.*
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.unit.dp
import dev.span.ui.motion.*
import org.junit.Rule
import org.junit.Test

class BeuiGestureControlsTest {
    @get:Rule val compose=createComposeRule()
    @Test fun richDeckSwipesAndRestoresActualCard(){
        val cards=listOf(MotionDeckItem("maya","Maya"),MotionDeckItem("kai","Kai"),MotionDeckItem("noor","Noor"))
        compose.setContent{MotionTheme{
            var state by remember{mutableStateOf("Ready")}
            Column{
                MotionSwipeDeckItems(cards,{item,right->state=(if(right)"Liked "else"Passed ")+item.label},
                    Modifier.width(300.dp).testTag("source-deck"),onUndo={item,_->state="Restored "+item.label}){Text(it.label)}
                Text(state)
            }
        }}
        compose.onNodeWithContentDescription("Maya, card 1 of 3").performTouchInput{
            swipe(Offset(width*.15f,height*.45f),Offset(width*.90f,height*.45f),durationMillis=500)
        }
        compose.waitForIdle()
        compose.onNodeWithText("Liked Maya").assertExists()
        compose.onNodeWithContentDescription("Kai, card 2 of 3").assertIsDisplayed()
        compose.onNodeWithContentDescription("Undo").performClick()
        compose.waitForIdle()
        compose.onNodeWithText("Restored Maya").assertExists()
        compose.onNodeWithContentDescription("Maya, card 1 of 3").assertIsDisplayed()
    }

    @Test fun fullSwipeRunsOutermostDeleteAndPartialRevealsArchive(){
        compose.setContent{MotionTheme{
            var rows by remember{mutableStateOf(listOf("Inspect data flow","Build component","Verify behavior"))}
            var state by remember{mutableStateOf("Ready")}
            Column{
                MotionSwipeActionList(rows.map{MotionSwipeRow(it,it,"Swipe to reveal actions",
                    leftActions=listOf(MotionSwipeAction("pin","Pin")),
                    rightActions=listOf(MotionSwipeAction("archive","Archive",MotionSwipeTone.Success),MotionSwipeAction("delete","Delete",MotionSwipeTone.Danger)))},
                    {item,action,full->state="${action.label} ${item.title} ${if(full)"full"else"tap"}";if(action.id!="pin")rows=rows-item.id},Modifier.testTag("source-list"))
                Text(state)
            }
        }}
        compose.onNodeWithContentDescription("Inspect data flow").performTouchInput{
            swipe(Offset(width*.92f,height*.5f),Offset(width*.08f,height*.5f),durationMillis=500)
        }
        compose.waitForIdle()
        compose.onNodeWithText("Delete Inspect data flow full").assertExists()
        compose.onNodeWithContentDescription("Inspect data flow").assertDoesNotExist()
        compose.onNodeWithContentDescription("Build component").performTouchInput{
            swipe(Offset(width*.78f,height*.5f),Offset(width*.51f,height*.5f),durationMillis=500)
        }
        compose.waitForIdle()
        compose.onNodeWithContentDescription("Build component").assert(SemanticsMatcher.expectValue(androidx.compose.ui.semantics.SemanticsProperties.StateDescription,"Actions revealed"))
        compose.waitUntil(5000){compose.onAllNodesWithText("Archive").fetchSemanticsNodes().isNotEmpty()}
        compose.onNodeWithText("Archive").assertIsDisplayed().performTouchInput{click()}
        compose.onNodeWithText("Archive Build component tap").assertExists()
    }

    @Test fun leadingGripReordersMeasuredRowsAndUndoRestores(){
        compose.setContent{MotionTheme{
            var rows by remember{mutableStateOf(listOf("Inspect data flow","Build component","Verify behavior").map{MotionSortItem(it,it)})}
            Column{
                MotionSortableStackItems(rows,{rows=it},Modifier.testTag("source-sort")){Text(it.label)}
                Text(rows.joinToString(","){it.label})
            }
        }}
        val firstRow=compose.onNodeWithContentDescription("Inspect data flow").fetchSemanticsNode().boundsInRoot
        val heightDp=with(compose.density){firstRow.height.toDp().value}
        org.junit.Assert.assertTrue("Actual source row including outline is 62dp; measured $heightDp",heightDp in 61.5f..62.5f)
        val gripY=with(compose.density){31.dp.toPx()};val moveStep=with(compose.density){18.dp.toPx()}
        compose.onNodeWithTag("source-sort").performTouchInput{
            val x=width*.065f;val y=gripY
            down(Offset(x,y));advanceEventTime(450)
            for(n in 1..8){moveTo(Offset(x,y+ n*moveStep));advanceEventTime(60)}
            up()
        }
        compose.waitForIdle()
        compose.onRoot().printToLog("ActualMeasuredSort")
        compose.onNodeWithText("Build component,Verify behavior,Inspect data flow").assertExists()
        compose.onNodeWithText("Undo reorder").performClick()
        compose.onNodeWithText("Inspect data flow,Build component,Verify behavior").assertExists()
    }

    @Test fun selectableSurfaceUsesControlledState(){
        compose.setContent{MotionTheme{
            var active by remember{mutableStateOf(false)}
            MotionCardSurface(selected=active,onClick={active=!active},accessibilityLabel="Press to select this surface."){
                Text("Project card");Text("Press to select this surface.")
            }
        }}
        compose.onNodeWithContentDescription("Press to select this surface.").performTouchInput{click()}
        compose.onNodeWithContentDescription("Press to select this surface.").assertIsSelected()
    }
}
