"""Native Android fixture v2: record real controls and verify displayed states."""
import base64,hashlib,json,os,pathlib,re,subprocess,time,xml.etree.ElementTree as ET
P=pathlib.Path;ROOT=P(os.getenv('SPAN_REFERENCE_OUT','motion-parity/evidence-v2'));ROOT.mkdir(parents=True,exist_ok=True)

def adb(*args):return subprocess.check_output(['adb',*map(str,args)],text=True).strip()
def digest(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def sdk_call(action,x=None,y=None,duration=None):
    args=['shell','am','instrument','-w','-r','-e','action',action]
    if x is not None:args+=['-e','x',str(x),'-e','y',str(y),'-e','duration',str(duration)]
    output=subprocess.check_output(['adb',*args,'dev.span.nativecapture/.CaptureInstrumentation'],text=True,timeout=25).strip()
    result=dict(re.findall(r'^INSTRUMENTATION_RESULT: (span_[a-z0-9_]+)=(.*)
def find_node(xml,label):
    nodes=get_nodes(xml)
    exact=next((n for n in nodes if label in (n.get('text'),n.get('content-desc'))),None)
    if exact is not None:return exact
    # Actual Android RN accessibility appends localized value to Switch and
    # Slider target descriptions (e.g. "motion slider thumb, 25"). State
    # assertions remain exact and are never accepted by prefix matching.
    if label in ('motion switch','motion slider thumb','motion option one','motion option two'):
        matches=[n for n in nodes if (n.get('content-desc') or '').startswith(label+',')]
        if len(matches)==1:return matches[0]
    return None
def bounds(xml,label):
    n=find_node(xml,label)
    if n is None:raise RuntimeError('Missing actual control: '+label)
    b=[int(v) for v in re.findall(r'\d+',n.get('bounds',''))]
    if len(b)!=4 or b[2]<=b[0] or b[3]<=b[1]:raise RuntimeError(f'Invalid bounds {label}: {b}')
    return b
def match_state(xml,expected):
    # normal alternatives allow a slider endpoint ±1 due density rounding.
    for label in expected:
        if find_node(xml,label) is not None:return label
    return None
def wait_state(expected,timeout=20):
    end=time.monotonic()+timeout
    xml=''
    while time.monotonic()<end:
        try:
            xml=snapshot();actual=match_state(xml,expected)
            if actual:return xml,actual
        except (ET.ParseError,subprocess.CalledProcessError,subprocess.TimeoutExpired,RuntimeError) as error:print(type(error).__name__,str(error)[:250],flush=True)
        time.sleep(.4)
    (ROOT/'failure-state.xml').write_text(xml)
    screen(ROOT/'failure-screen.png')
    try:
        labels=[(n.get('text'),n.get('content-desc')) for n in get_nodes(xml) if n.get('text') or n.get('content-desc')]
        print('Actual fixture labels at failed endpoint:',labels,flush=True)
    except ET.ParseError:pass
    raise RuntimeError('Native state not observed: '+str(expected))
def screen(path):
    path.write_bytes(subprocess.check_output(['adb','exec-out','screencap','-p']))
def center(b):return ((b[0]+b[2])//2,(b[1]+b[3])//2)
def support_bounds(xml):
    labels=['motion button','motion switch','motion slider track','motion slider thumb','motion tab short','motion tab long','motion select','motion option one','motion option two','motion beui checkbox','Motion accordion probe','Motion follower','Add to cart','Add one','Remove one','Remove from cart']
    result={}
    for label in labels:
        if find_node(xml,label) is not None:
            try:result[label]=bounds(xml,label)
            except RuntimeError:pass
    return result

def capture(name,label,gesture,duration,before_states,after_states,variant,extra=None,*,component_id=None,transition=None,fixture='motion-reference-v2',source_commit='13a45304e1996711ab0dc15f700d24d2027a5b6a'):
    before_xml,before_state=wait_state(before_states)
    try:b=bounds(before_xml,label)
    except RuntimeError:
        (ROOT/(name+'-target-missing.xml')).write_text(before_xml)
        screen(ROOT/(name+'-target-missing.png'))
        raise
    x,y=center(b); x2,y2=x,y
    density_info=adb('shell','wm','density');density=float(re.findall(r'density:\s*(\d+)',density_info)[-1])/160
    size=adb('shell','wm','size');width_px=int(re.findall(r'(\d+)x\d+',size)[-1])
    track=None;visual_track=None
    if gesture=='drag':
        # Native accessibility may inflate thumb/track rectangles to preserve
        # touch usability. The real component computes travel from the 28dp
        # visual knob, not that expanded hitbox. Both actual fixture Button and
        # Slider fill the same width, so use observed sibling bounds.
        if find_node(before_xml,'motion slider track') is not None:track=bounds(before_xml,'motion slider track')
        button=bounds(before_xml,'motion button')
        left,right=button[0],button[2]
        visual_track=[left,round(y-10*density),right,round(y+10*density)]
        effective=(right-left)-28*density
        if effective<=0:raise RuntimeError('Invalid actual fixture visual slider track')
        current=float(before_state.rsplit(' ',1)[-1]);destination=75 if extra=='right' else 25
        if b[2]-b[0]>56*density:
            x=round(left+14*density+current/100*effective)
            geometry_basis='semantic thumb not isolated; center inferred from actual value and observed same-width sibling'
        else:
            geometry_basis='observed native thumb center and same-width sibling; exact pinned 28dp knob, not enlarged touch bounds'
        x2=round(left+14*density+destination/100*effective)
    else:geometry_basis='observed target bounds'
    before=ROOT/(name+'-before.png');after=ROOT/(name+'-after.png')
    (ROOT/(name+'-before.xml')).write_text(before_xml);screen(before)
    remote='/sdcard/'+name+'.mp4';local=ROOT/(name+'.mp4')
    adb('shell','rm','-f',remote)
    native_sdk_hold=gesture=='hold' and os.environ.get('SPAN_NATIVE_SDK_TOUCH')=='1'
    touch_result=None
    start=time.monotonic();rec=subprocess.Popen(['adb','shell','screenrecord','--bit-rate','18000000','--time-limit','7' if native_sdk_hold else '5',remote])
    try:
        time.sleep(1.2)
        dispatch=time.monotonic()-start
        if native_sdk_hold:
            # Genuine Android SDK ACTION_DOWN/UP at one observed target.
            # Unlike adb swipe, no repeated MOVE events between stationary
            # positions; record actual Android input-event duration.
            touch_result=sdk_call('hold',x,y,duration)
        elif gesture in ('hold','drag'):
            adb('shell','input','swipe',x,y,x2,y2,duration)
        else:adb('shell','input','tap',x,y)
        rec.wait(timeout=15)
        if rec.returncode:raise RuntimeError('screenrecord failed')
    finally:
        if rec.poll() is None:rec.terminate();rec.wait(timeout=5)
    adb('pull',remote,local)
    after_xml,after_state=wait_state(after_states)
    (ROOT/(name+'-after.xml')).write_text(after_xml);screen(after)
    info=json.loads(subprocess.check_output(['ffprobe','-v','error','-select_streams','v:0','-show_streams','-show_frames','-of','json',local]))
    (ROOT/(name+'-ffprobe.json')).write_text(json.dumps(info,indent=2))
    frames=info['frames'];stream=info['streams'][0]
    if len(frames)<3:raise RuntimeError('Insufficient raw native video samples')
    meta={'clip':local.name,'sha256':digest(local),'componentId':component_id or name.split('-')[0],'variant':variant,
          'theme':'light','reducedMotion':False,'gesture':gesture,'transition':transition or name.split('-',1)[1],
          'gestureDurationMs':duration,'sourceRun':os.environ['GITHUB_RUN_ID'],
          'gestureInputMethod':'actual Android SDK DOWN/UP stationary touch' if native_sdk_hold else 'adb actual input tap/swipe',
          'gestureActualElapsedMs':int(touch_result['span_touch_elapsed_ms']) if touch_result and 'span_touch_elapsed_ms' in touch_result else None,
          'captureHarnessCommit':os.environ.get('GITHUB_SHA'),'apkSourceRun':os.environ.get('SPAN_APK_SOURCE_RUN'),
          'apkSourceWorkflowHead':os.environ.get('SPAN_APK_SOURCE_HEAD'),
          'gestureDispatchSecondsAfterHostRecordStart':dispatch,'gestureBoundsPx':b,
          'gestureStartPx':[x,y],'gestureEndPx':[x2,y2],'geometryBasis':geometry_basis,
          'sliderTrackBoundsPx':track,'sliderVisualTrackBoundsPx':visual_track,'relatedBoundsBeforePx':support_bounds(before_xml),
          'relatedBoundsAfterPx':support_bounds(after_xml),'widthPx':stream['width'],'heightPx':stream['height'],
          'avgFrameRate':stream['avg_frame_rate'],'rFrameRate':stream['r_frame_rate'],
          'sourceCommit':source_commit,'fixture':fixture,
          'platform':'android-emulator','density':density_info,'sdk':adb('shell','getprop','ro.build.version.sdk'),
          'before':before.name,'after':after.name,'beforeSha256':digest(before),'afterSha256':digest(after),
          'assertedBefore':before_state,'assertedAfter':after_state,'rawFrames':len(frames),
          'captureMethod':'Original Android screenrecord VFR; no held, interpolated or normalized frames'}
    (ROOT/(name+'.json')).write_text(json.dumps(meta,indent=2));print(json.dumps(meta),flush=True)
    return meta

def main():
    adb('shell','input','keyevent','KEYCODE_WAKEUP')
    adb('shell','wm','dismiss-keyguard')
    adb('shell','cmd','uimode','night','no')
    print('Native launch:',adb('shell','am','start','-W','-n','dev.span.motionref/.MainActivity'),flush=True)
    wait_state(['Button state: Count 0'])
    videos=[]
    button_hold=['button-press','motion button','hold',350,['Button state: Count 0'],['Button state: Count 1'],'primary',None]
    hold_outcome='not-attempted'
    try:
        videos.append(capture(*button_hold))
        hold_outcome='actual hold activated once'
    except RuntimeError:
        if not (ROOT/'button-press.mp4').is_file():raise
        # A prior real RN hold left Count 0 unchanged. Re-assert the actual
        # state before a distinct tap. Never label a tap as a matching hold.
        wait_state(['Button state: Count 0'])
        hold_outcome='actual hold did not activate; unpaired hold diagnostic retained'
        for file in ROOT.glob('button-press-*'):
            file.rename(file.with_name(file.name.replace('button-press-','button-hold-no-activation-',1)))
        raw=ROOT/'button-press.mp4'
        if raw.exists():raw.rename(ROOT/'button-hold-no-activation.mp4')
        for suffix in ('state.xml','screen.png'):
            diagnostic=ROOT/('failure-'+suffix)
            if diagnostic.exists():diagnostic.rename(ROOT/('button-hold-no-activation-'+suffix))
        videos.append(capture('button-press','motion button','tap',0,['Button state: Count 0'],['Button state: Count 1'],'primary'))
    plan=[
      ('switch-select','motion switch','hold',350,['Switch state: Off'],['Switch state: On'],'default',None),
      ('switch-deselect','motion switch','hold',350,['Switch state: On'],['Switch state: Off'],'default',None),
      ('slider-increase','motion slider thumb','drag',400,['Slider state: 25'],['Slider state: 74','Slider state: 75','Slider state: 76'],'horizontal','right'),
      ('slider-decrease','motion slider thumb','drag',400,['Slider state: 74','Slider state: 75','Slider state: 76'],['Slider state: 24','Slider state: 25','Slider state: 26'],'horizontal','left'),
      ('tabs-long','motion tab long','tap',0,['Tabs state: Short'],['Tabs state: Longer label'],'primary',None),
      ('tabs-short','motion tab short','tap',0,['Tabs state: Longer label'],['Tabs state: Short'],'primary',None),
      ('select-open','motion select','tap',0,['Select state: Closed One'],['motion option two'],'popover',None),
      ('select-choose','motion option two','tap',0,['motion option two'],['Select state: Closed Two'],'popover',None),
    ]
    videos.extend(capture(*case) for case in plan)
    (ROOT/'manifest.json').write_text(json.dumps({'fixture':'motion-reference-v2','videos':videos,'missing':[],
        'buttonHoldOutcome':hold_outcome},indent=2))
if __name__=='__main__':main()
,output,re.M))
    if 'span_capture_error' in result:raise RuntimeError('Actual SDK instrumentation: '+result['span_capture_error'])
    if 'INSTRUMENTATION_CODE: -1' not in output:raise RuntimeError('Actual fixture instrumentation failed: '+output[-1400:])
    return result
def snapshot():
    if os.environ.get('SPAN_NATIVE_SDK_DUMP')=='1':
        result=sdk_call('dump')
        if 'span_xml_base64' not in result:raise RuntimeError('No actual SDK XML returned')
        return base64.b64decode(result['span_xml_base64']).decode('utf-8')
    adb('shell','uiautomator','dump','/sdcard/span-motion-v2.xml')
    return adb('shell','cat','/sdcard/span-motion-v2.xml')
def get_nodes(xml):return [n for n in ET.fromstring(xml).iter('node') if n.get('visible-to-user','true')=='true']
def find_node(xml,label):
    nodes=get_nodes(xml)
    exact=next((n for n in nodes if label in (n.get('text'),n.get('content-desc'))),None)
    if exact is not None:return exact
    # Actual Android RN accessibility appends localized value to Switch and
    # Slider target descriptions (e.g. "motion slider thumb, 25"). State
    # assertions remain exact and are never accepted by prefix matching.
    if label in ('motion switch','motion slider thumb','motion option one','motion option two'):
        matches=[n for n in nodes if (n.get('content-desc') or '').startswith(label+',')]
        if len(matches)==1:return matches[0]
    return None
def bounds(xml,label):
    n=find_node(xml,label)
    if n is None:raise RuntimeError('Missing actual control: '+label)
    b=[int(v) for v in re.findall(r'\d+',n.get('bounds',''))]
    if len(b)!=4 or b[2]<=b[0] or b[3]<=b[1]:raise RuntimeError(f'Invalid bounds {label}: {b}')
    return b
def match_state(xml,expected):
    # normal alternatives allow a slider endpoint ±1 due density rounding.
    for label in expected:
        if find_node(xml,label) is not None:return label
    return None
def wait_state(expected,timeout=20):
    end=time.monotonic()+timeout
    xml=''
    while time.monotonic()<end:
        try:
            xml=snapshot();actual=match_state(xml,expected)
            if actual:return xml,actual
        except (ET.ParseError,subprocess.CalledProcessError):pass
        time.sleep(.4)
    (ROOT/'failure-state.xml').write_text(xml)
    screen(ROOT/'failure-screen.png')
    try:
        labels=[(n.get('text'),n.get('content-desc')) for n in get_nodes(xml) if n.get('text') or n.get('content-desc')]
        print('Actual fixture labels at failed endpoint:',labels,flush=True)
    except ET.ParseError:pass
    raise RuntimeError('Native state not observed: '+str(expected))
def screen(path):
    path.write_bytes(subprocess.check_output(['adb','exec-out','screencap','-p']))
def center(b):return ((b[0]+b[2])//2,(b[1]+b[3])//2)
def support_bounds(xml):
    labels=['motion button','motion switch','motion slider track','motion slider thumb','motion tab short','motion tab long','motion select','motion option one','motion option two','motion beui checkbox','Motion accordion probe','Motion follower','Add to cart','Add one','Remove one','Remove from cart']
    result={}
    for label in labels:
        if find_node(xml,label) is not None:
            try:result[label]=bounds(xml,label)
            except RuntimeError:pass
    return result

def capture(name,label,gesture,duration,before_states,after_states,variant,extra=None,*,component_id=None,transition=None,fixture='motion-reference-v2',source_commit='13a45304e1996711ab0dc15f700d24d2027a5b6a'):
    before_xml,before_state=wait_state(before_states)
    try:b=bounds(before_xml,label)
    except RuntimeError:
        (ROOT/(name+'-target-missing.xml')).write_text(before_xml)
        screen(ROOT/(name+'-target-missing.png'))
        raise
    x,y=center(b); x2,y2=x,y
    density_info=adb('shell','wm','density');density=float(re.findall(r'density:\s*(\d+)',density_info)[-1])/160
    size=adb('shell','wm','size');width_px=int(re.findall(r'(\d+)x\d+',size)[-1])
    track=None;visual_track=None
    if gesture=='drag':
        # Native accessibility may inflate thumb/track rectangles to preserve
        # touch usability. The real component computes travel from the 28dp
        # visual knob, not that expanded hitbox. Both actual fixture Button and
        # Slider fill the same width, so use observed sibling bounds.
        if find_node(before_xml,'motion slider track') is not None:track=bounds(before_xml,'motion slider track')
        button=bounds(before_xml,'motion button')
        left,right=button[0],button[2]
        visual_track=[left,round(y-10*density),right,round(y+10*density)]
        effective=(right-left)-28*density
        if effective<=0:raise RuntimeError('Invalid actual fixture visual slider track')
        current=float(before_state.rsplit(' ',1)[-1]);destination=75 if extra=='right' else 25
        if b[2]-b[0]>56*density:
            x=round(left+14*density+current/100*effective)
            geometry_basis='semantic thumb not isolated; center inferred from actual value and observed same-width sibling'
        else:
            geometry_basis='observed native thumb center and same-width sibling; exact pinned 28dp knob, not enlarged touch bounds'
        x2=round(left+14*density+destination/100*effective)
    else:geometry_basis='observed target bounds'
    before=ROOT/(name+'-before.png');after=ROOT/(name+'-after.png')
    (ROOT/(name+'-before.xml')).write_text(before_xml);screen(before)
    remote='/sdcard/'+name+'.mp4';local=ROOT/(name+'.mp4')
    adb('shell','rm','-f',remote)
    start=time.monotonic();rec=subprocess.Popen(['adb','shell','screenrecord','--bit-rate','18000000','--time-limit','5',remote])
    try:
        time.sleep(1.2)
        dispatch=time.monotonic()-start
        if gesture in ('hold','drag'):
            adb('shell','input','swipe',x,y,x2,y2,duration)
        else:adb('shell','input','tap',x,y)
        rec.wait(timeout=15)
        if rec.returncode:raise RuntimeError('screenrecord failed')
    finally:
        if rec.poll() is None:rec.terminate();rec.wait(timeout=5)
    adb('pull',remote,local)
    after_xml,after_state=wait_state(after_states)
    (ROOT/(name+'-after.xml')).write_text(after_xml);screen(after)
    info=json.loads(subprocess.check_output(['ffprobe','-v','error','-select_streams','v:0','-show_streams','-show_frames','-of','json',local]))
    (ROOT/(name+'-ffprobe.json')).write_text(json.dumps(info,indent=2))
    frames=info['frames'];stream=info['streams'][0]
    if len(frames)<3:raise RuntimeError('Insufficient raw native video samples')
    meta={'clip':local.name,'sha256':digest(local),'componentId':component_id or name.split('-')[0],'variant':variant,
          'theme':'light','reducedMotion':False,'gesture':gesture,'transition':transition or name.split('-',1)[1],
          'gestureDurationMs':duration,'sourceRun':os.environ['GITHUB_RUN_ID'],
          'captureHarnessCommit':os.environ.get('GITHUB_SHA'),'apkSourceRun':os.environ.get('SPAN_APK_SOURCE_RUN'),
          'apkSourceWorkflowHead':os.environ.get('SPAN_APK_SOURCE_HEAD'),
          'gestureDispatchSecondsAfterHostRecordStart':dispatch,'gestureBoundsPx':b,
          'gestureStartPx':[x,y],'gestureEndPx':[x2,y2],'geometryBasis':geometry_basis,
          'sliderTrackBoundsPx':track,'sliderVisualTrackBoundsPx':visual_track,'relatedBoundsBeforePx':support_bounds(before_xml),
          'relatedBoundsAfterPx':support_bounds(after_xml),'widthPx':stream['width'],'heightPx':stream['height'],
          'avgFrameRate':stream['avg_frame_rate'],'rFrameRate':stream['r_frame_rate'],
          'sourceCommit':source_commit,'fixture':fixture,
          'platform':'android-emulator','density':density_info,'sdk':adb('shell','getprop','ro.build.version.sdk'),
          'before':before.name,'after':after.name,'beforeSha256':digest(before),'afterSha256':digest(after),
          'assertedBefore':before_state,'assertedAfter':after_state,'rawFrames':len(frames),
          'captureMethod':'Original Android screenrecord VFR; no held, interpolated or normalized frames'}
    (ROOT/(name+'.json')).write_text(json.dumps(meta,indent=2));print(json.dumps(meta),flush=True)
    return meta

def main():
    adb('shell','input','keyevent','KEYCODE_WAKEUP')
    adb('shell','wm','dismiss-keyguard')
    adb('shell','cmd','uimode','night','no')
    print('Native launch:',adb('shell','am','start','-W','-n','dev.span.motionref/.MainActivity'),flush=True)
    wait_state(['Button state: Count 0'])
    videos=[]
    button_hold=['button-press','motion button','hold',350,['Button state: Count 0'],['Button state: Count 1'],'primary',None]
    hold_outcome='not-attempted'
    try:
        videos.append(capture(*button_hold))
        hold_outcome='actual hold activated once'
    except RuntimeError:
        if not (ROOT/'button-press.mp4').is_file():raise
        # A prior real RN hold left Count 0 unchanged. Re-assert the actual
        # state before a distinct tap. Never label a tap as a matching hold.
        wait_state(['Button state: Count 0'])
        hold_outcome='actual hold did not activate; unpaired hold diagnostic retained'
        for file in ROOT.glob('button-press-*'):
            file.rename(file.with_name(file.name.replace('button-press-','button-hold-no-activation-',1)))
        raw=ROOT/'button-press.mp4'
        if raw.exists():raw.rename(ROOT/'button-hold-no-activation.mp4')
        for suffix in ('state.xml','screen.png'):
            diagnostic=ROOT/('failure-'+suffix)
            if diagnostic.exists():diagnostic.rename(ROOT/('button-hold-no-activation-'+suffix))
        videos.append(capture('button-press','motion button','tap',0,['Button state: Count 0'],['Button state: Count 1'],'primary'))
    plan=[
      ('switch-select','motion switch','hold',350,['Switch state: Off'],['Switch state: On'],'default',None),
      ('switch-deselect','motion switch','hold',350,['Switch state: On'],['Switch state: Off'],'default',None),
      ('slider-increase','motion slider thumb','drag',400,['Slider state: 25'],['Slider state: 74','Slider state: 75','Slider state: 76'],'horizontal','right'),
      ('slider-decrease','motion slider thumb','drag',400,['Slider state: 74','Slider state: 75','Slider state: 76'],['Slider state: 24','Slider state: 25','Slider state: 26'],'horizontal','left'),
      ('tabs-long','motion tab long','tap',0,['Tabs state: Short'],['Tabs state: Longer label'],'primary',None),
      ('tabs-short','motion tab short','tap',0,['Tabs state: Longer label'],['Tabs state: Short'],'primary',None),
      ('select-open','motion select','tap',0,['Select state: Closed One'],['motion option two'],'popover',None),
      ('select-choose','motion option two','tap',0,['motion option two'],['Select state: Closed Two'],'popover',None),
    ]
    videos.extend(capture(*case) for case in plan)
    (ROOT/'manifest.json').write_text(json.dumps({'fixture':'motion-reference-v2','videos':videos,'missing':[],
        'buttonHoldOutcome':hold_outcome},indent=2))
if __name__=='__main__':main()
