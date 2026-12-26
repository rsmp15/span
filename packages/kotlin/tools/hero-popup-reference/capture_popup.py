"""Native Android fixture v2: record real controls and verify displayed states."""
import base64,hashlib,json,os,pathlib,re,subprocess,time,xml.etree.ElementTree as ET
P=pathlib.Path;ROOT=P(os.getenv('SPAN_REFERENCE_OUT','motion-parity/evidence-popup'));ROOT.mkdir(parents=True,exist_ok=True)

def adb(*args):return subprocess.check_output(['adb',*map(str,args)],text=True).strip()
def digest(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def sdk_call(action,x=None,y=None,duration=None):
    args=['shell','am','instrument','-w','-r','-e','action',action]
    if x is not None:args+=['-e','x',str(x),'-e','y',str(y),'-e','duration',str(duration)]
    output=subprocess.check_output(['adb',*args,'dev.span.nativecapture/.CaptureInstrumentation'],text=True,timeout=25).strip()
    result={}
    for line in output.splitlines():
        prefix='INSTRUMENTATION_RESULT: '
        if line.startswith(prefix):
            key,sep,value=line[len(prefix):].partition('=')
            if sep and key.startswith('span_'):result[key]=value
    if 'span_capture_error' in result:raise RuntimeError('Actual SDK instrumentation: '+result['span_capture_error'])
    if 'INSTRUMENTATION_CODE: -1' not in output:raise RuntimeError('Actual fixture instrumentation failed: '+output[-1400:])
    return result
def snapshot():
    if os.environ.get('SPAN_NATIVE_SDK_DUMP')=='1':
        result=sdk_call('dump')
        if 'span_xml_base64' not in result:raise RuntimeError('No actual SDK XML returned')
        return base64.b64decode(result['span_xml_base64']).decode('utf-8')
    adb('shell','uiautomator','dump','/sdcard/span-motion-popup.xml')
    return adb('shell','cat','/sdcard/span-motion-popup.xml')
def get_nodes(xml):return [n for n in ET.fromstring(xml).iter('node') if n.get('visible-to-user','true')=='true']
def find_node(xml,label):
    nodes=get_nodes(xml)
    exact=next((n for n in nodes if label in (n.get('text'),n.get('content-desc'))),None)
    if exact is not None:return exact
    # Actual Android RN accessibility appends localized value to Switch and
    # Slider target descriptions (e.g. "motion slider thumb, 25"). State
    # assertions remain exact and are never accepted by prefix matching.
    if label in ('motion switch','motion slider thumb','motion option one','motion option two','radio a','radio b','First option','Second option'):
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
    labels=['motion button','motion switch','motion slider track','motion slider thumb','motion tab short','motion tab long','motion select','motion option one','motion option two','radio a','radio b','Open popover','Popover content','Close popover','Open menu','First option','Second option','Open dialog','Dialog surface','Close dialog','motion beui checkbox','Motion accordion probe','Motion follower','Add to cart','Add one','Remove one','Remove from cart']
    result={}
    for label in labels:
        if find_node(xml,label) is not None:
            try:result[label]=bounds(xml,label)
            except RuntimeError:pass
    return result

def capture(name,label,gesture,duration,before_states,after_states,variant,extra=None,*,component_id=None,transition=None,fixture='motion-reference-v2',source_commit=None):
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
    elif gesture=='vertical-drag':
        y2=round(y+int(extra)*density)
        geometry_basis='observed text center and exact logical downward travel'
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
            # No repeated MOVE events between stationary positions.
            touch_result=sdk_call('hold',x,y,duration)
        elif gesture in ('hold','drag','vertical-drag'):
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
          'sourceCommit':'89028100d758778a82bb92db1cf066f6c714a6dc','fixture':fixture,
          'platform':'android-emulator','density':density_info,'sdk':adb('shell','getprop','ro.build.version.sdk'),
          'before':before.name,'after':after.name,'beforeSha256':digest(before),'afterSha256':digest(after),
          'assertedBefore':before_state,'assertedAfter':after_state,'rawFrames':len(frames),
          'captureMethod':'Original Android screenrecord VFR; no held, interpolated or normalized frames'}
    (ROOT/(name+'.json')).write_text(json.dumps(meta,indent=2));print(json.dumps(meta),flush=True)
    return meta

def main():
    adb('shell','input','keyevent','KEYCODE_WAKEUP')
    adb('shell','wm','dismiss-keyguard')
    adb('shell','settings','put','global','stay_on_while_plugged_in','7')
    adb('shell','cmd','uimode','night','no')
    # Prior actual screenshot showed Pixel Launcher ANR blocking our source
    # fixture. Stop only that observed infrastructure package on disposable
    # CI emulator; never suppress or dismiss actual reference-app ANRs.
    if 'package:com.google.android.apps.nexuslauncher' in adb('shell','pm','list','packages','com.google.android.apps.nexuslauncher'):
        adb('shell','am','force-stop','com.google.android.apps.nexuslauncher')
    adb('shell','am','force-stop','dev.span.motionref')
    for package in ('com.google.android.googlesdksetup','com.google.android.apps.nexuslauncher'):
        if 'package:'+package in adb('shell','pm','list','packages',package):
            print('Stop observed disposable emulator infrastructure:',package,flush=True)
            adb('shell','am','force-stop',package)
    print('Native launch:',adb('shell','am','start','-W','-n','dev.span.catalog/.MotionParityActivity','--es','fixture','motion-popup-source-v1'),flush=True)
    wait_state(['Radio state: A'])
    plan=[
      ('radio-select','radio b','tap',0,['Radio state: A'],['Radio state: B'],'default',None,'select'),
      ('popover-open','Open popover','tap',0,['Popover state: Closed'],['Popover content'],'default',None,'open'),
      ('popover-dismiss','Close popover','tap',0,['Popover content'],['Popover state: Closed'],'default',None,'dismiss'),
      ('menu-open','Open menu','tap',0,['Menu state: Closed'],['Second option'],'default',None,'open'),
      ('menu-select','Second option','tap',0,['Second option'],['Menu state: Second'],'default',None,'select'),
      ('dialog-open','Open dialog','tap',0,['Dialog state: Closed'],['Dialog surface'],'default',None,'open'),
      ('dialog-short-return','Dialog surface','vertical-drag',350,['Dialog surface'],['Dialog surface'],'default','20','dialog-short-return'),
      ('dialog-long-dismiss','Dialog surface','vertical-drag',350,['Dialog surface'],['Dialog state: Closed'],'default','120','dialog-long-dismiss'),
    ]
    videos=[];missing=[]
    for case in plan:
        try:videos.append(capture(*case[:-1],transition=case[-1],fixture='motion-popup-source-v1'))
        except (RuntimeError,subprocess.SubprocessError,ET.ParseError) as err:
            missing.append({'id':case[0],'error':str(err)[:400]})
            print('Actual native capture failed',case[0],str(err),flush=True)
        (ROOT/'manifest.json').write_text(json.dumps({'fixture':'motion-popup-source-v1','videos':videos,'missing':missing},indent=2))
        if missing:raise RuntimeError('Actual state dependent native capture failed')
if __name__=='__main__':main()
