"""Actual pinned HeroUI Toast stack source capture, original native MP4."""
import hashlib,json,os,pathlib,re,subprocess,time,xml.etree.ElementTree as ET
import capture_v2 as base
ROOT=base.ROOT
def digest(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def node(xml,label):
    nodes=base.get_nodes(xml)
    # Prefer actual displayed title Text over an aggregated container label.
    first=next((n for n in nodes if n.get('text')==label),None)
    return first if first is not None else next((n for n in nodes if n.get('content-desc')==label),None)
def bounds(xml,label):
    n=node(xml,label)
    if n is None:raise RuntimeError('Actual Toast target unavailable '+label)
    b=list(map(int,re.findall(r'\d+',n.get('bounds',''))))
    if len(b)!=4 or b[2]<=b[0] or b[3]<=b[1]:raise RuntimeError('Invalid actual Toast target bounds')
    return b
def wait(labels,timeout=18):
    until=time.monotonic()+timeout;xml=''
    while time.monotonic()<until:
        try:
            xml=base.snapshot()
            if all(node(xml,l) is not None for l in labels):return xml
        except (RuntimeError,subprocess.SubprocessError,ET.ParseError):pass
        time.sleep(.3)
    (ROOT/'failure-state.xml').write_text(xml);base.screen(ROOT/'failure-screen.png')
    raise RuntimeError('Actual native Toast state missing '+str(labels))
def support(xml):
    result={}
    for l in ['First notification','Second notification','Third notification','Timed notification','Saved for later',
        'Dismiss first','Dismiss second','Dismiss third','Dismiss timed','Show first toast','Show second toast','Show third toast','Show timed toast']:
        if node(xml,l) is not None:result[l]=bounds(xml,l)
    return result
def capture(case):
    name,label,before_state,after_state,front_before,front_after,gesture,travel,timed=case
    before_labels=[before_state]+([front_before] if front_before else [])
    after_labels=[after_state]+([front_after] if front_after else [])
    xml=wait(before_labels);b=bounds(xml,label);x,y=base.center(b)
    density_info=base.adb('shell','wm','density');density=float(re.findall(r'density:\s*(\d+)',density_info)[-1])/160
    x2,y2=x,y
    if gesture=='vertical-drag':
        y2=round(y-travel*density)
        if y2<0:raise RuntimeError('Actual planned Toast gesture exits screen; no input performed')
    before=ROOT/(name+'-before.png');after=ROOT/(name+'-after.png')
    (ROOT/(name+'-before.xml')).write_text(xml);base.screen(before)
    remote='/sdcard/'+name+'.mp4';movie=ROOT/(name+'.mp4')
    base.adb('shell','rm','-f',remote);started=time.monotonic()
    rec=subprocess.Popen(['adb','shell','screenrecord','--bit-rate','18000000','--time-limit','8' if timed else '6',remote])
    time.sleep(1.2);dispatch=time.monotonic()-started
    if gesture=='vertical-drag':base.adb('shell','input','swipe',x,y,x2,y2,350)
    else:base.adb('shell','input','tap',x,y)
    timed_visible=False;timed_meta=None
    if timed:
        # Actual front Timed source toast must be seen before timer hides it.
        try:
            visible=wait(['Timed notification','Toast stack: Timed'],timeout=5)
            (ROOT/(name+'-timed-visible.xml')).write_text(visible)
            png=ROOT/(name+'-timed-visible.png');base.screen(png)
            timed_visible=True;timed_meta={'file':png.name,'sha256':digest(png)}
        except RuntimeError:pass
    rec.wait(timeout=17)
    if rec.returncode:raise RuntimeError('Actual screenrecord failed '+name)
    base.adb('pull',remote,movie)
    final_xml=wait(after_labels)
    if timed:
        event=next((n.get('content-desc') or '' for n in base.get_nodes(final_xml) if (n.get('content-desc') or '').startswith('Toast events: ')),'')
        if 'Shown Timed' not in event or 'Hidden Timed' not in event:
            raise RuntimeError('Actual timed source onShow/onHide callbacks not observed')
    (ROOT/(name+'-after.xml')).write_text(final_xml);base.screen(after)
    ff=json.loads(subprocess.check_output(['ffprobe','-v','error','-select_streams','v:0','-show_streams','-show_frames','-of','json',movie]))
    (ROOT/(name+'-ffprobe.json')).write_text(json.dumps(ff,indent=2))
    stream=ff['streams'][0];pts=[float(f['best_effort_timestamp_time']) for f in ff['frames']]
    if len(pts)<3 or any(b<a for a,b in zip(pts,pts[1:])):raise RuntimeError('Missing actual native Toast recording PTS')
    data={'clip':movie.name,'sha256':digest(movie),'componentId':'toast','variant':'default','fixture':'motion-toast-source-v1',
       'theme':'light','reducedMotion':False,'gesture':gesture,'transition':name.removeprefix('toast-'),
       'gestureDurationMs':350 if gesture=='vertical-drag' else 0,'gestureTravelLogicalDp':travel,
       'placement':'top','toastDurationMode':'default4000' if timed else 'persistent-source-option',
       'gestureInputMethod':'Actual native adb tap or swipe; host dispatch approximate, no native input clock claim',
       'gestureDispatchSecondsAfterHostRecordStart':dispatch,'gestureBoundsPx':b,'gestureStartPx':[x,y],'gestureEndPx':[x2,y2],
       'relatedBoundsBeforePx':support(xml),'relatedBoundsAfterPx':support(final_xml),
       'assertedBefore':before_state,'assertedAfter':after_state,'actualFrontBefore':front_before,'actualFrontAfter':front_after,
       'timedVisibleNativeLabelObserved':timed_visible if timed else None,'timedVisibleScreenshot':timed_meta,
       'widthPx':stream['width'],'heightPx':stream['height'],'avgFrameRate':stream['avg_frame_rate'],'rFrameRate':stream['r_frame_rate'],
       'captureProfile':'native-full','rawFrames':len(pts),'platform':'android-emulator','density':density_info,'sdk':base.adb('shell','getprop','ro.build.version.sdk'),
       'sourceCommit':os.environ['GITHUB_SHA'],'captureHarnessCommit':os.environ['GITHUB_SHA'],'apkSourceRun':os.environ.get('SPAN_APK_SOURCE_RUN'),'sourceRun':os.environ['GITHUB_RUN_ID'],
       'before':before.name,'after':after.name,'beforeSha256':digest(before),'afterSha256':digest(after),
       'captureMethod':'Original native Android screenrecord VFR; no held/interpolated/retimed frames'}
    (ROOT/(name+'.json')).write_text(json.dumps(data,indent=2));print(name,before_state,'->',after_state,'raw',len(pts),'timed visible',timed_visible,flush=True)
    return data
def main():
    base.adb('shell','input','keyevent','KEYCODE_WAKEUP');base.adb('shell','wm','dismiss-keyguard')
    base.adb('shell','settings','put','global','stay_on_while_plugged_in','7')
    for package in ('com.google.android.googlesdksetup','com.google.android.apps.nexuslauncher'):
        if 'package:'+package in base.adb('shell','pm','list','packages',package):base.adb('shell','am','force-stop',package)
    base.adb('shell','cmd','uimode','night','no')
    print('Native launch:',base.adb('shell','am','start','-W','-n','dev.span.catalog/.MotionParityActivity','--es','fixture','motion-toast-source-v1'),flush=True)
    E='Toast stack: Empty';F='Toast stack: First';S='Toast stack: First,Second';T='Toast stack: First,Second,Third'
    plan=[('toast-show-first','Show first toast',E,F,None,'First notification','tap',0,False),
          ('toast-stack-second','Show second toast',F,S,'First notification','Second notification','tap',0,False),
          ('toast-stack-third','Show third toast',S,T,'Second notification','Third notification','tap',0,False),
          ('toast-short-return','Third notification',T,T,'Third notification','Third notification','vertical-drag',20,False),
          ('toast-swipe-dismiss','Third notification',T,S,'Third notification','Second notification','vertical-drag',70,False),
          ('toast-action-dismiss-second','Dismiss second',S,F,'Second notification','First notification','tap',0,False),
          ('toast-action-dismiss-first','Dismiss first',F,E,'First notification',None,'tap',0,False),
          ('toast-auto-dismiss','Show timed toast',E,E,None,None,'tap',0,True)]
    records=[]
    for case in plan:
        records.append(capture(case))
        (ROOT/'manifest.json').write_text(json.dumps({'fixture':'motion-toast-source-v1','videos':records,'missing':[x[0] for x in plan if x[0] not in {m['clip'][:-4] for m in records}]},indent=2))
    missing=[] if records[-1]['timedVisibleNativeLabelObserved'] else ['toast-auto-dismiss actual visible label proof incomplete']
    (ROOT/'manifest.json').write_text(json.dumps({'fixture':'motion-toast-source-v1','videos':records,'missing':missing},indent=2))
    if missing:raise RuntimeError('Actual timed Toast visible proof missing; original diagnostic retained')
if __name__=='__main__':main()
