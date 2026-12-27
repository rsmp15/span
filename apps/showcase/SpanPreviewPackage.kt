package dev.span.host
import android.app.Activity
import android.content.Intent
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.net.Uri
import android.widget.FrameLayout
import android.widget.MediaController
import android.widget.VideoView
import android.widget.TextView
import android.graphics.Color
import java.net.URL
import javax.net.ssl.HttpsURLConnection
import java.security.MessageDigest
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.activity.result.ActivityResultRegistryOwner
import androidx.activity.compose.LocalActivityResultRegistryOwner
import androidx.lifecycle.LifecycleOwner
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
import dev.span.catalog.glassComponentIds
import dev.span.catalog.advancedComponentIds
import dev.span.catalog.GlassExample
import dev.span.catalog.AdvancedExample
import dev.span.ui.SpanTheme
import dev.span.ui.motion.MotionTheme
import dev.flutter.packages.file_selector_android.FileSelectorAndroidPlugin
import io.flutter.embedding.android.FlutterTextureView
import io.flutter.embedding.android.ExclusiveAppComponent
import io.flutter.embedding.android.FlutterView
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import java.io.File
import java.lang.ref.WeakReference

private val kotlinNativeIds=(componentIds+motionComponentIds+glassComponentIds+advancedComponentIds).distinct().sorted()
class SpanPreviewPackage:ReactPackage {
 override fun createNativeModules(context:ReactApplicationContext):List<NativeModule> = listOf(SpanHost(context))
 override fun createViewManagers(context:ReactApplicationContext):List<ViewManager<*,*>> = listOf(SpanNativePreviewManager())
}
class SpanHost(context:ReactApplicationContext):ReactContextBaseJavaModule(context){
 override fun getName()="SpanHost"
 @ReactMethod fun copyText(value:String){(reactApplicationContext.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager).setPrimaryClip(ClipData.newPlainText("Span source",value))}
 @ReactMethod fun getKotlinCatalog(promise:Promise){
   // This is the actual Android catalog registry from the package compiled into
   // the host. The JS shell must never call an unavailable native component.
   val result=Arguments.createArray();val ids=kotlinNativeIds
   ids.forEach{result.pushString(it)};android.util.Log.i("SpanHost","Kotlin native registry: "+ids.joinToString(","));promise.resolve(result)
 }
}
class SpanNativePreviewManager:SimpleViewManager<SpanNativePreview>(){
 override fun getName()="SpanNativePreview"
 override fun createViewInstance(context:ThemedReactContext)=SpanNativePreview(context)
 @ReactProp(name="framework") fun framework(v:SpanNativePreview,x:String?){v.framework=x.orEmpty()}
 @ReactProp(name="componentId") fun componentId(v:SpanNativePreview,x:String?){v.componentId=x.orEmpty()}
 @ReactProp(name="variant") fun variant(v:SpanNativePreview,x:String?){v.variant=x.orEmpty()}
 @ReactProp(name="theme") fun theme(v:SpanNativePreview,x:String?){v.theme=x.orEmpty()}
 @ReactProp(name="file") fun file(v:SpanNativePreview,x:String?){v.file=x.orEmpty()}
 @ReactProp(name="sha256") fun sha256(v:SpanNativePreview,x:String?){v.sha256=x.orEmpty()}
 @ReactProp(name="bytes") fun bytes(v:SpanNativePreview,x:Int){v.bytes=x}
 override fun onAfterUpdateTransaction(view:SpanNativePreview){super.onAfterUpdateTransaction(view);view.update()}
 override fun onDropViewInstance(view:SpanNativePreview){view.dispose();super.onDropViewInstance(view)}
}
// Actual file_selector_android 0.5.2+13 uses request 222 with Activity.startActivityForResult.
// The RN ThemedReactContext listener was not invoked in the proved Expo host.
// Route precisely that request from the generated Android Activity itself.
// Weak references and identity checks avoid leaking a destroyed Activity/preview.
object SpanFlutterActivityResultBridge {
 const val FILE_SELECTOR_REQUEST=222
 private var host:WeakReference<Activity>?=null
 private var preview:WeakReference<SpanNativePreview>?=null
 fun attach(activity:Activity,view:SpanNativePreview){host=WeakReference(activity);preview=WeakReference(view)}
 fun detach(view:SpanNativePreview){if(preview?.get()===view){host=null;preview=null}}
 fun dispatch(activity:Activity,requestCode:Int,resultCode:Int,data:Intent?):Boolean {
   if(requestCode!=FILE_SELECTOR_REQUEST || host?.get()!==activity)return false
   return preview?.get()?.dispatchFlutterActivityResult(requestCode,resultCode,data)?:false
 }
}
class SpanNativePreview(private val reactContext:ThemedReactContext):FrameLayout(reactContext),LifecycleEventListener,ActivityEventListener{
 var framework="";var componentId="";var variant="";var theme="light";var file="";var sha256="";var bytes=0
 private var previousKey="";private var activityAttached=false;private var engine:FlutterEngine?=null;private var flutter:FlutterView?=null;private var compose:ComposeView?=null;private var video:VideoView?=null
 init{reactContext.addLifecycleEventListener(this);reactContext.addActivityEventListener(this)}
 private fun params()=LayoutParams(LayoutParams.MATCH_PARENT,LayoutParams.MATCH_PARENT)
 fun update(){
  val key=listOf(framework,componentId,theme,if(hasFocusedVariant(componentId,variant))variant else "",file,sha256,bytes.toString()).joinToString(":")
  if(key==previousKey||!componentId.matches(Regex("[a-z0-9]+(?:-[a-z0-9]+)*")))return
  if(framework=="kotlin"&&componentId !in kotlinNativeIds)return
  previousKey=key;release()
  when(framework){
   "flutter"->{val e=FlutterEngine(reactContext);engine=e
     // Add the real ActivityAware plugin by direct type reference if automatic
     // generated registration did not occur. Reflection-only registration can
     // be stripped by the Expo host R8 build (observed exact78a DEX).
     if(!e.plugins.has(FileSelectorAndroidPlugin::class.java))e.plugins.add(FileSelectorAndroidPlugin())
     android.util.Log.i("SpanHost","Flutter file selector registered: "+e.plugins.has(FileSelectorAndroidPlugin::class.java))
     val route=Uri.Builder().path("/preview").appendQueryParameter("componentId",componentId).appendQueryParameter("theme",theme).appendQueryParameter("variant",variant).build().toString()
     e.navigationChannel.setInitialRoute(route);attachFlutterActivity(e);e.dartExecutor.executeDartEntrypoint(DartExecutor.DartEntrypoint.createDefault())
     val v=FlutterView(reactContext,FlutterTextureView(reactContext));flutter=v;v.attachToFlutterEngine(e);addView(v,params());e.lifecycleChannel.appIsResumed()}
   "kotlin"->{val v=ComposeView(reactContext);compose=v;v.setViewCompositionStrategy(ViewCompositionStrategy.DisposeOnDetachedFromWindow);val id=componentId;val dark=theme=="dark";val usage=variant;v.setContent{val owner=reactContext.currentActivity as? ActivityResultRegistryOwner
      if(owner!=null)CompositionLocalProvider(LocalActivityResultRegistryOwner provides owner){SpanComposePreview(id,dark,usage)}
      else SpanComposePreview(id,dark,usage)};addView(v,params())}
   "video"->loadVideo(key)
  }
 }
 // The real file_selector and other ActivityAware plugins require a host
 // Activity, not merely a FlutterView connected to its renderer. Flutter 3.47
 // ActivityControlSurface + RN 0.88 ActivityEventListener forward results.
 private fun attachFlutterActivity(e:FlutterEngine){
   val host=reactContext.currentActivity ?: run{android.util.Log.e("SpanHost","Flutter activity unavailable");return}
   val lifecycle=(host as? LifecycleOwner)?.lifecycle ?: run{android.util.Log.e("SpanHost","Flutter activity lifecycle unavailable");return}
   e.activityControlSurface.attachToActivity(object:ExclusiveAppComponent<Activity>{
     override fun getAppComponent():Activity=host
     override fun detachFromFlutterEngine(){SpanFlutterActivityResultBridge.detach(this@SpanNativePreview);activityAttached=false;flutter?.detachFromFlutterEngine()}
   },lifecycle)
   activityAttached=true;SpanFlutterActivityResultBridge.attach(host,this);android.util.Log.i("SpanHost","Flutter ActivityControlSurface attached")
 }
 fun dispatchFlutterActivityResult(requestCode:Int,resultCode:Int,data:Intent?):Boolean {
   if(!activityAttached)return false
   val handled=engine?.activityControlSurface?.onActivityResult(requestCode,resultCode,data)?:false
   // No URI, filename, or user data in the native diagnostic.
   android.util.Log.i("SpanHost","Flutter activity result request="+requestCode+" result="+resultCode+" handled="+handled)
   return handled
 }
 override fun onActivityResult(activity:Activity,requestCode:Int,resultCode:Int,data:Intent?){
   // The real Android MainActivity owns request 222 exactly once. React may
   // independently forward other results for other ActivityAware plugins.
   if(requestCode!=SpanFlutterActivityResultBridge.FILE_SELECTOR_REQUEST&&activity===reactContext.currentActivity){
     dispatchFlutterActivityResult(requestCode,resultCode,data)
   }
 }
 override fun onNewIntent(intent:Intent){if(activityAttached)engine?.activityControlSurface?.onNewIntent(intent)}
 override fun onUserLeaveHint(activity:Activity){if(activityAttached&&activity===reactContext.currentActivity)engine?.activityControlSurface?.onUserLeaveHint()}
 private fun loadVideo(key:String){
   val id=componentId;val digest=sha256;val expected=bytes.toLong();val path=file
   if(path!="swiftui/"+id+".mp4" || !digest.matches(Regex("[a-f0-9]{64}")) || expected !in 1L..52428800L)return
   val status=TextView(reactContext).apply{text="Verifying native iOS recording…";gravity=android.view.Gravity.CENTER;setTextColor(if(theme=="dark")Color.WHITE else Color.DKGRAY)}
   addView(status,params())
   val cached=File(reactContext.cacheDir,"span-video-"+digest+".mp4")
   Thread{
     var success=false
     val tmp=File(reactContext.cacheDir,"span-video-"+digest+"-"+System.nanoTime()+".partial")
     try{
       fun valid(f:File):Boolean{
         if(!f.isFile||f.length()!=expected)return false
         val md=MessageDigest.getInstance("SHA-256")
         f.inputStream().use{input->val buffer=ByteArray(32768);while(true){val n=input.read(buffer);if(n<0)break;md.update(buffer,0,n)}}
         return md.digest().joinToString(""){b->"%02x".format(b.toInt() and 255)}==digest
       }
       if(!valid(cached)){
         try{reactContext.assets.open("span-native-videos/"+path).use{input->tmp.outputStream().use{input.copyTo(it)}}}catch(_:Exception){
           val conn=URL("https://span-ui-gallery.ritesh-shash-9553.chatgpt.site/native-videos/"+path).openConnection() as HttpsURLConnection
           try{
             conn.instanceFollowRedirects=false;conn.connectTimeout=8000;conn.readTimeout=10000
             if(conn.responseCode!=200)throw IllegalStateException("Recording unavailable")
             conn.inputStream.use{input->tmp.outputStream().use{output->val buffer=ByteArray(32768);var total=0L;while(true){val n=input.read(buffer);if(n<0)break;total+=n;if(total>expected)throw IllegalStateException("Recording length mismatch");output.write(buffer,0,n)}}}
           }finally{conn.disconnect()}
         }
         if(!valid(tmp))throw IllegalStateException("Recording integrity failed")
         if(!tmp.renameTo(cached)){tmp.copyTo(cached,overwrite=true)}
       }
       success=valid(cached)
     }catch(_:Exception){}finally{tmp.delete()}
     post{
       if(previousKey!=key||status.parent!==this)return@post
       if(!success){status.text="Recording unavailable or failed integrity verification. Source is still available.";return@post}
       removeView(status)
       val v=VideoView(reactContext);video=v;v.setVideoURI(Uri.fromFile(cached));val controller=MediaController(reactContext);controller.setAnchorView(v);v.setMediaController(controller);v.setOnPreparedListener{player->player.isLooping=true;v.start()};addView(v,params())
     }
   }.start()
 }
 
 private fun release(){SpanFlutterActivityResultBridge.detach(this);video?.stopPlayback();video=null;compose?.disposeComposition();compose=null;flutter?.detachFromFlutterEngine();flutter=null;if(activityAttached){engine?.activityControlSurface?.detachFromActivity();activityAttached=false};engine?.lifecycleChannel?.appIsDetached();engine?.destroy();engine=null;removeAllViews()}
 fun dispose(){release();reactContext.removeLifecycleEventListener(this);reactContext.removeActivityEventListener(this)}
 override fun onHostResume(){if(previousKey.isEmpty())update();engine?.lifecycleChannel?.appIsResumed()}
 override fun onHostPause(){engine?.lifecycleChannel?.appIsPaused();video?.pause()}
 override fun onHostDestroy(){previousKey="";release()}
}
@Composable private fun SpanComposePreview(id:String,dark:Boolean,usage:String){
 SpanTheme(dark){
  // Match the native catalog's full viewport scroll layout: keep the Android
  // ComposeView's gesture surface stable across expansion and collapse. Center
  // short examples *within* the viewport, rather than recentering an intrinsic
  // wrapped scroll child whose bounds move whenever an accordion changes size.
  BoxWithConstraints(Modifier.fillMaxSize()){
   val viewport=maxHeight
   Column(Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).heightIn(min=viewport).padding(18.dp),
    verticalArrangement=Arrangement.spacedBy(15.dp,Alignment.CenterVertically)){
    when {
     hasFocusedVariant(id,usage)->FocusedSpanExample(id,usage)
     id in glassComponentIds->GlassExample(id)
     id in advancedComponentIds->AdvancedExample(id)
     id in motionComponentIds->MotionTheme(dark){MotionExample(id.removePrefix("motion-"))}
     id in componentIds->ComponentExample(id)
    }
   }
  }
 }
}
