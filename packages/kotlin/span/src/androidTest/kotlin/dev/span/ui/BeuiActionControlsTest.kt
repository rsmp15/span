package dev.span.ui
import androidx.compose.foundation.layout.*
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.unit.dp
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.unit.Density
import dev.span.ui.motion.*
import org.junit.Rule
import org.junit.Test

class BeuiActionControlsTest {
    @get:Rule val compose=createComposeRule()
    @Test fun actualControlledGlyphControlsToggleAndReportCounts(){
        compose.setContent{MotionTheme{
            var saved by remember{mutableStateOf(false)};var liked by remember{mutableStateOf(false)}
            var locked by remember{mutableStateOf(false)};var muted by remember{mutableStateOf(false)}
            var voted by remember{mutableStateOf(false)};var following by remember{mutableStateOf(false)}
            Column(verticalArrangement=Arrangement.spacedBy(16.dp)){
                MotionBookmarkButton(saved,{saved=it})
                MotionLikeButton(liked,{liked=it},128)
                MotionLockToggle(locked,{locked=it})
                MotionMuteToggle(muted,{muted=it})
                MotionUpvoteButton(voted,{voted=it},412)
                MotionFollowButton(following,{following=it})
                Text("State: $saved $liked $locked $muted $voted $following")
            }
        }}
        listOf("Save","Like","Lock","Mute","Upvote","Follow").forEach{label->
            compose.onNodeWithContentDescription(label).performTouchInput{click()}
            compose.onNodeWithContentDescription(label).assertIsSelected()
        }
        compose.onNodeWithText("State: true true true true true true").assertExists()
        compose.onNodeWithContentDescription("Like").assert(SemanticsMatcher.expectValue(androidx.compose.ui.semantics.SemanticsProperties.StateDescription,"129"))
        compose.onNodeWithContentDescription("Upvote").assert(SemanticsMatcher.expectValue(androidx.compose.ui.semantics.SemanticsProperties.StateDescription,"413"))
        listOf("Save","Like","Lock","Mute","Upvote","Follow").forEach{label->
            compose.onNodeWithContentDescription(label).performTouchInput{click()}
            compose.onNodeWithContentDescription(label).assertIsNotSelected()
        }
        compose.onNodeWithText("State: false false false false false false").assertExists()
    }
    @Test fun actualCopyCallbackAndBellState(){
        compose.setContent{MotionTheme{
            var copies by remember{mutableIntStateOf(0)};var unread by remember{mutableIntStateOf(0)}
            Column(verticalArrangement=Arrangement.spacedBy(20.dp)){
                MotionCopyButton({copies++},timeout=5000)
                Text("Copies: $copies")
                MotionNotificationBell(unread,{unread=it})
                MotionButton("New notification",{unread++})
                Text("Unread: $unread")
            }
        }}
        compose.onNodeWithContentDescription("Copy").performTouchInput{click()}
        compose.onNodeWithText("Copies: 1").assertExists()
        compose.onNodeWithContentDescription("Copied").assertIsSelected()
        compose.onNodeWithText("New notification").performTouchInput{click()}
        compose.onNodeWithContentDescription("Notifications, 1 unread").assertIsSelected().performTouchInput{click()}
        compose.onNodeWithText("Unread: 0").assertExists()
        compose.onNodeWithContentDescription("Notifications").assertIsNotSelected()
    }
    @Test fun failedCopyDoesNotShowFalseSuccess(){
        compose.setContent{MotionTheme(disableAnimation=true){MotionCopyButton({throw IllegalStateException("Actual callback failure")})}}
        compose.onNodeWithContentDescription("Copy").performTouchInput{click()}
        compose.onNodeWithContentDescription("Copy").assertExists().assertIsNotSelected()
        compose.onNodeWithContentDescription("Copied").assertDoesNotExist()
    }
    @Test fun followingLabelIsFullyLaidOutAtNormalAndLargeFontScale(){
        var scale by mutableFloatStateOf(1f)
        compose.setContent{MotionTheme(disableAnimation=true){
            val base=LocalDensity.current
            CompositionLocalProvider(LocalDensity provides Density(base.density,scale)){
                MotionFollowButton(true,{})
            }
        }}
        fun assertFullLabel(){
            val layouts=mutableListOf<TextLayoutResult>()
            compose.onNodeWithText("Following",useUnmergedTree=true).performSemanticsAction(SemanticsActions.GetTextLayoutResult){action->
                org.junit.Assert.assertTrue(action(layouts))
            }
            val result=layouts.single()
            org.junit.Assert.assertFalse("Following layout overflow: ${result.size}; width=${result.didOverflowWidth}; height=${result.didOverflowHeight}; lineEnd=${result.getLineEnd(0,visibleEnd=true)}; paragraphWidth=${result.multiParagraph.width}; lastGlyph=${result.getBoundingBox(8)}",result.hasVisualOverflow)
            org.junit.Assert.assertEquals(1,result.lineCount)
            org.junit.Assert.assertEquals("Following".length,result.getLineEnd(0,visibleEnd=true))
        }
        assertFullLabel()
        compose.runOnIdle{scale=1.8f}
        assertFullLabel()
    }
}
