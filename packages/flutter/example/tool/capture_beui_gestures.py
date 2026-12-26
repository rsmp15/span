"""Record four actual device gesture surfaces and observed before/after states."""
import hashlib,json,os,pathlib,re,subprocess,time,xml.etree.ElementTree as ET
ROOT=pathlib.Path(os.environ['SPAN_GESTURE_OUT']);ROOT.mkdir(parents=True,exist_ok=True)
def adb(*args):return subprocess.check_output(['adb',*map(str,args)],text=True).strip()
def snapshot():
    for _ in range(4):
        try:
            adb('shell','rm','-f','/sdcard/span-gesture.xml')
            adb('shell','uiautomator','dump','/sdcard/span-gesture.xml')
            raw=adb('shell','cat','/sdcard/span-gesture.xml');ET.fromstring(raw);return raw
        except (ET.ParseError,subprocess.CalledProcessError):time.sleep(.5)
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
        except (RuntimeError,ET.ParseError,subprocess.CalledProcessError):pass
        time.sleep(.5)
    raise RuntimeError('Actual visible semantic node missing: '+label)
def tap(label):
    _,b=require(label);adb('shell','input','tap',(b[0]+b[2])//2,(b[1]+b[3])//2)
def screen(name):
    f=ROOT/name;f.write_bytes(subprocess.check_output(['adb','exec-out','screencap','-p']))
    return {'file':name,'sha256':hashlib.sha256(f.read_bytes()).hexdigest()}
def capture(component,label,result,kind):
    require('Ready')
    xml,b=require(label)
    (ROOT/(component+'-before.xml')).write_text(xml)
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
    x,y=(b[0]+b[2])//2,(b[1]+b[3])//2
    x2,y2=x,y
    if kind=='right':x=max(40,int(w*.22));x2=int(w*.9)
    if kind=='left':x=min(w-40,int(w*.86));x2=int(w*.10)
    if kind=='down':
        # Native accessibility merges the handle label into the full-width row.
        # Upstream 44dp grip leads the row with 4dp inset; center=26dp.
        x=round(b[0]+26*w/(1080/2.625));x2=x
        y2=y+min(460,int(h*.192))
    remote='/sdcard/'+component+'.mp4';f=ROOT/(component+'.mp4')
    adb('shell','rm','-f',remote)
    rec=subprocess.Popen(['adb','shell','screenrecord','--bit-rate','8000000','--time-limit','6',remote])
    time.sleep(1.2)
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
    else:adb('shell','input','swipe',x,y,x2,y2,500)
    rec.wait(timeout=15)
    if rec.returncode:raise RuntimeError('screenrecord failed '+component)
    adb('pull',remote,f)
    after=screen(component+'-after.png')
    try: xml,_=require(result)
    except RuntimeError:
        (ROOT/(component+'-failed.xml')).write_text(snapshot())
        raise
    (ROOT/(component+'-after.xml')).write_text(xml)
    if component=='motion-sortable-stack':
        expected=['Build component','Verify behavior','Inspect data flow']
        rows=[]
        for name in expected:
            rect=bounds(xml,'Drag item '+name)
            if not rect:raise RuntimeError('Actual reordered row absent: '+name)
            rows.append((rect[1],name))
        if [name for _,name in sorted(rows)]!=expected:
            raise RuntimeError('Actual dragged order did not place first item last: '+str(rows))
    meta=json.loads(subprocess.check_output(['ffprobe','-v','error','-show_streams','-of','json',str(f)]))['streams'][0]
    transition={'motion-swipe-deck':'swipe-right','motion-swipeable-list':'full-swipe-delete','motion-sortable-stack':'reorder','motion-card':'select'}[component]
    nominal_ms={'right':500,'left':500,'down':930,'tap':0}[kind]
    return {'id':component,'componentId':component,'variant':'default','fixture':'beui-gesture-reference-v1','transition':transition,
            'sourceCommit':os.environ['GITHUB_SHA'],'sourceRun':os.environ['GITHUB_RUN_ID'],
            'referenceSourceCommit':'2398ef944a08417486b57e2882cb7d887a8b1c3e',
            'platform':'android-emulator','density':adb('shell','wm','density'),
            'gesture':kind,'gestureDurationMs':nominal_ms,'gestureDurationBasis':'Nominal ADB duration or 450ms hold + 8 scheduled 60ms moves; native delivery overhead not measured',
            'gestureMethod':'ADB motionevent actual DOWN/MOVE/UP' if kind=='down' else 'ADB input actual tap/swipe',
            'gestureBoundsPx':b,'startPx':[x,y],'endPx':[x2,y2],'gestureStartPx':[x,y],'gestureEndPx':[x2,y2],
            'assertedBefore':'Ready','assertedAfter':result,
            'assertedBeforeOrder':before_order,
            'assertedAfterOrder':expected if kind=='down' else None,
            'video':f.name,'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'widthPx':meta['width'],'heightPx':meta['height'],
            'before':before,'after':after,'captureMethod':'original native Android screenrecord, no normalized frames'}
adb('shell','input','keyevent','KEYCODE_WAKEUP')
adb('shell','wm','dismiss-keyguard')
adb('shell','cmd','uimode','night','no')
adb('shell','am','force-stop','com.example.span_example')
print('Actual native launch:',adb('shell','am','start','-W','-f','0x10008000','-n','com.example.span_example/.MainActivity'),flush=True)
try:require('motion-swipe-deck')
except Exception:
    (ROOT/'startup-focus.txt').write_text(adb('shell','dumpsys','activity','activities'))
    (ROOT/'startup-logcat.txt').write_text(adb('logcat','-d','-s','flutter:I','ActivityTaskManager:I'))
    try:(ROOT/'startup-failed.xml').write_text(snapshot())
    except Exception:pass
    screen('startup-failed.png');raise
plan=[
 ('motion-swipe-deck','Maya, card 1 of 5','Liked Maya','right'),
 ('motion-swipeable-list','Inspect data flow','Delete Inspect data flow','left'),
 ('motion-sortable-stack','Drag item Inspect data flow','Reordered','down'),
 ('motion-card','Press to select this surface.','Selected','tap'),
]
entries=[]
for i,case in enumerate(plan):
    require(case[0])
    entries.append(capture(*case))
    if i+1<len(plan):tap('Next gesture demo')
(ROOT/'manifest.json').write_text(json.dumps(entries,indent=2))
print('Actual recorded gesture surfaces:',len(entries))
