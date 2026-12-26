package dev.span.catalog

import android.os.Bundle
import android.os.Build
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.util.Log
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.core.view.WindowCompat
import androidx.compose.foundation.background
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.*
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.layout.positionInWindow
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.PlatformTextStyle
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import dev.span.ui.*

/** Debug-only original matched fixture, using real Span widgets, not a replacement rendering. */
class MotionParityActivity : ComponentActivity(){
    private val witnessActive=mutableStateOf(false)
    private val receiver=object:BroadcastReceiver(){override fun onReceive(context:Context?,intent:Intent?){
        if(intent?.action=="dev.span.catalog.CADENCE"){
            witnessActive.value=intent.getBooleanExtra("enabled",false)
            Log.i("SpanCadence","active "+witnessActive.value)
        }
    }}
    override fun onCreate(savedInstanceState:Bundle?){
        super.onCreate(savedInstanceState)
        WindowCompat.setDecorFitsSystemWindows(window,false)
        WindowCompat.getInsetsController(window,window.decorView).isAppearanceLightStatusBars=true
        WindowCompat.getInsetsController(window,window.decorView).isAppearanceLightNavigationBars=true
        val filter=IntentFilter("dev.span.catalog.CADENCE")
        if(Build.VERSION.SDK_INT>=33)registerReceiver(receiver,filter,Context.RECEIVER_EXPORTED)else registerReceiver(receiver,filter)
        setContent{SpanTheme(false){MotionParityFixture(witnessActive.value)}}
    }
    override fun onDestroy(){unregisterReceiver(receiver);super.onDestroy()}
}

@Composable private fun FixtureText(text:String,modifier:Modifier=Modifier,size:Int=16){
    Text(text,modifier,color=Color(0xFF111111),style=TextStyle(fontFamily=FontFamily.SansSerif,fontSize=size.sp,
        letterSpacing=0.sp,platformStyle=PlatformTextStyle(includeFontPadding=true)))
}

@Composable private fun MotionParityFixture(witnessActive:Boolean){
    var selected by remember{mutableStateOf(setOf<String>())}
    var checked by remember{mutableStateOf(false)}
    Box(Modifier.fillMaxSize().background(Color.White)){
        Column(Modifier.fillMaxWidth().padding(start=20.dp,end=20.dp,top=90.dp)){
            FixtureText("Accordion · normal motion",size=18)
            Spacer(Modifier.height(12.dp))
            SpanAccordionGroup(
                entries=listOf(
                    SpanAccordionEntry("one","Motion probe",titleContent={FixtureText("Motion probe",it)},accessibilityLabel="motion accordion"){
                        Box(Modifier.fillMaxWidth().height(96.dp).background(Color(0xFFD600A6)).semantics{contentDescription="motion content visible"})
                    },
                    SpanAccordionEntry("two","Follower",leading={Box(Modifier.size(24.dp,12.dp).background(Color(0xFF00A050)))},
                        leadingSpacing=24.dp,titleContent={FixtureText("Follower",it)},accessibilityLabel="motion follower"){
                        FixtureText("Second item")
                    }),
                selected=selected,onSelectedChange={selected=it}
            )
        }
        Column(Modifier.align(Alignment.BottomStart).fillMaxWidth().padding(start=20.dp,end=20.dp,bottom=130.dp)){
            FixtureText("Checkbox · normal motion",size=18)
            Spacer(Modifier.height(20.dp))
            SpanCheckbox(checked,{checked=it},label="motion checkbox")
        }
        // A debug capture witness only, isolated from all component geometry and semantics.
        Box(Modifier.align(Alignment.BottomEnd).navigationBarsPadding().padding(end=8.dp,bottom=8.dp)) { CadenceWitness(witnessActive) }
    }
}

@Composable private fun CadenceWitness(active:Boolean){
    var phase by remember{mutableIntStateOf(0)}
    LaunchedEffect(active){
        if(active)while(true){withFrameNanos { phase=(phase+1) and 15 }}
    }
    Canvas(Modifier.size(8.dp).onGloballyPositioned { co->
        val pos=co.positionInWindow()
        Log.i("SpanCadence","bounds ${pos.x.toInt()} ${pos.y.toInt()} ${co.size.width} ${co.size.height}")
    }.clearAndSetSemantics{}){
        // Read the changing state only in this tiny draw pass, not in the component tree.
        val now=phase
        val w=size.width/2f;val h=size.height/2f
        for(i in 0..3)drawRect(if((now and (1 shl i))!=0)Color.Black else Color.White,
            topLeft=Offset((i%2)*w,(i/2)*h),size=Size(w,h))
    }
}
