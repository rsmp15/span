"""Native Android fixture v2: record real controls and verify displayed states."""
import hashlib,json,os,pathlib,re,subprocess,time,xml.etree.ElementTree as ET
P=pathlib.Path;ROOT=P(os.getenv('SPAN_KOTLIN_OUT','kotlin-beui-evidence'));ROOT.mkdir(parents=True,exist_ok=True)

def adb(*args):return subprocess.check_output(['adb',*map(str,args)],text=True).strip()
def digest(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def snapshot():
    adb('shell','uiautomator','dump','/sdcard/span-motion-v2.xml')
    return adb('shell','cat','/sdcard/span-motion-v2.xml')
def get_nodes(xml):return list(ET.fromstring(xml).iter('node'))
def find_node(xml,label):
    return next((n for n in get_nodes(xml) if label in (n.get('text'),n.get('content-desc'))),None)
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
          'sourceCommit':source_commit,'referenceSourceCommit':'2398ef944a08417486b57e2882cb7d887a8b1c3e','harnessCommit':os.environ['GITHUB_SHA'],'fixture':fixture,
          'platform':'android-emulator','density':density_info,'sdk':adb('shell','getprop','ro.build.version.sdk'),
          'before':before.name,'after':after.name,'beforeSha256':digest(before),'afterSha256':digest(after),
          'assertedBefore':before_state,'assertedAfter':after_state,'rawFrames':len(frames),
          'captureMethod':'Original Android screenrecord VFR; no held, interpolated or normalized frames'}
    (ROOT/(name+'.json')).write_text(json.dumps(meta,indent=2));print(json.dumps(meta),flush=True)
    return meta

def main():
    adb('shell','input','keyevent','KEYCODE_WAKEUP')
    adb('shell','wm','dismiss-keyguard')
    adb('shell','svc','power','stayon','true')
    adb('shell','cmd','uimode','night','no')
    adb('shell','am','force-stop','dev.span.catalog')
    adb('shell','am','start','-W','-n','dev.span.catalog/.MotionParityActivity')
    wait_state(['Checkbox state: Unselected'])
    source='26abe0b5f903805bc54c7dada2cc3f8367ab9bb9'
    fixture='beui-motion-reference-v1'
    plan=[
      ('motion-checkbox','select','motion beui checkbox','hold',350,['Checkbox state: Unselected'],['Checkbox state: Selected'],'default'),
      ('motion-checkbox','deselect','motion beui checkbox','hold',350,['Checkbox state: Selected'],['Checkbox state: Unselected'],'default'),
      ('motion-bouncy-accordion','expand','Motion accordion probe','tap',0,['Accordion state: Collapsed'],['Accordion state: Expanded'],'default'),
      ('motion-bouncy-accordion','collapse','Motion accordion probe','tap',0,['Accordion state: Expanded'],['Accordion state: Collapsed'],'default'),
      ('motion-add-to-cart','add','Add to cart','tap',0,['Cart state: 0'],['Cart state: 1'],'default'),
      ('motion-add-to-cart','increment','Add one','tap',0,['Cart state: 1'],['Cart state: 2'],'default'),
      ('motion-add-to-cart','decrement','Remove one','tap',0,['Cart state: 2'],['Cart state: 1'],'default'),
      ('motion-add-to-cart','remove','Remove from cart','tap',0,['Cart state: 1'],['Cart state: 0'],'default'),
    ]
    videos=[]
    for cid,transition,label,gesture,duration,before,after,variant in plan:
        videos.append(capture(f'{cid}-{transition}',label,gesture,duration,before,after,variant,
                              component_id=cid,transition=transition,fixture=fixture,source_commit=source))
    (ROOT/'manifest.json').write_text(json.dumps({'fixture':fixture,'sourceCommit':source,'videos':videos,'missing':[]},indent=2))
if __name__=='__main__':main()
