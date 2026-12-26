"""Actual native route/press/radio video evidence; no fabricated behavior."""
import json,os,subprocess,time,hashlib,re,pathlib
os.environ.setdefault('SPAN_PARITY_OUT',os.environ.get('SPAN_POPUP_OUT','popup-evidence'))
from capture_motion_v2 import ROOT,adb,capture,wait_state,bounds,center,snapshot,screen,digest
FIXTURE='motion-popup-source-v1'
def simple(name,label,before,after,component,transition):
    return capture(name,label,'tap',0,[before],[after],'default',component_id=component,
                   transition=transition,fixture=FIXTURE,source_commit=os.environ['GITHUB_SHA'])
def vertical(name,delta_dp,after):
    xml,_=wait_state(['Dialog surface'])
    b=bounds(xml,'motion dialog panel');x,y=center(b)
    density=adb('shell','wm','density')
    scale=float(re.findall(r'density:\s*(\d+)',density)[-1])/160
    y2=round(y+delta_dp*scale)
    remote='/sdcard/'+name+'.mp4';local=ROOT/(name+'.mp4')
    before=ROOT/(name+'-before.png');screen(before)
    (ROOT/(name+'-before.xml')).write_text(xml)
    adb('shell','rm','-f',remote)
    rec=subprocess.Popen(['adb','shell','screenrecord','--bit-rate','18000000','--time-limit','5',remote])
    started=time.monotonic()
    time.sleep(1.2);dispatch=time.monotonic()-started;adb('shell','input','swipe',x,y,x,y2,350);rec.wait(timeout=15)
    if rec.returncode:raise RuntimeError('Native drag recording failed')
    adb('pull',remote,local)
    afterxml,actual=wait_state([after])
    (ROOT/(name+'-after.xml')).write_text(afterxml)
    final=ROOT/(name+'-after.png');screen(final)
    probe=json.loads(subprocess.check_output(['ffprobe','-v','error','-select_streams','v:0','-show_streams','-show_frames','-of','json',local]))
    (ROOT/(name+'-ffprobe.json')).write_text(json.dumps(probe,indent=2))
    info=probe['streams'][0]
    meta={'clip':local.name,'sha256':digest(local),'sourceCommit':os.environ['GITHUB_SHA'],
          'sourceRun':os.environ['GITHUB_RUN_ID'],'componentId':'dialog','variant':'default',
          'theme':'light','reducedMotion':False,'platform':'android-emulator','density':density,
          'sdk':adb('shell','getprop','ro.build.version.sdk'),'captureProfile':'native-full',
          'nativeDisplaySize':adb('shell','wm','size'),'referenceSourceCommit':'13a45304e1996711ab0dc15f700d24d2027a5b6a',
          'avgFrameRate':info['avg_frame_rate'],'rFrameRate':info['r_frame_rate'],'rawFrames':len(probe['frames']),
          'gestureDispatchSecondsAfterHostRecordStart':dispatch,'geometryBasis':'actual named dialog panel wrapper accessibility bounds',
          'transition':name,'fixture':FIXTURE,'gesture':'vertical-drag','gestureDurationMs':350,
          'gestureBoundsPx':b,'gestureStartPx':[x,y],'gestureEndPx':[x,y2],'widthPx':info['width'],'heightPx':info['height'],
          'assertedBefore':'Dialog surface','assertedAfter':actual,'before':before.name,'after':final.name,
          'beforeSha256':digest(before),'afterSha256':digest(final),
          'captureMethod':'original native Android screenrecord'}
    (ROOT/(name+'.json')).write_text(json.dumps(meta,indent=2));return meta
adb('shell','cmd','uimode','night','no')
known='com.google.android.apps.nexuslauncher'
if 'package:'+known in adb('shell','pm','list','packages',known).splitlines():adb('shell','am','force-stop',known)
adb('shell','am','force-stop','com.example.span_example')
adb('shell','input','keyevent','KEYCODE_WAKEUP');adb('shell','wm','dismiss-keyguard')
adb('shell','am','start','-W','-n','com.example.span_example/.MainActivity')
videos=[]
try:
    xml,_=wait_state(['Dialog state: Closed'],timeout=40)
    (ROOT/'startup.xml').write_text(xml);screen(ROOT/'startup.png')
    for action in [
        lambda:simple('dialog-open','Open dialog','Dialog state: Closed','Dialog surface','dialog','open'),
        lambda:vertical('dialog-short-return',20,'Dialog surface'),
        lambda:vertical('dialog-long-dismiss',120,'Dialog state: Closed'),
    ]:
        videos.append(action())
        (ROOT/'manifest.json').write_text(json.dumps({'fixture':FIXTURE,'videos':videos},indent=2))
except Exception:
    for name,fn in [('failure.xml',snapshot),('failure-logcat.txt',lambda:adb('logcat','-d','-s','flutter:I','ActivityTaskManager:I')),('failure-focus.txt',lambda:adb('shell','dumpsys','activity','activities'))]:
        try:(ROOT/name).write_text(fn())
        except Exception:pass
    try:screen(ROOT/'failure.png')
    except Exception:pass
    raise
