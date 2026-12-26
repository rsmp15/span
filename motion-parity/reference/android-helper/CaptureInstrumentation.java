package dev.span.nativecapture;

import android.app.Activity;
import android.app.Instrumentation;
import android.app.UiAutomation;
import android.graphics.Rect;
import android.os.Bundle;
import android.os.SystemClock;
import android.util.Base64;
import android.util.Xml;
import android.view.InputDevice;
import android.view.MotionEvent;
import android.view.accessibility.AccessibilityNodeInfo;
import java.io.StringWriter;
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
      } else throw new IllegalArgumentException("Unsupported debug fixture action");
      finish(Activity.RESULT_OK,result);
    } catch(Exception error) {
      result.putString("span_capture_error",error.getClass().getSimpleName()+": "+error.getMessage());
      finish(Activity.RESULT_CANCELED,result);
    }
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
