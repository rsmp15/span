"""Record four actual device gesture surfaces and observed before/after states."""
import hashlib,json,os,pathlib,re,subprocess,time,xml.etree.ElementTree as ET
ROOT=pathlib.Path(os.environ['SPAN_GESTURE_OUT']);ROOT.mkdir(parents=True,exist_ok=True)
def adb(*args):return subprocess.check_output(['adb',*map(str,args)],text=True,timeout=25).strip()
def snapshot():
    for _ in range(4):
        try:
            adb('shell','rm','-f','/sdcard/span-gesture.xml')
            adb('shell','uiautomator','dump','/sdcard/span-gesture.xml')
            raw=adb('shell','cat','/sdcard/span-gesture.xml');ET.fromstring(raw);return raw
        except (ET.ParseError,subprocess.CalledProcessError,subprocess.TimeoutExpired):time.sleep(.5)
    raise RuntimeError('No fresh actual native accessibility hierarchy')
def bounds(xml,label):
    for n in ET.fromstring(xml).iter('node'):
        if any(label in (field or '').splitlines() for field in (n.get('text'),n.get('content-desc'))):
            b=[int(v) for v in re.findall(r'\d+',n.get('bounds',''))]
            if len(b)==4 and b[2]>b[0] and b[3]>b[1]:return b
    return None
def require(label):
    for _ in range(12):
        try:
            xml=snapshot()
            b=bounds(xml,label)
            if b:return xml,b
        except (RuntimeError,ET.ParseError,subprocess.CalledProcessError,subprocess.TimeoutExpired):pass
        time.sleep(.5)
    raise RuntimeError('Actual visible semantic node missing: '+label)
def tap(label):
    _,b=require(label);adb('shell','input','tap',(b[0]+b[2])//2,(b[1]+b[3])//2)
def screen(name):
    f=ROOT/name;f.write_bytes(subprocess.check_output(['adb','exec-out','screencap','-p']))
    return {'file':name,'sha256':hashlib.sha256(f.read_bytes()).hexdigest()}
def related(xml,labels):
    return {label:b for label in labels if (b:=bounds(xml,label)) is not None}
def capture(component,label,result,kind):
    require('Ready')
    xml,b=require(label)
    (ROOT/(component+'-before.xml')).write_text(xml)
    related_labels=[label,'Ready',result,'Inspect data flow','Build component','Verify behavior','Drag item Inspect data flow','Drag item Build component','Drag item Verify behavior','Maya, card 1 of 5','Archive','Delete','Press to select this surface.']
    before_bounds=related(xml,related_labels)
    before_order=None
    if kind=='down':
        expected_before=['Inspect data flow','Build component','Verify behavior']
        actual_rows=[]
        for name in expected_before:
            rect=bounds(xml,'Drag item '+name)
            if not rect:raise RuntimeError('Actual initial row absent: '+name)
            actual_rows.append((rect[1],name))
        before_order=[name for _,name in sorted(actual_rows)]
        if before_order!=expected_before:raise RuntimeError('Actual initial order differs: '+str(before_order))
    before=screen(component+'-before.png')
    size=adb('shell','wm','size');w,h=map(int,re.findall(r'(\d+)x(\d+)',size)[-1])
    density=adb('shell','wm','density');scale=float(re.findall(r'density:\s*(\d+)',density)[-1])/160
    x,y=(b[0]+b[2])//2,(b[1]+b[3])//2
    x2,y2=x,y
    if kind=='right':x=max(40,int(w*.22));x2=int(w*.9)
    if kind=='left':x=min(w-40,int(w*.86));x2=int(w*.10)
    if kind=='down':
        # Native accessibility merges the handle label into the full-width row.
        # Upstream 44dp grip leads the row with 4dp inset; center=26dp.
        x=round(b[0]+26*scale);x2=x
        y2=y+min(380,int(h*.16))
    remote='/sdcard/'+component+'.mp4';f=ROOT/(component+'.mp4')
    adb('shell','rm','-f',remote)
    start=time.monotonic();rec=subprocess.Popen(['adb','shell','screenrecord','--bit-rate','8000000','--time-limit','10' if kind in ('left','right') else '6',remote])
    time.sleep(1.2);dispatch=time.monotonic()-start;gesture_start=time.monotonic()
    if kind=='tap':adb('shell','input','tap',x,y)
    elif kind=='down':
        # Hold the actual leading grip, then move the native pointer. The
        # source handle pan uses 4dp slop; the row long-press is 220ms.
        # This profile intentionally matches the reference held-grip drag.
        adb('shell','input','motionevent','DOWN',x,y)
        time.sleep(.45)
        for step in range(1,9):
            adb('shell','input','motionevent','MOVE',x,round(y+(y2-y)*step/8))
            time.sleep(.06)
        adb('shell','input','motionevent','UP',x,y2)
    else:
        adb('shell','input','motionevent','DOWN',x,y)
        time.sleep(.05)
        for step in range(1,13):
            adb('shell','input','motionevent','MOVE',round(x+(x2-x)*step/12),y)
            time.sleep(.035)
        time.sleep(.15)
        adb('shell','input','motionevent','UP',x2,y2)
    host_elapsed=(time.monotonic()-gesture_start)*1000
    if rec.poll() is not None:raise RuntimeError('Original native recorder ended before actual input completed')
    rec.wait(timeout=15)
    if rec.returncode:raise RuntimeError('screenrecord failed '+component)
    adb('pull',remote,f)
    try: xml,_=require(result)
    except RuntimeError:
        (ROOT/(component+'-failed.xml')).write_text(snapshot())
        raise
    (ROOT/(component+'-after.xml')).write_text(xml)
    after=screen(component+'-after.png');after_bounds=related(xml,related_labels)
    actual_order=None
    if component=='motion-swipe-deck' and not bounds(xml,'Kai, card 2 of 5'):raise RuntimeError('Actual next card not visible')
    if component=='motion-swipeable-list' and bounds(xml,'Inspect data flow'):raise RuntimeError('Actual original row remains')
    if component=='motion-sortable-stack':
        expected=['Build component','Verify behavior','Inspect data flow']
        rows=[]
        for name in expected:
            rect=bounds(xml,'Drag item '+name)
            if not rect:raise RuntimeError('Actual reordered row absent: '+name)
            rows.append((rect[1],name))
        actual_order=[name for _,name in sorted(rows)]
        if actual_order!=expected:
            raise RuntimeError('Actual dragged order did not place first item last: '+str(rows))
    probe=json.loads(subprocess.check_output(['ffprobe','-v','error','-select_streams','v:0','-show_streams','-show_frames','-of','json',str(f)]))
    (ROOT/(component+'-ffprobe.json')).write_text(json.dumps(probe,indent=2));meta=probe['streams'][0]
    if len(probe['frames'])<3:raise RuntimeError('Insufficient actual native samples '+component)
    transition={'motion-swipe-deck':'swipe-right','motion-swipeable-list':'full-swipe-delete','motion-sortable-stack':'reorder','motion-card':'select'}[component]
    nominal_ms={'right':500,'left':500,'down':930,'tap':0}[kind]
    record={'id':component,'componentId':component,'variant':'default','fixture':'beui-gesture-reference-v1','transition':transition,
            'sourceCommit':os.environ['GITHUB_SHA'],'sourceRun':os.environ['GITHUB_RUN_ID'],
            'referenceSourceCommit':'2398ef944a08417486b57e2882cb7d887a8b1c3e',
            'platform':'android-emulator','density':density,'sdk':adb('shell','getprop','ro.build.version.sdk'),
            'theme':'light','reducedMotion':False,'actualAnimationScales':animation_scales,'captureProfile':'native-full',
            'rawFrames':len(probe['frames']),'avgFrameRate':meta['avg_frame_rate'],'rFrameRate':meta['r_frame_rate'],
            'relatedBoundsBeforePx':before_bounds,'relatedBoundsAfterPx':after_bounds,'gestureDispatchSecondsAfterHostRecordStart':dispatch,
            'actualInitialRowOrder':before_order,'actualFinalRowOrder':actual_order,
            'gesture':kind,'gestureDurationMs':round(host_elapsed) if kind in ('left','right') else nominal_ms,
            'gestureNominalDurationMs':nominal_ms,'gestureProfile':'stepwise-12-move-final150ms' if kind in ('left','right') else 'original',
            'gestureHostCommandElapsedMs':host_elapsed,
            'gestureDurationBasis':'Actual host elapsed for horizontal stepwise commands, not native delivery; sort/tap nominal',
            'gestureInputMethod':'actual adb DOWN+12 MOVE+150ms final dwell+UP, host duration not native delivery clock' if kind in ('left','right') else 'actual adb input tap or DOWN+8 MOVE+UP source sequence, host timing nominal',
            'gestureBoundsPx':b,'startPx':[x,y],'endPx':[x2,y2],'gestureStartPx':[x,y],'gestureEndPx':[x2,y2],
            'assertedBefore':'Ready','assertedAfter':result,
            'assertedBeforeOrder':before_order,
            'assertedAfterOrder':expected if kind=='down' else None,
            'video':f.name,'clip':f.name,'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'widthPx':meta['width'],'heightPx':meta['height'],
            'before':before,'after':after,'captureMethod':'original native Android screenrecord, no normalized frames'}
    (ROOT/(component+'.json')).write_text(json.dumps(dict(record,before=before['file'],after=after['file'],beforeSha256=before['sha256'],afterSha256=after['sha256']),indent=2))
    return record
adb('shell','input','keyevent','KEYCODE_WAKEUP')
adb('shell','wm','dismiss-keyguard')
adb('shell','cmd','uimode','night','no')
known='com.google.android.apps.nexuslauncher'
if 'package:'+known in adb('shell','pm','list','packages',known).splitlines():adb('shell','am','force-stop',known)
animation_scales={key:adb('shell','settings','get','global',key) for key in ('animator_duration_scale','transition_animation_scale','window_animation_scale')}
if any(v!='null' and float(v)==0 for v in animation_scales.values()):raise RuntimeError('Actual demo animations disabled')
adb('shell','am','force-stop','com.example.span_example')
print('Actual native launch:',adb('shell','am','start','-W','-f','0x10008000','-n','com.example.span_example/.MainActivity'),flush=True)
try:require('motion-swipe-deck')
except Exception:
    (ROOT/'startup-focus.txt').write_text(adb('shell','dumpsys','activity','activities'))
    (ROOT/'startup-logcat.txt').write_text(adb('logcat','-d','-s','flutter:I','ActivityTaskManager:I'))
    try:(ROOT/'startup-failed.xml').write_text(snapshot())
    except Exception:pass
    screen('startup-failed.png');raise
# Actual native route navigation, not state mutation, reaches the two
# source-backed geometry corrections without re-recording deck/list.
tap('Next gesture demo');require('motion-swipeable-list')
tap('Next gesture demo');require('motion-sortable-stack')
plan=[
 ('motion-sortable-stack','Drag item Inspect data flow','Reordered','down'),
 ('motion-card','Press to select this surface.','Selected','tap'),
]
entries=[]
for i,case in enumerate(plan):
    require(case[0])
    entries.append(capture(*case))
    (ROOT/'manifest.json').write_text(json.dumps(entries,indent=2))
    if i+1<len(plan):tap('Next gesture demo')
(ROOT/'manifest.json').write_text(json.dumps(entries,indent=2))
print('Actual recorded gesture surfaces:',len(entries))
