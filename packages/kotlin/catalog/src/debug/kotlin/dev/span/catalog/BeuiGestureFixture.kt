package dev.span.catalog

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.graphics.vector.PathParser
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.PlatformTextStyle
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import dev.span.ui.motion.*

/** Debug-only equivalent fixture. Actual production native gesture APIs. */
@Composable internal fun BeuiGestureFixture(){
    var index by remember{mutableIntStateOf(0)}
    val families=listOf("motion-swipe-deck","motion-swipeable-list","motion-sortable-stack","motion-card")
    MotionTheme(dark=false){
        Column(Modifier.fillMaxSize().background(Color.White).padding(top=52.dp)){
            Row(Modifier.fillMaxWidth().height(56.dp).padding(start=16.dp),horizontalArrangement=Arrangement.SpaceBetween,verticalAlignment=Alignment.CenterVertically){
                GestureFixtureText(families[index],22)
                Box(Modifier.size(48.dp).semantics{contentDescription="Next gesture demo"}.clickable(enabled=index<3,role=Role.Button){index++},contentAlignment=Alignment.Center){
                    GestureFixtureIcon("next",24,Color(0xFF111111))
                }
            }
            Column(Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).padding(20.dp)){
                key(index){GestureFamily(index)}
            }
        }
    }
}
private val names=listOf("Maya","Kai","Noor","Ravi","Lee")
private val deckColors=listOf(Color(0xFF315F91),Color(0xFF087C86),Color(0xFF98516B),Color(0xFF6151A1),Color(0xFF527A5F))
private val itemNames=listOf("Inspect data flow","Build component","Verify behavior")
@Composable private fun GestureFamily(index:Int){
    var state by remember{mutableStateOf("Ready")}
    var items by remember{mutableStateOf(itemNames.map{MotionSortItem(it,it)})}
    var selected by remember{mutableStateOf(false)}
    Column(Modifier.fillMaxWidth(),verticalArrangement=Arrangement.spacedBy(10.dp)){
        when(index){
            0->Box(Modifier.fillMaxWidth(),contentAlignment=Alignment.Center){
                MotionSwipeDeckItems(names.mapIndexed{i,name->MotionDeckItem(i.toString(),name)},onSwipe={item,right->state=(if(right)"Liked "else"Passed ")+item.label},
                    modifier=Modifier.widthIn(max=300.dp).fillMaxWidth(),onUndo={item,_->state="Restored "+item.label}){
                    Box(Modifier.fillMaxSize().background(Brush.linearGradient(listOf(deckColors[it.id.toInt()],Color(0xFF1D2836)))),contentAlignment=Alignment.Center){
                        Column(horizontalAlignment=Alignment.CenterHorizontally){
                            GestureFixtureIcon("landscape",52,Color.White)
                            Spacer(Modifier.height(12.dp))
                            GestureFixtureText(it.label,24,FontWeight.SemiBold,Color.White)
                        }
                    }
                }
            }
            1->MotionSwipeActionList(items.map{item->MotionSwipeRow(item.id,item.label,"Swipe to reveal actions",
                leftActions=listOf(MotionSwipeAction("pin","Pin",MotionSwipeTone.Neutral,icon={GestureFixtureIcon("pin",20,it)})),
                rightActions=listOf(MotionSwipeAction("archive","Archive",MotionSwipeTone.Success,icon={GestureFixtureIcon("archive",20,it)}),
                    MotionSwipeAction("delete","Delete",MotionSwipeTone.Danger,icon={GestureFixtureIcon("trash",20,it)})))},
                onAction={item,action,_->state=action.label+" "+item.title;if(action.id!="pin")items=items.filter{it.id!=item.id}},
                onItemPress={state="Opened "+it.title})
            2->MotionSortableStackItems(items,{items=it;state="Reordered"}){GestureFixtureText(it.label,14)}
            3->MotionCardSurface(selected=selected,onClick={selected=!selected;state=if(selected)"Selected"else"Unselected"},
                accessibilityLabel="Press to select this surface."){
                Column(verticalArrangement=Arrangement.spacedBy(10.dp)){
                    GestureFixtureText("Project card",16,FontWeight.SemiBold)
                    GestureFixtureText("Press to select this surface.",14)
                }
            }
        }
        GestureFixtureText(state,14)
    }
}
@Composable private fun GestureFixtureText(text:String,size:Int,weight:FontWeight=FontWeight.Normal,color:Color=Color(0xFF111111)){
    Text(text,color=color,style=TextStyle(fontSize=size.sp,fontWeight=weight,fontFamily=FontFamily.SansSerif,
        letterSpacing=0.sp,platformStyle=PlatformTextStyle(includeFontPadding=true)))
}
private val iconPaths=mapOf(
    "pin" to "M9 3h6l1 6 3 3v2H5v-2l3-3 1-6ZM12 14v7",
    "archive" to "M3 5h18v4H3zM5 9v11h14V9M10 13h4",
    "trash" to "M4 6h16M9 6V3h6v3M6 6l1 14h10l1-14M10 10v6M14 10v6",
    "landscape" to "M3 20V4h18v16H3Zm1-4 5-6 4 5 3-3 4 4",
    "next" to "m9 6 6 6-6 6")
@Composable private fun GestureFixtureIcon(kind:String,size:Int,color:Color){
    val path=remember(kind){PathParser().parsePathString(iconPaths.getValue(kind)).toPath()}
    Canvas(Modifier.size(size.dp)){
        val factor=this.size.width/24f
        scale(factor,factor,pivot=androidx.compose.ui.geometry.Offset.Zero){drawPath(path,color,style=Stroke(if(kind=="next")2f else 1.8f,cap=StrokeCap.Round,join=StrokeJoin.Round))}
    }
}
