package dev.span.host
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.net.Uri
import android.widget.FrameLayout
import android.widget.MediaController
import android.widget.VideoView
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.ComposeView
import androidx.compose.ui.platform.ViewCompositionStrategy
import androidx.compose.ui.unit.dp
import com.facebook.react.ReactPackage
import com.facebook.react.bridge.*
import com.facebook.react.uimanager.SimpleViewManager
import com.facebook.react.uimanager.ThemedReactContext
import com.facebook.react.uimanager.ViewManager
import com.facebook.react.uimanager.annotations.ReactProp
import dev.span.catalog.ComponentExample
import dev.span.catalog.MotionExample
import dev.span.catalog.componentIds
import dev.span.catalog.motionComponentIds
import dev.span.ui.SpanTheme
import dev.span.ui.motion.MotionTheme
import io.flutter.embedding.android.FlutterTextureView
import io.flutter.embedding.android.FlutterView
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import java.io.File

class SpanPreviewPackage:ReactPackage {
 override fun createNativeModules(context:ReactApplicationContext):List<NativeModule> = listOf(SpanHost(context))
 override fun createViewManagers(context:ReactApplicationContext):List<ViewManager<*,*>> = listOf(SpanNativePreviewManager())
}
class SpanHost(context:ReactApplicationContext):ReactContextBaseJavaModule(context){
 override fun getName()="SpanHost"
 @ReactMethod fun copyText(value:String){(reactApplicationContext.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager).setPrimaryClip(ClipData.newPlainText("Span source",value))}
}
class SpanNativePreviewManager:SimpleViewManager<SpanNativePreview>(){
 override fun getName()="SpanNativePreview"
 override fun createViewInstance(context:ThemedReactContext)=SpanNativePreview(context)
 @ReactProp(name="framework") fun framework(v:SpanNativePreview,x:String?){v.framework=x.orEmpty()}
 @ReactProp(name="componentId") fun componentId(v:SpanNativePreview,x:String?){v.componentId=x.orEmpty()}
 @ReactProp(name="variant") fun variant(v:SpanNativePreview,x:String?){v.variant=x.orEmpty()}
 @ReactProp(name="theme") fun theme(v:SpanNativePreview,x:String?){v.theme=x.orEmpty()}
 @ReactProp(name="file") fun file(v:SpanNativePreview,x:String?){v.file=x.orEmpty()}
 override fun onAfterUpdateTransaction(view:SpanNativePreview){super.onAfterUpdateTransaction(view);view.update()}
 override fun onDropViewInstance(view:SpanNativePreview){view.dispose();super.onDropViewInstance(view)}
}
class SpanNativePreview(private val reactContext:ThemedReactContext):FrameLayout(reactContext),LifecycleEventListener{
 var framework="";var componentId="";var variant="";var theme="light";var file=""
 private var previousKey="";private var engine:FlutterEngine?=null;private var flutter:FlutterView?=null;private var compose:ComposeView?=null;private var video:VideoView?=null
 init{reactContext.addLifecycleEventListener(this)}
 private fun params()=LayoutParams(LayoutParams.MATCH_PARENT,LayoutParams.MATCH_PARENT)
 fun update(){
  val key=listOf(framework,componentId,theme,variant,file).joinToString(":")
  if(key==previousKey||componentId !in componentIds && componentId !in motionComponentIds)return
  previousKey=key;release()
  when(framework){
   "flutter"->{val e=FlutterEngine(reactContext);engine=e
     val route=Uri.Builder().path("/preview").appendQueryParameter("componentId",componentId).appendQueryParameter("theme",theme).appendQueryParameter("variant",variant).build().toString()
     e.navigationChannel.setInitialRoute(route);e.dartExecutor.executeDartEntrypoint(DartExecutor.DartEntrypoint.createDefault())
     val v=FlutterView(reactContext,FlutterTextureView(reactContext));flutter=v;v.attachToFlutterEngine(e);addView(v,params());e.lifecycleChannel.appIsResumed()}
   "kotlin"->{val v=ComposeView(reactContext);compose=v;v.setViewCompositionStrategy(ViewCompositionStrategy.DisposeOnDetachedFromWindow);val id=componentId;val dark=theme=="dark";v.setContent{SpanComposePreview(id,dark)};addView(v,params())}
   "video"->{if(file!="swiftui/"+componentId+".mp4")return
      val cached=File(reactContext.cacheDir,"span-"+componentId+".mp4")
      try{reactContext.assets.open("span-native-videos/"+file).use{input->cached.outputStream().use{input.copyTo(it)}}}catch(_:Exception){return}
      val v=VideoView(reactContext);video=v;v.setVideoURI(Uri.fromFile(cached));val controller=MediaController(reactContext);controller.setAnchorView(v);v.setMediaController(controller);v.setOnPreparedListener{player->player.isLooping=true;v.start()};addView(v,params())}
  }
 }
 private fun release(){video?.stopPlayback();video=null;compose?.disposeComposition();compose=null;flutter?.detachFromFlutterEngine();flutter=null;engine?.lifecycleChannel?.appIsDetached();engine?.destroy();engine=null;removeAllViews()}
 fun dispose(){release();reactContext.removeLifecycleEventListener(this)}
 override fun onHostResume(){engine?.lifecycleChannel?.appIsResumed()}
 override fun onHostPause(){engine?.lifecycleChannel?.appIsPaused();video?.pause()}
 override fun onHostDestroy(){release()}
}
@Composable private fun SpanComposePreview(id:String,dark:Boolean){
 SpanTheme(dark){Box(Modifier.fillMaxSize(),contentAlignment=Alignment.Center){Column(Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).padding(18.dp),verticalArrangement=Arrangement.spacedBy(15.dp)){if(id.startsWith("motion-"))MotionTheme(dark){MotionExample(id.removePrefix("motion-"))}else ComponentExample(id)}}}
}
