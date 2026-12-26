package dev.span.catalog

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.core.view.WindowCompat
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
import dev.span.ui.SpanTheme
import dev.span.ui.motion.*

/** Isolated real beUI fixture. Actual previously green source components unchanged. */
class MotionParityActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WindowCompat.setDecorFitsSystemWindows(window,false)
        WindowCompat.getInsetsController(window,window.decorView).isAppearanceLightStatusBars=true
        WindowCompat.getInsetsController(window,window.decorView).isAppearanceLightNavigationBars=true
        setContent{SpanTheme(false){MotionTheme(false){BeuiFixture()}}}
    }
}
@Composable private fun FText(text:String,modifier:Modifier=Modifier,size:Int=16){
    Text(text,modifier,color=Color(0xFF111111),style=TextStyle(fontFamily=FontFamily.SansSerif,fontSize=size.sp,
        letterSpacing=0.sp,platformStyle=PlatformTextStyle(includeFontPadding=true)))
}
@Composable private fun Section(title:String,state:String,content:@Composable ()->Unit){
    Column(Modifier.fillMaxWidth(),verticalArrangement=Arrangement.spacedBy(8.dp)){
        Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceBetween,verticalAlignment=Alignment.CenterVertically){
            FText(title,size=18);FText(state,Modifier.semantics{contentDescription="$title state: $state"},size=14)
        }
        content()
    }
}
@Composable private fun BeuiFixture(){
    var checked by remember{mutableStateOf(false)}
    var expanded by remember{mutableStateOf<String?>(null)}
    var quantity by remember{mutableIntStateOf(0)}
    Box(Modifier.fillMaxSize().background(Color.White)){
        Column(Modifier.fillMaxWidth().padding(start=20.dp,end=20.dp,top=90.dp),verticalArrangement=Arrangement.spacedBy(24.dp)){
            Section("Checkbox",if(checked)"Selected"else"Unselected"){
                MotionCheckbox(checked,{checked=it},"Accept",Modifier.semantics{contentDescription="motion beui checkbox"})
            }
            Section("Accordion",if(expanded=="probe")"Expanded"else"Collapsed"){
                Column(verticalArrangement=Arrangement.spacedBy(12.dp)){
                    MotionBouncyAccordion("Motion accordion probe",expanded=="probe",{expanded=if(it)"probe"else null}){
                        Box(Modifier.fillMaxWidth().height(96.dp).background(Color(0xFFD600A6)))
                    }
                    MotionBouncyAccordion("Motion follower",expanded=="follower",{expanded=if(it)"follower"else null}){
                        FText("Follower content")
                    }
                }
            }
            Section("Cart",quantity.toString()){MotionAddToCart(quantity,{quantity=it})}
        }
    }
}
