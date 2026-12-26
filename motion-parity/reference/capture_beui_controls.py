"""Actual pinned MIT native control source recordings at matched full raster."""
import hashlib,json,os,pathlib,re,subprocess,time,xml.etree.ElementTree as ET
import capture_v2 as b
ROOT=b.ROOT
FIXTURE='beui-control-source-v1'
def digest(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def node(xml,label):
    candidates=[]
    for n in b.get_nodes(xml):
        if label in (n.get('text'),n.get('content-desc')):return n
        if (n.get('content-desc') or '').startswith(label+','):candidates.append(n)
    return candidates[0] if len(candidates)==1 else None
def box(n):
    if n is None:raise RuntimeError('Actual native control node missing')
    v=list(map(int,re.findall(r'\d+',n.get('bounds',''))))
    if len(v)!=4 or v[2]<=v[0] or v[3]<=v[1]:raise RuntimeError('Invalid actual native bounds')
    return v
def slider_node(xml):
    arr=[n for n in b.get_nodes(xml) if n.get('class')=='android.widget.SeekBar']
    if len(arr)==1:return arr[0]
    v=node(xml,'Volume')
    if v is not None and v.get('range-current') is not None:return v
    raise RuntimeError('Unique actual native adjustable slider node missing')
def support(xml):
    result={}
    for l in ('Option A','Option B','Unavailable','Enable notifications','Short','Longer tab'):
        n=node(xml,l)
        if n is not None:result[l]=box(n)
    try:result['actual slider track']=box(slider_node(xml))
    except RuntimeError:pass
    return result
def capture(component,transition,label,before_state,after_state,drag=False,start_value=None,end_value=None):
    name=component+'-'+transition;xml,_=b.wait_state([before_state])
    bounds=box(slider_node(xml) if drag else node(xml,label));x,y=b.center(bounds);x2=x
    density=b.adb('shell','wm','density');d=float(re.findall(r'density:\s*(\d+)',density)[-1])/160
    if drag:
        # Exact source range mapping uses 10dp thumb-center inset and 20dp
        # total travel inset on the actual visible track.
        x=round(bounds[0]+10*d+(bounds[2]-bounds[0]-20*d)*start_value/100)
        x2=round(bounds[0]+10*d+(bounds[2]-bounds[0]-20*d)*end_value/100)
    before=ROOT/(name+'-before.png');after=ROOT/(name+'-after.png')
    (ROOT/(name+'-before.xml')).write_text(xml);b.screen(before)
    remote='/sdcard/'+name+'.mp4';movie=ROOT/(name+'.mp4')
    b.adb('shell','rm','-f',remote);started=time.monotonic()
    rec=subprocess.Popen(['adb','shell','screenrecord','--bit-rate','8000000','--time-limit','5',remote])
    try:
        time.sleep(1.2);dispatch=time.monotonic()-started
        if rec.poll() is not None:raise RuntimeError('Native recorder exited before actual input')
        t0=time.monotonic()
        if drag:b.adb('shell','input','swipe',x,y,x2,y,400)
        else:b.adb('shell','input','tap',x,y)
        host_elapsed=(time.monotonic()-t0)*1000
        rec.wait(timeout=15)
        if rec.returncode:raise RuntimeError('Native recording failed')
    finally:
        if rec.poll() is None:rec.terminate();rec.wait(timeout=5)
    b.adb('pull',remote,movie)
    actual,_=b.wait_state([after_state])
    (ROOT/(name+'-after.xml')).write_text(actual);b.screen(after)
    ff=json.loads(subprocess.check_output(['ffprobe','-v','error','-select_streams','v:0','-show_streams','-show_frames','-of','json',movie]))
    (ROOT/(name+'-ffprobe.json')).write_text(json.dumps(ff,indent=2));stream=ff['streams'][0]
    pts=[float(f['best_effort_timestamp_time']) for f in ff['frames']]
    if len(pts)<3 or any(a>c for a,c in zip(pts,pts[1:])):raise RuntimeError('Insufficient actual original native samples')
    m={'clip':movie.name,'sha256':digest(movie),'sourceRun':os.environ['GITHUB_RUN_ID'],'sourceCommit':'2398ef944a08417486b57e2882cb7d887a8b1c3e',
       'captureHarnessCommit':os.environ['GITHUB_SHA'],'fixture':FIXTURE,'componentId':component,'variant':'default','transition':transition,
       'theme':'light','reducedMotion':False,'actualAnimationScales':animation_scales,'platform':'android-emulator','density':density,'sdk':b.adb('shell','getprop','ro.build.version.sdk'),
       'captureProfile':'native-full','gesture':'drag' if drag else 'tap','gestureDurationMs':400 if drag else 0,
       'gestureInputMethod':'actual ADB input swipe/tap; nominal duration, host command elapsed not guest processing clock',
       'gestureHostElapsedMs':host_elapsed,'gestureDispatchSecondsAfterHostRecordStart':dispatch,'gestureBoundsPx':bounds,
       'gestureStartPx':[x,y],'gestureEndPx':[x2,y],
       'geometryBasis':'actual native adjustable track and pinned 10dp thumb-center/20dp inset' if drag else 'actual native target bounds',
       'relatedBoundsBeforePx':support(xml),'relatedBoundsAfterPx':support(actual),
       'assertedBefore':before_state,'assertedAfter':after_state,'before':before.name,'after':after.name,'beforeSha256':digest(before),'afterSha256':digest(after),
       'widthPx':stream['width'],'heightPx':stream['height'],'nativeDisplaySize':b.adb('shell','wm','size'),
       'rawFrames':len(pts),'avgFrameRate':stream['avg_frame_rate'],'rFrameRate':stream['r_frame_rate'],
       'captureMethod':'Original native Android screenrecord VFR; no held, interpolated or normalized frames'}
    (ROOT/(name+'.json')).write_text(json.dumps(m,indent=2));print(name,after_state,'actual PTS',len(pts),flush=True);return m
def main():
    global animation_scales
    b.adb('shell','input','keyevent','KEYCODE_WAKEUP');b.adb('shell','wm','dismiss-keyguard')
    b.adb('shell','settings','put','global','stay_on_while_plugged_in','7')
    if 'package:com.google.android.apps.nexuslauncher' in b.adb('shell','pm','list','packages','com.google.android.apps.nexuslauncher'):
        b.adb('shell','am','force-stop','com.google.android.apps.nexuslauncher')
    b.adb('shell','cmd','uimode','night','no')
    animation_scales={k:b.adb('shell','settings','get','global',k) for k in ('animator_duration_scale','transition_animation_scale','window_animation_scale')}
    if any(v!='null' and float(v)==0 for v in animation_scales.values()):raise RuntimeError('Actual animation scale disabled')
    print('Native launch:',b.adb('shell','am','start','-W','-n','dev.span.motionref/.MainActivity'),flush=True)
    plan=[('motion-radio',[('select','Option B','Radio state: A','Radio state: B'),('return','Option A','Radio state: B','Radio state: A')]),
          ('motion-switch',[('enable','Enable notifications','Switch state: Off','Switch state: On'),('disable','Enable notifications','Switch state: On','Switch state: Off')]),
          ('motion-range-slider',[('increase','Volume','Slider state: 25','Slider state: 75',True,25,75),('decrease','Volume','Slider state: 75','Slider state: 25',True,75,25)]),
          ('motion-tabs',[('select','Longer tab','Tabs state: Short','Tabs state: Longer tab'),('return','Short','Tabs state: Longer tab','Tabs state: Short')])]
    records=[];missing=[]
    for i,(family,cases) in enumerate(plan):
        b.wait_state([family],timeout=40)
        for case in cases:
            try:records.append(capture(family,*case))
            except (RuntimeError,subprocess.SubprocessError,ET.ParseError) as err:
                missing.append({'id':family+'-'+case[0],'error':str(err)[:500]})
                for suffix in ('state.xml','screen.png'):
                    f=ROOT/('failure-'+suffix)
                    if f.is_file():f.rename(ROOT/(family+'-'+case[0]+'-failed-'+suffix))
            (ROOT/'manifest.json').write_text(json.dumps({'fixture':FIXTURE,'videos':records,'missing':missing},indent=2))
        if i+1<len(plan):
            xml,_=b.wait_state(['Next control demo']);x,y=b.center(box(node(xml,'Next control demo')));b.adb('shell','input','tap',x,y)
    if missing or len(records)!=8:raise RuntimeError('Actual source control cases incomplete '+str(missing))
if __name__=='__main__':main()
