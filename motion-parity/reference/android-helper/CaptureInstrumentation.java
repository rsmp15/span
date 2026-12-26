package dev.span.nativecapture;

import android.app.Activity;
import android.app.Instrumentation;
import android.app.UiAutomation;
import android.graphics.Rect;
import android.graphics.Bitmap;
import android.media.MediaCodecInfo;
import android.media.MediaCodecList;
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
      } else if("hold".equals(action)||"tap".equals(action)||"drag".equals(action)||"vertical-drag".equals(action)) {
        performTouch(automation,result,action);
      } else if("codecs".equals(action)) {
        StringBuilder list=new StringBuilder();
        for(MediaCodecInfo codec:new MediaCodecList(MediaCodecList.ALL_CODECS).getCodecInfos()){
          if(!codec.isEncoder())continue;
          for(String type:codec.getSupportedTypes()){
            if("video/avc".equalsIgnoreCase(type)){
              if(list.length()>0)list.append(";");
              list.append(codec.getName()).append("|").append(codec.isSoftwareOnly()).append("|").append(codec.isHardwareAccelerated());
            }
          }
        }
        result.putString("span_avc_encoders",list.toString());
      } else if("scheduled".equals(action)) {
        scheduledGesture(automation,result);
      } else if("sample".equals(action)) {
        sampleGesture(automation,result);
      } else throw new IllegalArgumentException("Unsupported debug fixture action");
      finish(Activity.RESULT_OK,result);
    } catch(Exception error) {
      result.putString("span_capture_error",error.getClass().getSimpleName()+": "+error.getMessage());
      finish(Activity.RESULT_CANCELED,result);
    }
  }

  /** Arm actual SDK input before starting screenrecord. Host signals a file
   * in this disposable helper's private directory only after encoder startup.
   * Avoid am instrument startup latency inside the movie. Real MotionEvents
   * and native enqueue intervals remain unchanged and independently logged.
   */
  private void scheduledGesture(UiAutomation automation,Bundle result) throws Exception {
    String id=args.getString("gate","");
    if(!id.matches("[a-z0-9-]{1,80}"))throw new IllegalArgumentException("Invalid fixture gate name");
    String gesture=args.getString("gesture","tap");
    if(!gesture.matches("tap|hold|drag|vertical-drag"))throw new IllegalArgumentException("Invalid fixture gesture");
    File dir=new File(getTargetContext().getFilesDir(),"native-gates");
    if(!dir.exists()&&!dir.mkdirs())throw new IllegalStateException("Cannot create native gesture gate directory");
    File gate=new File(dir,id);
    if(gate.exists()&&!gate.delete())throw new IllegalStateException("Cannot clear prior native gate");
    long readyNs=SystemClock.elapsedRealtimeNanos();
    Bundle ready=new Bundle();
    ready.putString("span_ready",id);
    ready.putString("span_ready_elapsed_ns",Long.toString(readyNs));
    sendStatus(1,ready);
    long until=SystemClock.elapsedRealtime()+45000;
    while(!gate.exists()&&SystemClock.elapsedRealtime()<until)SystemClock.sleep(10);
    if(!gate.exists())throw new IllegalStateException("Actual gesture start gate not observed");
    long observedNs=SystemClock.elapsedRealtimeNanos();
    if(!gate.delete())throw new IllegalStateException("Cannot consume actual native gesture gate");
    performTouch(automation,result,gesture);
    result.putString("span_gate_ready_elapsed_ns",Long.toString(readyNs));
    result.putString("span_gate_observed_elapsed_ns",Long.toString(observedNs));
  }

  private void performTouch(UiAutomation automation, Bundle result, String gesture) throws Exception {
    float x=Float.parseFloat(args.getString("x")),y=Float.parseFloat(args.getString("y"));
    float x2=Float.parseFloat(args.getString("x2",Float.toString(x)));
    float y2=Float.parseFloat(args.getString("y2",Float.toString(y)));
    int duration=Integer.parseInt(args.getString("duration","0"));
    if(duration<0||duration>1000)throw new IllegalArgumentException("Fixture duration outside 0-1000ms");
    boolean async=Boolean.parseBoolean(args.getString("async","false"));
    int finalDwell=Integer.parseInt(args.getString("finalDwell","8"));
    int moveStep=Integer.parseInt(args.getString("moveStepMs","16"));
    int minHold=Integer.parseInt(args.getString("minimumFinalHoldMs","0"));
    if(moveStep<16||moveStep>100||minHold<0||minHold>500)throw new IllegalArgumentException("Invalid explicit move step/final hold");
    long lastMoveReturn=0;
    long down=SystemClock.uptimeMillis();
    long[] downDelivery=sendTouch(automation,down,MotionEvent.ACTION_DOWN,x,y,!async);
    int moves=0;
    if("drag".equals(gesture)||"vertical-drag".equals(gesture)) {
      if(duration<60)throw new IllegalArgumentException("Drag duration must exceed 60ms");
      if(finalDwell<8||finalDwell>=duration/2)throw new IllegalArgumentException("Invalid declared drag final dwell");
      int movement=duration-finalDwell;
      int count=Math.max(4,movement/moveStep);
      for(int i=1;i<=count;i++) {
        long target=down+Math.round(movement*(i/(float)count));
        long delay=target-SystemClock.uptimeMillis();
        if(delay>0)SystemClock.sleep(delay);
        float f=i/(float)count;
        sendTouch(automation,down,MotionEvent.ACTION_MOVE,x+(x2-x)*f,y+(y2-y)*f,!async);
        moves++;lastMoveReturn=SystemClock.uptimeMillis();
      }
      // Explicitly retain the final actual target for a declared dwell
      // inside the total gesture duration. Stationary MOVE events ensure
      // the recognizer can observe the actual final finger coordinate.
      for(int t=movement+moveStep;t<duration-8;t+=moveStep){
        long delay=down+t-SystemClock.uptimeMillis();if(delay>0)SystemClock.sleep(delay);
        sendTouch(automation,down,MotionEvent.ACTION_MOVE,x2,y2,!async);moves++;lastMoveReturn=SystemClock.uptimeMillis();
      }
    }
    long left=down+duration-SystemClock.uptimeMillis();
    if(left>0)SystemClock.sleep(left);
    // Separate declared diagnostic: hold at the genuine last delivered
    // coordinate for at least minHold *after* the last SDK return.
    if(moves>0&&minHold>0){long remaining=lastMoveReturn+minHold-SystemClock.uptimeMillis();if(remaining>0)SystemClock.sleep(remaining);}
    long up=SystemClock.uptimeMillis();
    long[] upDelivery=sendTouch(automation,down,MotionEvent.ACTION_UP,x2,y2,!async);
    if(async)SystemClock.sleep(120); // allow accepted input to reach actual app before instrumentation disconnect
    result.putString("span_touch_down_ms",Long.toString(down));
    result.putString("span_touch_up_ms",Long.toString(up));
    result.putString("span_touch_down_elapsed_ns",Long.toString(downDelivery[0]));
    result.putString("span_touch_down_delivery_end_elapsed_ns",Long.toString(downDelivery[1]));
    result.putString("span_touch_up_elapsed_ns",Long.toString(upDelivery[0]));
    result.putString("span_touch_up_delivery_end_elapsed_ns",Long.toString(upDelivery[1]));
    result.putString("span_touch_elapsed_ms",Long.toString(up-down));
    result.putString("span_touch_move_count",Integer.toString(moves));
    result.putString("span_input_dispatch_mode",async?"async-queue-acceptance":"sync-processing-return");
    result.putString("span_drag_final_dwell_ms",moves>0?Integer.toString(finalDwell):"0");
    result.putString("span_native_move_step_ms",moves>0?Integer.toString(moveStep):"0");
    result.putString("span_actual_final_hold_ms",moves>0?Long.toString(up-lastMoveReturn):"0");
  }

  private static long[] sendTouch(UiAutomation automation,long down,int action,float x,float y,boolean sync) throws Exception {
    MotionEvent event=MotionEvent.obtain(down,SystemClock.uptimeMillis(),action,x,y,0);
    event.setSource(InputDevice.SOURCE_TOUCHSCREEN);
    long sent=SystemClock.elapsedRealtimeNanos();
    boolean delivered=automation.injectInputEvent(event,sync);
    long completed=SystemClock.elapsedRealtimeNanos();
    event.recycle();
    if(!delivered)throw new IllegalStateException("Native MotionEvent rejected action "+action);
    return new long[]{sent,completed};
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
