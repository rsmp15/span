package dev.span.catalog

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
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

/** Debug-only exact Toast fixture content using the production native store. */
@Composable internal fun ToastParityFixture(){
    val state=rememberSpanToastState()
    var active by remember{mutableStateOf(listOf<String>())};var events by remember{mutableStateOf(listOf<String>())}
    fun show(name:String,timed:Boolean=false){
        val id=name.lowercase()
        val message=SpanToastMessage(title=name+" notification",description="Saved for later",
            actionLabel="Dismiss "+id,onAction={host,actualId->host.hide(actualId)},id=id,
            onShow={if(name !in active)active=active+name;events=events+"Shown $name"},
            onHide={active=active.filter{it!=name};events=events+"Hidden $name"})
        state.show(if(timed)message else message.copy(durationMillis=null))
    }
    SpanToastLayer(state){
        Column(Modifier.fillMaxSize().background(Color.White).padding(horizontal=20.dp),verticalArrangement=Arrangement.spacedBy(12.dp,Alignment.CenterVertically)){
            ToastFixtureText("Toast",size=18)
            val label=if(active.isEmpty())"Empty"else active.joinToString(",")
            ToastFixtureText(label,Modifier.semantics{contentDescription="Toast stack: $label"},14)
            listOf("First","Second","Third","Timed").forEach{name->
                val text="Show "+name.lowercase()+" toast"
                SpanButton({show(name,name=="Timed")},Modifier.fillMaxWidth().semantics{contentDescription=text}){Text(text)}
            }
            ToastFixtureText(events.joinToString(", "),Modifier.semantics{contentDescription="Toast events: "+events.joinToString(",")},11)
        }
    }
}
@Composable private fun ToastFixtureText(text:String,modifier:Modifier=Modifier,size:Int=14){
    Text(text,modifier,color=Color(0xFF111111),style=TextStyle(fontFamily=FontFamily.SansSerif,fontSize=size.sp,
        letterSpacing=0.sp,platformStyle=PlatformTextStyle(includeFontPadding=true)))
}
