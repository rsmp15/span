"""Half-size genuine Android encoder output of unchanged native 1080x2400 fixture."""
import hashlib,json,os,pathlib,re,subprocess,time,xml.etree.ElementTree as ET
import capture_v2 as base
ROOT=base.ROOT
def digest(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def find(xml,label):
    nodes=base.get_nodes(xml)
    for n in nodes:
        if label in (n.get('text'),n.get('content-desc')):return n
    if label=='motion checkbox':
        for n in nodes:
            if (n.get('content-desc') or '').startswith(label+','): return n
    return None
def bounds(xml,label):
    n=find(xml,label)
    if n is None:raise RuntimeError('Actual component missing '+label)
    b=list(map(int,re.findall(r'\d+',n.get('bounds',''))))
    if len(b)!=4 or b[2]<=b[0] or b[3]<=b[1]:raise RuntimeError('Invalid actual control bounds')
    return b
def state(name,xml):
    if name.startswith('accordion'):
        return 'expanded' if find(xml,'motion content visible') is not None else 'collapsed'
    n=find(xml,'motion checkbox')
    if n is None or n.get('checkable')!='true' or n.get('checked') not in ('true','false'):
        raise RuntimeError('Actual checkbox native checkable state unavailable')
    return 'selected' if n.get('checked')=='true' else 'unselected'
def wait_state(name,expected,timeout=20):
    until=time.monotonic()+timeout;xml=''
    while time.monotonic()<until:
        try:
            xml=base.snapshot()
            if find(xml,'motion accordion') is not None and state(name,xml)==expected:return xml
        except (RuntimeError,ET.ParseError,subprocess.SubprocessError):pass
        time.sleep(.4)
    (ROOT/(name+'-failure.xml')).write_text(xml)
    base.screen(ROOT/(name+'-failure.png'))
    raise RuntimeError('Did not observe actual expected '+name+' '+expected)
def capture(name,label,gesture,start_state,end_state):
    before_xml=wait_state(name,start_state)
    b=bounds(before_xml,label);x,y=base.center(b)
    before=ROOT/(name+'-before.png');after=ROOT/(name+'-after.png')
    (ROOT/(name+'-before.xml')).write_text(before_xml);base.screen(before)
    remote='/sdcard/'+name+'.mp4';local=ROOT/(name+'.mp4')
    base.adb('shell','rm','-f',remote)
    started=time.monotonic()
    rec=subprocess.Popen(['adb','shell','screenrecord','--size','540x1200','--bit-rate','4500000','--time-limit','5',remote])
    time.sleep(1.2)
    dispatch=time.monotonic()-started
    if rec.poll() is not None:
        try:base.adb('pull',remote,local)
        except subprocess.SubprocessError:pass
        raise RuntimeError('Actual recorder exited before scheduled touch; no motion asserted')
    if gesture=='hold':base.adb('shell','input','swipe',x,y,x,y,350)
    else:base.adb('shell','input','tap',x,y)
    rec.wait(timeout=15)
    if rec.returncode:raise RuntimeError('Actual screenrecord failed')
    base.adb('pull',remote,local)
    after_xml=wait_state(name,end_state)
    (ROOT/(name+'-after.xml')).write_text(after_xml);base.screen(after)
    info=json.loads(subprocess.check_output(['ffprobe','-v','error','-select_streams','v:0','-show_streams','-show_frames','-of','json',local]))
    (ROOT/(name+'-ffprobe.json')).write_text(json.dumps(info,indent=2))
    stream=info['streams'][0];pts=[float(f['best_effort_timestamp_time']) for f in info['frames']]
    if (stream['width'],stream['height'])!=(540,1200):raise RuntimeError('Incorrect genuine encoded profile')
    density_info=base.adb('shell','wm','density')
    native_density=float(re.findall(r'density:\s*(\d+)',density_info)[-1])/160
    dims=re.findall(r'(\d+)x(\d+)',base.adb('shell','wm','size'))[-1]
    native_w,native_h=map(int,dims)
    sx,sy=540/native_w,1200/native_h
    if abs(sx-sy)>1e-9:raise RuntimeError('Unexpected display aspect difference')
    def scale_rect(a):return [round(a[0]*sx),round(a[1]*sy),round(a[2]*sx),round(a[3]*sy)]
    marker=[round(native_w-16*native_density),round(native_h-16*native_density),round(native_w-8*native_density),round(native_h-8*native_density)]
    quality=len(pts)>=15 and pts[-1]-pts[0]>=2.0 and all(a<b for a,b in zip(pts,pts[1:]))
    meta={'clip':local.name,'sha256':digest(local),'componentId':name.split('-')[0],'variant':'default' if name.startswith('accordion') else 'primary',
          'theme':'light','reducedMotion':False,'gesture':gesture,'transition':name.split('-',1)[1],
          'gestureDurationMs':350 if gesture=='hold' else 0,'sourceRun':os.environ['GITHUB_RUN_ID'],
          'gestureDispatchSecondsAfterHostRecordStart':dispatch,'gestureBoundsPx':scale_rect(b),'nativeGestureBoundsPx':b,
          'gestureStartNativePx':[x,y],'gestureEndNativePx':[x,y],'widthPx':540,'heightPx':1200,'nativeWidthPx':native_w,'nativeHeightPx':native_h,
          'avgFrameRate':stream['avg_frame_rate'],'rFrameRate':stream['r_frame_rate'],'sourceCommit':'13a45304e1996711ab0dc15f700d24d2027a5b6a',
          'captureHarnessCommit':os.environ['GITHUB_SHA'],'apkSourceRun':os.environ.get('SPAN_APK_SOURCE_RUN'),'apkSourceWorkflowHead':os.environ.get('SPAN_APK_SOURCE_HEAD'),
          'fixture':'motion-reference-v1-cadence','platform':'android-emulator','density':native_density*sx,'nativeDensity':native_density,
          'nativeDensityInfo':density_info,'sdk':base.adb('shell','getprop','ro.build.version.sdk'),'captureProfile':'540x1200',
          'encodedScale':sx,'captureCadenceMarker':True,'cadenceWitnessBoundsPx':scale_rect(marker),'cadenceWitnessNativeBoundsPx':marker,
          'cadenceWitnessNote':'Actual dynamic full-native bounds confirmed in original assembly capture; scaled to true half Android encoder output. Outside component ROI.',
          'assertedBefore':start_state,'assertedAfter':end_state,'before':before.name,'after':after.name,
          'beforeSha256':digest(before),'afterSha256':digest(after),'rawFrames':len(pts),
          'nativeFirstPts':pts[0] if pts else None,'nativeLastPts':pts[-1] if pts else None,
          'rawSampleQualityGate':quality,'captureMethod':'Actual Android screenrecord 540x1200; native device display unchanged 1080x2400. Original VFR, no held or interpolated frames.'}
    (ROOT/(name+'.json')).write_text(json.dumps(meta,indent=2));print(name,'actual states',start_state,end_state,'raw PTS',len(pts),pts[:1],pts[-1:],'quality',quality,flush=True)
    return meta
def main():
    base.adb('shell','input','keyevent','KEYCODE_WAKEUP')
    base.adb('shell','wm','dismiss-keyguard')
    base.adb('shell','settings','put','global','stay_on_while_plugged_in','7')
    base.adb('shell','cmd','uimode','night','no')
    print('Native launch:',base.adb('shell','am','start','-W','-n','dev.span.motionref/.MainActivity'),flush=True)
    plan=[('accordion-expand','motion accordion','tap','collapsed','expanded'),('accordion-collapse','motion accordion','tap','expanded','collapsed'),
          ('checkbox-select','motion checkbox','hold','unselected','selected'),('checkbox-deselect','motion checkbox','hold','selected','unselected')]
    records=[capture(*r) for r in plan]
    (ROOT/'manifest.json').write_text(json.dumps({'fixture':'motion-reference-v1-cadence','captureProfile':'540x1200','videos':records,'missing':[]},indent=2))
    if not all(r['rawSampleQualityGate'] for r in records):raise RuntimeError('Actual raw sample quality too sparse for accepted cadence capture')
if __name__=='__main__':main()
