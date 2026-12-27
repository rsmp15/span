"""Genuine Android native source-control state captures, default full raster."""
import json,os,re,subprocess,time,xml.etree.ElementTree as ET
from capture_motion_v2 import ROOT,adb,capture,wait_state,bounds,center,screen,snapshot,digest
FIXTURE='beui-control-source-v1'
def support(xml):
    result={}
    for label in ['Option A','Option B','Unavailable','Enable notifications','Volume','Short','Longer tab']:
        try:result[label]=bounds(xml,label)
        except RuntimeError:pass
    for n in ET.fromstring(xml).iter('node'):
        if n.get('class')=='android.widget.SeekBar':
            b=list(map(int,re.findall(r'\d+',n.get('bounds',''))))
            if len(b)==4:result['actual slider track']=b
    return result
def finish(meta):
    clip=meta['clip'].removesuffix('.mp4')
    meta.update(referenceSourceCommit='2398ef944a08417486b57e2882cb7d887a8b1c3e',actualAnimationScales=animation_scales,
      relatedBoundsBeforePx=support((ROOT/(clip+'-before.xml')).read_text()),
      relatedBoundsAfterPx=support((ROOT/(clip+'-after.xml')).read_text()))
    (ROOT/(clip+'.json')).write_text(json.dumps(meta,indent=2));return meta
def tap_clip(component,transition,label,before,after):
    name=component+'-'+transition
    return finish(capture(name,label,'tap',0,[before],[after],'default',component_id=component,
        transition=transition,fixture=FIXTURE,source_commit=os.environ['GITHUB_SHA']))
def slide(transition,start_value,end_value):
    component='motion-range-slider';name=component+'-'+transition
    before_state='Slider state: '+str(start_value);after_state='Slider state: '+str(end_value)
    xml,_=wait_state([before_state])
    nodes=[n for n in ET.fromstring(xml).iter('node') if n.get('class')=='android.widget.SeekBar']
    if len(nodes)!=1:raise RuntimeError('Expected one actual native slider node')
    b=list(map(int,re.findall(r'\d+',nodes[0].get('bounds',''))))
    density=adb('shell','wm','density');scale=float(re.findall(r'density:\s*(\d+)',density)[-1])/160
    y=(b[1]+b[3])//2
    x=round(b[0]+10*scale+(b[2]-b[0]-20*scale)*start_value/100)
    x2=round(b[0]+10*scale+(b[2]-b[0]-20*scale)*end_value/100)
    remote='/sdcard/'+name+'.mp4';f=ROOT/(name+'.mp4')
    before=ROOT/(name+'-before.png');after=ROOT/(name+'-after.png')
    (ROOT/(name+'-before.xml')).write_text(xml);screen(before)
    adb('shell','rm','-f',remote)
    rec=subprocess.Popen(['adb','shell','screenrecord','--bit-rate','8000000','--time-limit','5',remote]);started=time.monotonic()
    try:
        time.sleep(1.2);dispatch=time.monotonic()-started
        adb('shell','input','swipe',x,y,x2,y,400);rec.wait(timeout=15)
        if rec.returncode:raise RuntimeError('Native slider recording failed')
    finally:
        if rec.poll() is None:rec.terminate();rec.wait(timeout=5)
    adb('pull',remote,f)
    actual,_=wait_state([after_state])
    (ROOT/(name+'-after.xml')).write_text(actual);screen(after)
    probe=json.loads(subprocess.check_output(['ffprobe','-v','error','-select_streams','v:0','-show_streams','-show_frames','-of','json',str(f)]))
    (ROOT/(name+'-ffprobe.json')).write_text(json.dumps(probe,indent=2));info=probe['streams'][0]
    if len(probe['frames'])<3:raise RuntimeError('Insufficient actual native raw samples')
    return finish({'clip':f.name,'sha256':digest(f),'sourceCommit':os.environ['GITHUB_SHA'],'sourceRun':os.environ['GITHUB_RUN_ID'],
      'fixture':FIXTURE,'componentId':component,'variant':'default','transition':transition,
      'theme':'light','reducedMotion':False,'platform':'android-emulator','density':density,'sdk':adb('shell','getprop','ro.build.version.sdk'),
      'captureProfile':'native-full','nativeDisplaySize':adb('shell','wm','size'),
      'gesture':'drag','gestureDurationMs':400,'gestureDispatchSecondsAfterHostRecordStart':dispatch,
      'gestureBoundsPx':b,'gestureStartPx':[x,y],'gestureEndPx':[x2,y],
      'geometryBasis':'actual native SeekBar bounds with pinned source 10dp thumb center and 20dp insets',
      'assertedBefore':before_state,'assertedAfter':after_state,'before':before.name,'after':after.name,'beforeSha256':digest(before),'afterSha256':digest(after),
      'widthPx':info['width'],'heightPx':info['height'],'rawFrames':len(probe['frames']),'avgFrameRate':info['avg_frame_rate'],'rFrameRate':info['r_frame_rate'],
      'captureMethod':'Original native Android screenrecord, no interpolated frames'})
def advance():
    r,_=wait_state(['Next control demo']);x,y=center(bounds(r,'Next control demo'));adb('shell','input','tap',x,y)
adb('shell','cmd','uimode','night','no')
known='com.google.android.apps.nexuslauncher'
if 'package:'+known in adb('shell','pm','list','packages',known).splitlines():adb('shell','am','force-stop',known)
animation_scales={k:adb('shell','settings','get','global',k) for k in ('animator_duration_scale','transition_animation_scale','window_animation_scale')}
if any(v!='null' and float(v)==0 for v in animation_scales.values()):raise RuntimeError('Actual animation scale disabled')
adb('shell','am','force-stop','com.example.span_example');adb('shell','input','keyevent','KEYCODE_WAKEUP');adb('shell','wm','dismiss-keyguard')
adb('shell','am','start','-W','-n','com.example.span_example/.MainActivity')
entries=[]
plan=[
 ('motion-radio',[lambda:tap_clip('motion-radio','select','Option B','Radio state: A','Radio state: B'),
    lambda:tap_clip('motion-radio','return','Option A','Radio state: B','Radio state: A')]),
 ('motion-switch',[lambda:tap_clip('motion-switch','enable','Enable notifications','Switch state: Off','Switch state: On'),
    lambda:tap_clip('motion-switch','disable','Enable notifications','Switch state: On','Switch state: Off')]),
 ('motion-range-slider',[lambda:slide('increase',25,75),lambda:slide('decrease',75,25)]),
 ('motion-tabs',[lambda:tap_clip('motion-tabs','select','Longer tab','Tabs state: Short','Tabs state: Longer tab'),
    lambda:tap_clip('motion-tabs','return','Short','Tabs state: Longer tab','Tabs state: Short')]),
]
try:
    for i,(component,actions) in enumerate(plan):
        wait_state([component],timeout=40)
        for action in actions:
            entries.append(action())
            (ROOT/'manifest.json').write_text(json.dumps({'fixture':FIXTURE,'videos':entries},indent=2))
        if i+1<len(plan):advance()
except Exception:
    try:(ROOT/'failure.xml').write_text(snapshot());screen(ROOT/'failure.png')
    except Exception:pass
    try:(ROOT/'failure-logcat.txt').write_text(adb('logcat','-d','-s','flutter:I','ActivityTaskManager:I'))
    except Exception:pass
    raise
