package dev.span.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toPixelMap
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.unit.dp
import org.junit.Rule
import org.junit.Test

class GlassBackdropBoundsTest {
    @get:Rule val compose=createComposeRule()
    @Test fun actualBackdropDrawStaysBoundedWhileContentAndButtonRemainLive(){
        compose.setContent{SpanTheme(false){
            var presses by remember{mutableIntStateOf(0)}
            Column{
                Box(Modifier.size(160.dp).background(Color.Green).testTag("actual-glass-clip-root")){
                    SpanGlassBackdrop(Modifier.offset(30.dp,30.dp).size(100.dp),backdrop={
                        Canvas(Modifier.fillMaxSize()){
                            val bleed=20.dp.toPx()
                            drawRect(Color.Red,topLeft=Offset(-bleed,-bleed),size=Size(size.width+bleed*2,size.height+bleed*2))
                        }
                    }){
                        // Deliberately permit interactive content to extend beyond the backdrop.
                        Box(Modifier.offset(90.dp,15.dp).size(20.dp).background(Color.Blue))
                        SpanGlassButton("Go",{presses++},Modifier.align(Alignment.Center))
                    }
                }
                SpanText("Presses: $presses")
            }
        }}
        val image=compose.onNodeWithTag("actual-glass-clip-root").captureToImage().toPixelMap()
        fun pixel(x:Int,y:Int)=with(compose.density){image[x.dp.roundToPx(),y.dp.roundToPx()]}
        fun same(actual:Color,expected:Color)=kotlin.math.abs(actual.red-expected.red)<.05f&&
            kotlin.math.abs(actual.green-expected.green)<.05f&&kotlin.math.abs(actual.blue-expected.blue)<.05f
        check(same(pixel(20,50),Color.Green)){"Backdrop bled left into surrounding native UI: "+pixel(20,50)}
        check(same(pixel(35,35),Color.Red)){"Actual backdrop missing inside its bounds: "+pixel(35,35)}
        check(same(pixel(135,50),Color.Blue)){"Interactive/content layer was unexpectedly clipped: "+pixel(135,50)}
        compose.onNodeWithText("Go").performTouchInput{click()}
        compose.onNodeWithText("Presses: 1").assertExists()
    }
}
