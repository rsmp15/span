package dev.span.nativecapture;

import android.app.Activity;
import android.app.Instrumentation;
import android.app.UiAutomation;
import android.graphics.Rect;
import android.graphics.Bitmap;
import android.os.Bundle;
import android.os.SystemClock;
import android.util.Base64;
import android.util.Xml;
import android.view.InputDevice;
import android.view.MotionEvent;
import android.view.accessibility.AccessibilityNodeInfo;
import java.io.StringWriter;
import java.io.File;
import java.io.FileOutputStream;
import java.io.PrintWriter;
import java.util.concurrent.ArrayBlockingQueue;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicBoolean;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.concurrent.atomic.AtomicReference;
import org.xmlpull.v1.XmlSerializer;

/** Debug-only fixture instrumentation on a disposable Android CI emulator.
 * Reads the actual active accessibility window without the CLI's global
 * idle wait. Input mode delivers real Android MotionEvents, not UI mutation.
 */
public final class CaptureInstrumentation extends Instrumentation {
  private Bundle args;

  @Override public void onCreate(Bundle arguments) {
    super.onCreate(arguments);
    args=arguments==null ? new Bundle() : arguments;
    start();
  }

  @Override public void onStart() {
    Bundle result=new Bundle();
    try {
      UiAutomation automation=getUiAutomation();
      if(automation==null) throw new IllegalStateException("Actual UiAutomation connection unavailable");
      String action=args.getString("action","dump");
      if("dump".equals(action)) {
        AccessibilityNodeInfo root=null;
        for(int attempt=0;attempt<20;attempt++) {
          root=automation.getRootInActiveWindow();
          if(root!=null) break;
          SystemClock.sleep(100);
        }
        if(root==null) throw new IllegalStateException("No actual active accessibility window");
        XmlSerializer serializer=Xml.newSerializer();
        StringWriter output=new StringWriter();
        serializer.setOutput(output);
        serializer.startDocument("UTF-8",true);
        serializer.startTag(null,"hierarchy");
        writeNode(serializer,root,0);
        serializer.endTag(null,"hierarchy");
        serializer.endDocument();
        result.putString("span_xml_base64",Base64.encodeToString(output.toString().getBytes("UTF-8"),Base64.NO_WRAP));
      } else if("hold".equals(action)||"tap".equals(action)) {
        float x=Float.parseFloat(args.getString("x")),y=Float.parseFloat(args.getString("y"));
        int duration=Integer.parseInt(args.getString("duration","0"));
        if(duration<0||duration>1000) throw new IllegalArgumentException("Only fixture touch 0–1000ms allowed");
        long down=SystemClock.uptimeMillis();
        MotionEvent press=MotionEvent.obtain(down,down,MotionEvent.ACTION_DOWN,x,y,0);
        press.setSource(InputDevice.SOURCE_TOUCHSCREEN);
        boolean began=automation.injectInputEvent(press,true);
        press.recycle();
        if(!began)throw new IllegalStateException("Real native touch DOWN rejected");
        long remaining=down+duration-SystemClock.uptimeMillis();
        if(remaining>0)SystemClock.sleep(remaining);
        long up=SystemClock.uptimeMillis();
        MotionEvent release=MotionEvent.obtain(down,up,MotionEvent.ACTION_UP,x,y,0);
        release.setSource(InputDevice.SOURCE_TOUCHSCREEN);
        boolean ended=automation.injectInputEvent(release,true);
        release.recycle();
        if(!ended)throw new IllegalStateException("Real native touch UP rejected");
        result.putString("span_touch_down_ms",Long.toString(down));
        result.putString("span_touch_up_ms",Long.toString(up));
        result.putString("span_touch_elapsed_ms",Long.toString(up-down));
      } else if("sample".equals(action)) {
        sampleGesture(automation,result);
      } else if("drag".equals(action)) {
        performTouch(automation,result,"drag");
      } else throw new IllegalArgumentException("Unsupported debug fixture action");
      finish(Activity.RESULT_OK,result);
    } catch(Exception error) {
      result.putString("span_capture_error",error.getClass().getSimpleName()+": "+error.getMessage());
      finish(Activity.RESULT_CANCELED,result);
    }
  }

  private void performTouch(UiAutomation automation, Bundle result, String gesture) throws Exception {
    float x=Float.parseFloat(args.getString("x")),y=Float.parseFloat(args.getString("y"));
    float x2=Float.parseFloat(args.getString("x2",Float.toString(x)));
    float y2=Float.parseFloat(args.getString("y2",Float.toString(y)));
    int duration=Integer.parseInt(args.getString("duration","0"));
    if(duration<0||duration>1000)throw new IllegalArgumentException("Fixture duration outside 0-1000ms");
    long down=SystemClock.uptimeMillis(), downNs=SystemClock.elapsedRealtimeNanos();
    sendTouch(automation,down,MotionEvent.ACTION_DOWN,x,y);
    int moves=0;
    if("drag".equals(gesture)||"vertical-drag".equals(gesture)) {
      if(duration<60)throw new IllegalArgumentException("Drag duration must exceed 60ms");
      int count=Math.max(4,duration/16);
      for(int i=1;i<=count;i++) {
        long target=down+Math.round((duration-8)*(i/(float)count));
        long delay=target-SystemClock.uptimeMillis();
        if(delay>0)SystemClock.sleep(delay);
        float f=i/(float)count;
        sendTouch(automation,down,MotionEvent.ACTION_MOVE,x+(x2-x)*f,y+(y2-y)*f);
        moves++;
      }
    }
    long left=down+duration-SystemClock.uptimeMillis();
    if(left>0)SystemClock.sleep(left);
    long up=SystemClock.uptimeMillis(), upNs=SystemClock.elapsedRealtimeNanos();
    sendTouch(automation,down,MotionEvent.ACTION_UP,x2,y2);
    result.putString("span_touch_down_ms",Long.toString(down));
    result.putString("span_touch_up_ms",Long.toString(up));
    result.putString("span_touch_down_elapsed_ns",Long.toString(downNs));
    result.putString("span_touch_up_elapsed_ns",Long.toString(upNs));
    result.putString("span_touch_elapsed_ms",Long.toString(up-down));
    result.putString("span_touch_move_count",Integer.toString(moves));
  }

  private static void sendTouch(UiAutomation automation,long down,int action,float x,float y) throws Exception {
    MotionEvent event=MotionEvent.obtain(down,SystemClock.uptimeMillis(),action,x,y,0);
    event.setSource(InputDevice.SOURCE_TOUCHSCREEN);
    boolean delivered=automation.injectInputEvent(event,true);
    event.recycle();
    if(!delivered)throw new IllegalStateException("Native MotionEvent rejected action "+action);
  }

  private static final class Sample {
    final int index;final long start,end;final Bitmap bitmap;
    Sample(int i,long s,long e,Bitmap b){index=i;start=s;end=e;bitmap=b;}
  }

  /** Actual Android screenshots, separately timestamped around each native
   * UiAutomation call. No invented/interpolated frames, no MP4 re-encoding.
   * PNG writer is asynchronous; queue overflow is counted, not hidden.
   */
  private void sampleGesture(UiAutomation automation,Bundle result) throws Exception {
    String id=args.getString("id","");
    if(!id.matches("[a-z0-9-]{1,80}"))throw new IllegalArgumentException("Invalid fixture identifier");
    String gesture=args.getString("gesture","tap");
    if(!gesture.matches("tap|hold|drag|vertical-drag"))throw new IllegalArgumentException("Invalid fixture gesture");
    File dir=new File(getTargetContext().getFilesDir(),"native-samples/"+id);
    if(!dir.exists()&&!dir.mkdirs())throw new IllegalStateException("Cannot make sample output directory");
    File[] prior=dir.listFiles();
    if(prior!=null)for(File f:prior)if(!f.delete())throw new IllegalStateException("Cannot clear prior sample");
    ArrayBlockingQueue<Sample> queue=new ArrayBlockingQueue<>(4);
    AtomicBoolean running=new AtomicBoolean(true),finished=new AtomicBoolean(false);
    AtomicInteger next=new AtomicInteger(),saved=new AtomicInteger(),dropped=new AtomicInteger();
    AtomicReference<Exception> error=new AtomicReference<>();
    CountDownLatch first=new CountDownLatch(1);
    Thread writer=new Thread(()->{
      try(PrintWriter log=new PrintWriter(new File(dir,"samples.csv"),"UTF-8")) {
        log.println("index,startElapsedNs,endElapsedNs,filename,widthPx,heightPx");
        while(!finished.get()||!queue.isEmpty()) {
          Sample sample=queue.poll(100,TimeUnit.MILLISECONDS);
          if(sample==null)continue;
          String file=String.format(java.util.Locale.ROOT,"sample-%04d.png",sample.index);
          try(FileOutputStream out=new FileOutputStream(new File(dir,file))) {
            if(!sample.bitmap.compress(Bitmap.CompressFormat.PNG,100,out))throw new IllegalStateException("Raw screenshot PNG write failed");
          } finally {
            log.println(sample.index+","+sample.start+","+sample.end+","+file+","+sample.bitmap.getWidth()+","+sample.bitmap.getHeight());
            sample.bitmap.recycle();
          }
          saved.incrementAndGet();log.flush();
        }
      }catch(Exception e){error.compareAndSet(null,e);running.set(false);}
    },"native-png-writer");
    Thread sampler=new Thread(()->{
      try{
        while(running.get()&&next.get()<120) {
          long start=SystemClock.elapsedRealtimeNanos();
          Bitmap actual=automation.takeScreenshot();
          long end=SystemClock.elapsedRealtimeNanos();
          if(actual==null)throw new IllegalStateException("Actual UiAutomation screenshot unavailable");
          Sample sample=new Sample(next.getAndIncrement(),start,end,actual);
          if(!queue.offer(sample)){actual.recycle();dropped.incrementAndGet();}
          else first.countDown();
          // Capture no faster than one nominal 60Hz refresh; preserve actual
          // observed monotonic timestamps and do not fill missing intervals.
          long remain=16-(end-start)/1000000L;
          if(remain>0)SystemClock.sleep(remain);
        }
      }catch(Exception e){error.compareAndSet(null,e);running.set(false);first.countDown();}
      finally{finished.set(true);}
    },"actual-native-screenshot-sampler");
    writer.start();sampler.start();
    try {
      if(!first.await(3,TimeUnit.SECONDS))throw new IllegalStateException("No actual before screenshot");
      if(error.get()!=null)throw error.get();
      SystemClock.sleep(160);
      performTouch(automation,result,gesture);
      SystemClock.sleep(700);
    } finally {
      running.set(false);
      sampler.join(10000);
      finished.set(true);
      writer.join(15000);
    }
    if(sampler.isAlive()||writer.isAlive())throw new IllegalStateException("Actual screenshot sampler did not terminate");
    if(error.get()!=null)throw error.get();
    result.putString("span_sample_count",Integer.toString(saved.get()));
    result.putString("span_sample_attempts",Integer.toString(next.get()));
    result.putString("span_sample_dropped",Integer.toString(dropped.get()));
    result.putString("span_sample_dir","files/native-samples/"+id);
  }

  private static void attribute(XmlSerializer s,String name,CharSequence value) throws Exception {
    s.attribute(null,name,value==null?"":value.toString());
  }

  private static void writeNode(XmlSerializer s,AccessibilityNodeInfo node,int depth) throws Exception {
    if(node==null||depth>64)return;
    Rect b=new Rect();node.getBoundsInScreen(b);
    s.startTag(null,"node");
    attribute(s,"text",node.getText());attribute(s,"content-desc",node.getContentDescription());
    attribute(s,"class",node.getClassName());attribute(s,"package",node.getPackageName());
    attribute(s,"resource-id",node.getViewIdResourceName());
    attribute(s,"bounds","["+b.left+","+b.top+"]["+b.right+","+b.bottom+"]");
    attribute(s,"visible-to-user",Boolean.toString(node.isVisibleToUser()));
    attribute(s,"clickable",Boolean.toString(node.isClickable()));
    attribute(s,"checkable",Boolean.toString(node.isCheckable()));
    attribute(s,"checked",Boolean.toString(node.isChecked()));
    attribute(s,"selected",Boolean.toString(node.isSelected()));
    attribute(s,"enabled",Boolean.toString(node.isEnabled()));
    attribute(s,"focusable",Boolean.toString(node.isFocusable()));
    if(node.getRangeInfo()!=null) {
      attribute(s,"range-current",Float.toString(node.getRangeInfo().getCurrent()));
      attribute(s,"range-min",Float.toString(node.getRangeInfo().getMin()));
      attribute(s,"range-max",Float.toString(node.getRangeInfo().getMax()));
    }
    for(int i=0;i<node.getChildCount();i++) {
      AccessibilityNodeInfo child=node.getChild(i);
      if(child!=null)writeNode(s,child,depth+1);
    }
    s.endTag(null,"node");
  }
}
