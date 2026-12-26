package dev.span.catalog

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.graphics.vector.PathParser
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import dev.span.ui.motion.*

private val roster=listOf("Maya","Kai","Noor","Ravi","Lee").mapIndexed{i,name->MotionDeckItem(i.toString(),name)}
private val colors=listOf(Color(0xFF315F91),Color(0xFF087C86),Color(0xFF98516B),Color(0xFF6151A1),Color(0xFF527A5F))
private val tasks=listOf("Inspect data flow","Build component","Verify behavior")
@Composable internal fun MotionGestureShowcase(id:String){
    when(id){
        "swipe-deck"->{
            var generation by remember{mutableIntStateOf(0)};var status by remember{mutableStateOf("Ready")}
            Box(Modifier.fillMaxWidth(),contentAlignment=Alignment.Center){
                key(generation){
                    MotionSwipeDeckItems(roster,onSwipe={item,right->status=(if(right)"Liked "else"Passed ")+item.label},
                        modifier=Modifier.widthIn(max=300.dp).fillMaxWidth().testTag("gesture-deck-showcase"),
                        onUndo={item,_->status="Restored "+item.label}){
                        Box(Modifier.fillMaxSize().background(Brush.linearGradient(listOf(colors[it.id.toInt()],Color(0xFF1D2836)))),contentAlignment=Alignment.Center){
                            Column(horizontalAlignment=Alignment.CenterHorizontally){
                                ShowcaseGlyph("landscape",52,Color.White)
                                Spacer(Modifier.height(12.dp))
                                Text(it.label,color=Color.White,fontSize=24.sp,fontWeight=FontWeight.SemiBold)
                            }
                        }
                    }
                }
            }
            Text("Deck: $status",color=MotionTheme.colors.muted)
            MotionButton("Reset",{generation++;status="Ready"},variant=MotionVariant.Ghost)
        }
        "swipeable-list"->{
            var items by remember{mutableStateOf(tasks)};var status by remember{mutableStateOf("Ready")}
            MotionSwipeActionList(items.map{item->MotionSwipeRow(item,item,"Swipe to reveal actions",
                leftActions=listOf(MotionSwipeAction("pin","Pin",icon={ShowcaseGlyph("pin",20,it)})),
                rightActions=listOf(MotionSwipeAction("archive","Archive",MotionSwipeTone.Success,icon={ShowcaseGlyph("archive",20,it)}),
                    MotionSwipeAction("delete","Delete",MotionSwipeTone.Danger,icon={ShowcaseGlyph("trash",20,it)})))},
                onAction={item,action,_->status=action.label+" "+item.title;if(action.id!="pin")items=items-item.id},
                modifier=Modifier.testTag("gesture-list-showcase"),onItemPress={status="Opened "+it.title})
            Text("Action: $status",color=MotionTheme.colors.muted);Text("Rows: ${items.size}",color=MotionTheme.colors.muted)
            MotionButton("Reset",{items=tasks;status="Ready"},variant=MotionVariant.Ghost)
        }
        "sortable-stack"->{
            var rows by remember{mutableStateOf(tasks.map{MotionSortItem(it,it)})}
            MotionSortableStackItems(rows,{rows=it},Modifier.testTag("gesture-sort-showcase")){Text(it.label,fontSize=14.sp,color=MotionTheme.colors.foreground)}
            Text("Order: "+rows.joinToString(","){it.label},color=MotionTheme.colors.muted)
        }
        "card"->{
            var selected by remember{mutableStateOf(false)}
            MotionCardSurface(selected=selected,onClick={selected=!selected},accessibilityLabel="Press to select this surface."){
                Column(verticalArrangement=Arrangement.spacedBy(10.dp)){
                    Text("Project card",fontSize=16.sp,fontWeight=FontWeight.SemiBold,color=MotionTheme.colors.foreground)
                    Text("Press to select this surface.",fontSize=14.sp,color=MotionTheme.colors.muted)
                }
            }
            Text(if(selected)"Card: Selected"else"Card: Not selected",color=MotionTheme.colors.muted)
        }
    }
}
private val symbols=mapOf(
    "pin" to "M9 3h6l1 6 3 3v2H5v-2l3-3 1-6ZM12 14v7",
    "archive" to "M3 5h18v4H3zM5 9v11h14V9M10 13h4",
    "trash" to "M4 6h16M9 6V3h6v3M6 6l1 14h10l1-14M10 10v6M14 10v6",
    "landscape" to "M3 20V4h18v16H3Zm1-4 5-6 4 5 3-3 4 4")
@Composable private fun ShowcaseGlyph(kind:String,size:Int,color:Color){
    val path=remember(kind){PathParser().parsePathString(symbols.getValue(kind)).toPath()}
    Canvas(Modifier.size(size.dp)){val factor=this.size.width/24f;scale(factor,factor,pivot=Offset.Zero){drawPath(path,color,style=Stroke(1.8f,cap=StrokeCap.Round,join=StrokeJoin.Round))}}
}
