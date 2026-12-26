"""Actual pinned beUI RN gesture families; same user-visible candidate cases.

Native ADB motion patterns mirror existing original Flutter capture; no source
state mutation, no synthetic frames. Sortable grip stays leading per upstream.
"""
import hashlib,json,os,pathlib,re,subprocess,time,xml.etree.ElementTree as ET
import capture_v2 as base
P=pathlib.Path;ROOT=base.ROOT
def digest(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def label_node(xml,label,prefix=False):
    for n in base.get_nodes(xml):
        values=(n.get('text') or '',n.get('content-desc') or '')
        if any(label==v or (prefix and v.startswith(label+', ')) for v in values):return n
    return None
def bounds(xml,label,prefix=False):
    n=label_node(xml,label,prefix)
    if n is None:raise RuntimeError('Actual source accessibility node missing: '+label)
    b=list(map(int,re.findall(r'\d+',n.get('bounds',''))))
    if len(b)!=4 or b[2]<=b[0] or b[3]<=b[1]:raise RuntimeError('Invalid actual native target bounds')
    return b
def wait_label(label,prefix=False,timeout=20,failure_case=None):
    end=time.monotonic()+timeout;xml=''
    while time.monotonic()<end:
        try:
            xml=base.snapshot()
            if label_node(xml,label,prefix) is not None:return xml
        except (RuntimeError,ET.ParseError,subprocess.SubprocessError):pass
        time.sleep(.4)
    (ROOT/((failure_case or 'failure')+'-state.xml')).write_text(xml);base.screen(ROOT/((failure_case or 'failure')+'-screen.png'))
    raise RuntimeError('Actual native visible state not observed '+label)
def support(xml):
    labels=['Maya, card 1 of 5','Kai, card 2 of 5','Pass','Undo','Like','Inspect data flow','Build component','Verify behavior','Press to select this surface.']
    result={}
    for label in labels:
        n=label_node(xml,label,True)
        if n is not None:result[label]=bounds(xml,label,True)
    return result
def capture(case):
    name,label,state,gesture,duration,transition=case
    wait_label(name);wait_label('Ready')
    xml=wait_label(label,True);b=bounds(xml,label,True)
    before=ROOT/(name+'-before.png');after=ROOT/(name+'-after.png')
    (ROOT/(name+'-before.xml')).write_text(xml);base.screen(before)
    w,h=map(int,re.findall(r'(\d+)x(\d+)',base.adb('shell','wm','size'))[-1])
    density_info=base.adb('shell','wm','density');d=float(re.findall(r'density:\s*(\d+)',density_info)[-1])/160
    x,y=base.center(b);x2,y2=x,y
    if gesture=='right':x=max(40,int(w*.22));x2=int(w*.9)
    elif gesture=='left':x=min(w-40,int(w*.86));x2=int(w*.10)
    elif gesture=='down':
        # Actual upstream SortableList uses a leading 44dp grip with 4dp
        # leading padding. Candidate's old trailing grip is not substituted.
        x=round(b[0]+26*d);x2=x;y2=y+min(380,int(h*.16))
    remote='/sdcard/'+name+'.mp4';movie=ROOT/(name+'.mp4')
    base.adb('shell','rm','-f',remote)
    started=time.monotonic();rec=subprocess.Popen(['adb','shell','screenrecord','--bit-rate','8000000','--time-limit','10' if gesture in ('left','right') else '6',remote])
    time.sleep(1.2);dispatch=time.monotonic()-started;gesture_start=time.monotonic()
    if gesture=='tap':base.adb('shell','input','tap',x,y)
    elif gesture=='down':
        base.adb('shell','input','motionevent','DOWN',x,y)
        time.sleep(.45)
        for step in range(1,9):
            base.adb('shell','input','motionevent','MOVE',x,round(y+(y2-y)*step/8));time.sleep(.06)
        base.adb('shell','input','motionevent','UP',x,y2)
    else:
        # Separate profile: genuine per-step native MOVE calls with final hold.
        base.adb('shell','input','motionevent','DOWN',x,y)
        time.sleep(.05)
        for step in range(1,13):
            base.adb('shell','input','motionevent','MOVE',round(x+(x2-x)*step/12),y)
            time.sleep(.035)
        time.sleep(.15)
        base.adb('shell','input','motionevent','UP',x2,y2)
    host_elapsed=(time.monotonic()-gesture_start)*1000
    if rec.poll() is not None:raise RuntimeError('Original native recorder ended before actual input completed')
    rec.wait(timeout=15)
    if rec.returncode:raise RuntimeError('Actual screenrecord failed '+name)
    base.adb('pull',remote,movie)
    final_xml=wait_label(state,failure_case=name)
    (ROOT/(name+'-after.xml')).write_text(final_xml);base.screen(after)
    if name=='motion-swipe-deck' and label_node(final_xml,'Kai, card 2 of 5') is None:
        raise RuntimeError('Actual next deck card not visible')
    if name=='motion-swipeable-list' and label_node(final_xml,'Inspect data flow',True) is not None:
        raise RuntimeError('Actual full swipe did not remove original row')
    final_order=None
    if name=='motion-sortable-stack':
        final_order=sorted(['Inspect data flow','Build component','Verify behavior'],key=lambda k:bounds(final_xml,k,True)[1])
        if final_order!=['Build component','Verify behavior','Inspect data flow']:
            raise RuntimeError('Actual sort did not move first row to last: '+str(final_order))
    if name=='motion-card':
        n=label_node(final_xml,label,True)
        if n is None:raise RuntimeError('Actual selected native card missing')
    ff=json.loads(subprocess.check_output(['ffprobe','-v','error','-select_streams','v:0','-show_streams','-show_frames','-of','json',movie]))
    (ROOT/(name+'-ffprobe.json')).write_text(json.dumps(ff,indent=2))
    stream=ff['streams'][0];pts=[float(f['best_effort_timestamp_time']) for f in ff['frames']]
    if len(pts)<3 or any(b<a for a,b in zip(pts,pts[1:])):raise RuntimeError('Missing original real native frames')
    meta={'clip':movie.name,'sha256':digest(movie),'componentId':name,'variant':'default','fixture':'beui-gesture-reference-v1',
        'theme':'light','reducedMotion':False,'gesture':gesture,'transition':transition,'gestureDurationMs':round(host_elapsed) if gesture in ('left','right') else duration,
        'gestureNominalDurationMs':duration,
        'gestureProfile':'stepwise-12-move-final150ms' if gesture in ('left','right') else 'original',
        'gestureInputMethod':'actual adb DOWN+12 MOVE+150ms final dwell+UP, host duration not native delivery clock' if gesture in ('left','right') else 'actual adb input tap or DOWN+8 MOVE+UP source sequence, host timing nominal',
        'gestureHostCommandElapsedMs':host_elapsed,'gestureDispatchSecondsAfterHostRecordStart':dispatch,
        'gestureBoundsPx':b,'gestureStartPx':[x,y],'gestureEndPx':[x2,y2],
        'sortGripLocation':'leading source 44dp grip center at row left+26dp' if gesture=='down' else None,
        'relatedBoundsBeforePx':support(xml),'relatedBoundsAfterPx':support(final_xml),
        'actualFinalRowOrder':final_order,'assertedBefore':'Ready','assertedAfter':state,
        'widthPx':stream['width'],'heightPx':stream['height'],'captureProfile':'native-full',
        'avgFrameRate':stream['avg_frame_rate'],'rFrameRate':stream['r_frame_rate'],'density':density_info,'sdk':base.adb('shell','getprop','ro.build.version.sdk'),
        'platform':'android-emulator','sourceCommit':'2398ef944a08417486b57e2882cb7d887a8b1c3e','sourceRun':os.environ['GITHUB_RUN_ID'], 'captureHarnessCommit':os.environ['GITHUB_SHA'],'apkSourceWorkflowHead':'ce7f8da2506f14a26cb0532d8e497054cca3368b','apkSourceRun':52010301514,
        'rawFrames':len(pts),'before':before.name,'after':after.name,'beforeSha256':digest(before),'afterSha256':digest(after),
        'captureMethod':'Original native Android screenrecord VFR, no held/interpolated/normalized frames'}
    (ROOT/(name+'.json')).write_text(json.dumps(meta,indent=2));print(name,'actual gesture state',state,'native raw frames',len(pts),flush=True)
    return meta
def main():
    base.adb('shell','input','keyevent','KEYCODE_WAKEUP')
    base.adb('shell','wm','dismiss-keyguard')
    base.adb('shell','settings','put','global','stay_on_while_plugged_in','7')
    if 'package:com.google.android.apps.nexuslauncher' in base.adb('shell','pm','list','packages','com.google.android.apps.nexuslauncher'):
        base.adb('shell','am','force-stop','com.google.android.apps.nexuslauncher')
    base.adb('shell','cmd','uimode','night','no')
    print('Native launch:',base.adb('shell','am','start','-W','-n','dev.span.motionref/.MainActivity'),flush=True)
    plan=[('motion-swipe-deck','Maya, card 1 of 5','Liked Maya','right',500,'swipe-right'),
      ('motion-swipeable-list','Inspect data flow','Delete Inspect data flow','left',500,'full-swipe-delete'),
      ('motion-sortable-stack','Inspect data flow','Reordered','down',930,'reorder'),
      ('motion-card','Press to select this surface.','Selected','tap',0,'select')]
    records=[];errors=[]
    for i,case in enumerate(plan):
        try:records.append(capture(case))
        except (RuntimeError,subprocess.SubprocessError,ET.ParseError) as err:
            errors.append({'id':case[0],'error':str(err)[:300]});print('Actual source capture failed',case[0],str(err)[:300],flush=True)
        if i+1<len(plan):
            xml=wait_label('Next gesture demo');x,y=base.center(bounds(xml,'Next gesture demo'));base.adb('shell','input','tap',x,y)
    (ROOT/'manifest.json').write_text(json.dumps({'fixture':'beui-gesture-reference-v1','videos':records,'missing':errors},indent=2))
    if errors:raise RuntimeError('Actual native source gesture cases missing '+str(errors))
if __name__=='__main__':main()
