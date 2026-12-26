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
    original_title_bounds=b[:];profile='original';step_receipts=[]
    if name=='toast-swipe-dismiss':
        # The original actual title-center swipe entered the status area and
        # left the source stack unchanged. Use the actual front description's
        # lower interior, matching its x to the current visible front title.
        matches=[]
        for n in base.get_nodes(xml):
            if n.get('text')!='Saved for later':continue
            v=list(map(int,re.findall(r'\d+',n.get('bounds',''))))
            if len(v)==4 and abs(v[0]-b[0])<=2 and v[1]>=b[3]-2 and v[3]>v[1]:matches.append(v)
        if len(matches)!=1:raise RuntimeError('Actual front Toast description target not uniquely observed')
        b=matches[0];x=(b[0]+b[2])//2;y=b[3]-2;profile='stepwise-12-move-final150ms-front-description-lower'
    density_info=base.adb('shell','wm','density');density=float(re.findall(r'density:\s*(\d+)',density_info)[-1])/160
    x2,y2=x,y
    if gesture=='vertical-drag':
        y2=round(y-travel*density)
        if y2<0:raise RuntimeError('Actual planned Toast gesture exits screen; no input performed')
    before=ROOT/(name+'-before.png');after=ROOT/(name+'-after.png')
    (ROOT/(name+'-before.xml')).write_text(xml);base.screen(before)
    remote='/sdcard/'+name+'.mp4';movie=ROOT/(name+'.mp4')
    base.adb('shell','rm','-f',remote);started=time.monotonic()
    rec=subprocess.Popen(['adb','shell','screenrecord','--bit-rate','18000000','--time-limit','10' if name=='toast-swipe-dismiss' else ('8' if timed else '6'),remote])
    time.sleep(1.2);dispatch=time.monotonic()-started
    t0=time.monotonic()
    if profile!='original':
        def event(kind,xx,yy):
            t=time.monotonic_ns();base.adb('shell','input','motionevent',kind,xx,yy);u=time.monotonic_ns()
            step_receipts.append({'action':kind,'xPx':xx,'yPx':yy,'hostInvocationMonotonicNs':t,'hostReturnMonotonicNs':u})
        event('DOWN',x,y);time.sleep(.05)
        for i in range(1,13):
            event('MOVE',x,round(y+(y2-y)*i/12));time.sleep(.035)
        time.sleep(.15);event('UP',x2,y2)
        (ROOT/(name+'-actual-step-receipt.json')).write_text(json.dumps(step_receipts,indent=2))
    elif gesture=='vertical-drag':base.adb('shell','input','swipe',x,y,x2,y2,350)
    else:base.adb('shell','input','tap',x,y)
    host_elapsed=(time.monotonic()-t0)*1000
    if rec.poll() is not None:raise RuntimeError('Original recorder exited before actual input completed')
    timed_visible=False;timed_meta=None
    if timed:
        # Actual front Timed source toast must be seen before timer hides it.
        try:
            visible=wait(['Timed notification','Toast stack: Timed'],timeout=5)
            (ROOT/(name+'-timed-visible.xml')).write_text(visible)
            png=ROOT/(name+'-timed-visible.png');base.screen(png)
            timed_visible=True;timed_meta={'file':png.name,'sha256':digest(png)}
        except RuntimeError:pass
    rec.wait(timeout=24)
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
       'gestureDurationMs':round(host_elapsed) if profile!='original' else (350 if gesture=='vertical-drag' else 0),'gestureTravelLogicalDp':travel,
       'gestureNominalDurationMs':350 if gesture=='vertical-drag' else 0,'gestureActualHostElapsedMs':host_elapsed,
       'gestureProfile':profile,'originalFrontTitleNativeBoundsPx':original_title_bounds,
       'actualStepReceiptFile':name+'-actual-step-receipt.json' if step_receipts else None,
       'actualStepReceiptSha256':digest(ROOT/(name+'-actual-step-receipt.json')) if step_receipts else None,
       'placement':'top','toastDurationMode':'default4000' if timed else 'persistent-source-option',
       'gestureInputMethod':'Actual ADB DOWN+12 MOVE+150ms dwell+UP; separate host command receipt, not guest clock' if profile!='original' else 'Actual native adb tap or swipe; host dispatch approximate, no native input clock claim',
       'gestureDispatchSecondsAfterHostRecordStart':dispatch,'gestureBoundsPx':b,'gestureStartPx':[x,y],'gestureEndPx':[x2,y2],
       'relatedBoundsBeforePx':support(xml),'relatedBoundsAfterPx':support(final_xml),
       'assertedBefore':before_state,'assertedAfter':after_state,'actualFrontBefore':front_before,'actualFrontAfter':front_after,
       'timedVisibleNativeLabelObserved':timed_visible if timed else None,'timedVisibleScreenshot':timed_meta,
       'widthPx':stream['width'],'heightPx':stream['height'],'avgFrameRate':stream['avg_frame_rate'],'rFrameRate':stream['r_frame_rate'],
       'captureProfile':'native-full','rawFrames':len(pts),'platform':'android-emulator','density':density_info,'sdk':base.adb('shell','getprop','ro.build.version.sdk'),
       'sourceCommit':'13a45304e1996711ab0dc15f700d24d2027a5b6a','sourceRun':os.environ['GITHUB_RUN_ID'],'captureHarnessCommit':os.environ['GITHUB_SHA'],'apkSourceWorkflowHead':'2592778d562c3ae743f2c1bc614d6e4f0f65994e','apkSourceRun':52015194540,
       'before':before.name,'after':after.name,'beforeSha256':digest(before),'afterSha256':digest(after),
       'captureMethod':'Original native Android screenrecord VFR; no held/interpolated/retimed frames'}
    (ROOT/(name+'.json')).write_text(json.dumps(data,indent=2));print(name,before_state,'->',after_state,'raw',len(pts),'timed visible',timed_visible,flush=True)
    return data
def main():
    base.adb('shell','input','keyevent','KEYCODE_WAKEUP');base.adb('shell','wm','dismiss-keyguard')
    base.adb('shell','settings','put','global','stay_on_while_plugged_in','7')
    if 'package:com.google.android.apps.nexuslauncher' in base.adb('shell','pm','list','packages','com.google.android.apps.nexuslauncher'):
        base.adb('shell','am','force-stop','com.google.android.apps.nexuslauncher')
    base.adb('shell','cmd','uimode','night','no')
    print('Native launch:',base.adb('shell','am','start','-W','-n','dev.span.motionref/.MainActivity'),flush=True)
    E='Toast stack: Empty';F='Toast stack: First';S='Toast stack: First,Second';T='Toast stack: First,Second,Third'
    plan=[('toast-show-first','Show first toast',E,F,None,'First notification','tap',0,False),
          ('toast-stack-second','Show second toast',F,S,'First notification','Second notification','tap',0,False),
          ('toast-stack-third','Show third toast',S,T,'Second notification','Third notification','tap',0,False),
          ('toast-short-return','Third notification',T,T,'Third notification','Third notification','vertical-drag',20,False),
          ('toast-swipe-dismiss','Third notification',T,S,'Third notification','Second notification','vertical-drag',70,False),
          ('toast-action-dismiss-second','Dismiss second',S,F,'Second notification','First notification','tap',0,False),
          ('toast-action-dismiss-first','Dismiss first',F,E,'First notification',None,'tap',0,False),
          ('toast-auto-dismiss','Show timed toast',E,E,None,None,'tap',0,True)]
    records=[];missing=[];recovery=[]
    for case in plan:
        try:
            m=capture(case);records.append(m)
            if case[0]=='toast-auto-dismiss' and not m['timedVisibleNativeLabelObserved']:
                missing.append({'id':case[0],'error':'Actual timed Toast visible-label proof missing'})
        except (RuntimeError,subprocess.SubprocessError,ET.ParseError) as err:
            missing.append({'id':case[0],'error':str(err)[:500]})
            for suffix in ('state.xml','screen.png'):
                f=ROOT/('failure-'+suffix)
                if f.is_file():f.rename(ROOT/(case[0]+'-failed-'+suffix))
            if case[0]=='toast-swipe-dismiss':
                # A real independent native action may restore the intended
                # next-state precondition, but is NOT a successful swipe.
                try:
                    xml=base.snapshot()
                    if node(xml,T) is not None and node(xml,'Dismiss third') is not None:
                        (ROOT/'recovery-dismiss-third-before.xml').write_text(xml)
                        base.screen(ROOT/'recovery-dismiss-third-before.png')
                        x,y=base.center(bounds(xml,'Dismiss third'))
                        base.adb('shell','input','tap',x,y)
                        updated=wait([S,'Second notification'])
                        (ROOT/'recovery-dismiss-third-after.xml').write_text(updated)
                        base.screen(ROOT/'recovery-dismiss-third-after.png')
                        recovery.append({'actualGesture':'separate native tap Dismiss third','before':T,'after':S,
                            'notScoredAsSwipe':True,'beforeSha256':digest(ROOT/'recovery-dismiss-third-before.png'),
                            'afterSha256':digest(ROOT/'recovery-dismiss-third-after.png')})
                except (RuntimeError,subprocess.SubprocessError,ET.ParseError) as recovery_error:
                    recovery.append({'error':str(recovery_error)[:300],'notScoredAsSwipe':True})
        (ROOT/'manifest.json').write_text(json.dumps({'fixture':'motion-toast-source-v1','videos':records,'missing':missing,'recoveryActions':recovery},indent=2))
    if missing or len(records)!=8:raise RuntimeError('Actual Toast source state/visibility incomplete; original diagnostics preserved '+str(missing))

if __name__=='__main__':main()
