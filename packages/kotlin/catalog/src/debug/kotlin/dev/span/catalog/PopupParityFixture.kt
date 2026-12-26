package dev.span.catalog

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.PlatformTextStyle
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import dev.span.ui.*

/** Debug-only actual matching Pixel7 fixture using production native controls.
 * Top 102dp is observed reference safe-area 52dp + source body50dp, without double-padding.
 */
@Composable internal fun PopupParityFixture(){
    var radio by remember{mutableStateOf(false)};var popover by remember{mutableStateOf(false)}
    var menuOpen by remember{mutableStateOf(false)};var menu by remember{mutableStateOf("Closed")};var dialog by remember{mutableStateOf(false)}
    Column(Modifier.fillMaxSize().background(Color.White).windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal + WindowInsetsSides.Bottom))
        .verticalScroll(rememberScrollState()).padding(start=20.dp,end=20.dp,top=102.dp,bottom=20.dp),verticalArrangement=Arrangement.spacedBy(24.dp)){
        PopupSection("Radio",if(radio)"B"else"A"){
            Row(verticalAlignment=Alignment.CenterVertically){
                SpanRadio(!radio,{radio=false},label="radio a");PopupFixtureText("A",Modifier.padding(start=12.dp,end=30.dp),14)
                SpanRadio(radio,{radio=true},label="radio b");PopupFixtureText("B",Modifier.padding(start=12.dp),14)
            }
        }
        PopupSection("Popover",if(popover)"Open"else"Closed"){
            Box(Modifier.fillMaxWidth()){
                SpanButton({popover=true},Modifier.fillMaxWidth().semantics{contentDescription="Open popover"}){Text("Open popover")}
                SpanPopover(popover,{popover=false},width=240.dp){
                    Column(Modifier.fillMaxWidth(),horizontalAlignment=Alignment.CenterHorizontally){
                        PopupFixtureText("Popover content",size=14);SpanButton({popover=false},Modifier.semantics{contentDescription="Close popover"},variant=SpanVariant.Ghost){Text("Close popover")}
                    }
                }
            }
        }
        PopupSection("Menu",if(menuOpen)"Open"else menu){
            Box(Modifier.fillMaxWidth()){
                SpanButton({menuOpen=true},Modifier.fillMaxWidth().semantics{contentDescription="Open menu"}){Text("Open menu")}
                SpanMenu(menuOpen,{menuOpen=false},listOf(SpanOption("First","First option",accessibilityLabel="First option"),SpanOption("Second","Second option",accessibilityLabel="Second option")),
                    {menu=it},width=240.dp,alignment=SpanPopupAlignment.Start)
            }
        }
        PopupSection("Dialog",if(dialog)"Open"else"Closed"){
            SpanButton({dialog=true},Modifier.fillMaxWidth().semantics{contentDescription="Open dialog"}){Text("Open dialog")}
            SpanDialogSurface(dialog,{dialog=false},Modifier.semantics(mergeDescendants=true){contentDescription="Dialog surface"}){
                Box(Modifier.fillMaxWidth().height(80.dp),contentAlignment=Alignment.Center){PopupFixtureText("Dialog surface",size=14)}
                Column(Modifier.fillMaxWidth(),horizontalAlignment=Alignment.CenterHorizontally){SpanButton({dialog=false},Modifier.semantics{contentDescription="Close dialog"},variant=SpanVariant.Ghost){Text("Close dialog")}}
            }
        }
    }
}
@Composable private fun PopupSection(title:String,state:String,content:@Composable ()->Unit){
    Column(Modifier.fillMaxWidth(),verticalArrangement=Arrangement.spacedBy(8.dp)){
        Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceBetween,verticalAlignment=Alignment.CenterVertically){
            PopupFixtureText(title,size=18);PopupFixtureText(state,Modifier.semantics{contentDescription="$title state: $state"},14)
        }
        content()
    }
}
@Composable private fun PopupFixtureText(text:String,modifier:Modifier=Modifier,size:Int=14){
    Text(text,modifier,color=Color(0xFF111111),style=TextStyle(fontFamily=FontFamily.SansSerif,fontSize=size.sp,
        letterSpacing=0.sp,platformStyle=PlatformTextStyle(includeFontPadding=true)))
}
