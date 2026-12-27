package dev.span.catalog

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.SideEffect
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.platform.testTag
import android.app.Activity
import androidx.core.view.WindowCompat
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.ExperimentalComposeUiApi
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.testTagsAsResourceId
import androidx.compose.ui.draw.clip
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import dev.span.ui.SpanTheme
import dev.span.ui.motion.MotionTheme

/**
 * Debug-only capture host. It uses exactly the same actual composables and
 * example state as Catalog; no surrogate component or animation is rendered.
 * Removing browsing chrome keeps small controls legible in native screen recordings.
 */
@OptIn(ExperimentalComposeUiApi::class)
@Composable
internal fun CaptureCatalog(id:String,dark:Boolean=false){
    val entry=galleryEntries.first{it.id==id}
    SpanTheme(dark){
        val colors=SpanTheme.colors
        val view=LocalView.current
        SideEffect {
            (view.context as? Activity)?.window?.let{window->
                val bars=WindowCompat.getInsetsController(window,view)
                bars.isAppearanceLightStatusBars=!dark
                bars.isAppearanceLightNavigationBars=!dark
            }
        }
        BoxWithConstraints(Modifier.fillMaxSize().semantics { testTagsAsResourceId = true; contentDescription = if(dark) "Span capture appearance: Dark" else "Span capture appearance: Light" }.testTag(if(dark)"span-capture-dark" else "span-capture-light").background(colors.background).systemBarsPadding()){
            val viewport=maxHeight
            Column(Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).heightIn(min=viewport).padding(horizontal=20.dp,vertical=16.dp),
                verticalArrangement=Arrangement.Center,horizontalAlignment=Alignment.CenterHorizontally){
                Column(Modifier.widthIn(max=480.dp).fillMaxWidth(),verticalArrangement=Arrangement.spacedBy(12.dp)){
                    Text(if(entry.group==GalleryGroup.Glass)"SPAN / GLASS" else if(entry.group==GalleryGroup.Advanced)"SPAN / ADVANCED" else if(entry.motion)"SPAN / MOTION" else "SPAN / CORE",fontSize=11.sp,fontWeight=FontWeight.SemiBold,color=colors.muted)
                    Text(entry.title,fontSize=24.sp,fontWeight=FontWeight.Bold,color=colors.foreground)
                    Text("Live preview",fontSize=12.sp,color=colors.muted)
                    val shape=RoundedCornerShape(18.dp)
                    Column(Modifier.fillMaxWidth().clip(shape).background(colors.surface).border(1.dp,colors.border,shape).padding(14.dp),verticalArrangement=Arrangement.spacedBy(12.dp)){
                        if(entry.group==GalleryGroup.Glass)GlassExample(entry.id)else if(entry.group==GalleryGroup.Advanced)AdvancedExample(entry.id)else if(entry.motion)MotionTheme(dark){MotionExample(entry.id.removePrefix("motion-"))}else ComponentExample(entry.id)
                    }
                }
            }
        }
    }
}
