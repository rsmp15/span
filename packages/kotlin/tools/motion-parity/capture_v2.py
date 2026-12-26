"""Span Kotlin native Android fixture v2: record real controls and verify displayed states."""
import hashlib,json,os,pathlib,re,subprocess,time,xml.etree.ElementTree as ET
P=pathlib.Path;ROOT=P(os.getenv('SPAN_KOTLIN_OUT','kotlin-motion-evidence-v2'));ROOT.mkdir(parents=True,exist_ok=True)

def adb(*args):return subprocess.check_output(['adb',*map(str,args)],text=True).strip()
def digest(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def snapshot():
    adb('shell','uiautomator','dump','/sdcard/span-motion-v2.xml')
    return adb('shell','cat','/sdcard/span-motion-v2.xml')
def get_nodes(xml):return list(ET.fromstring(xml).iter('node'))
def find_node(xml,label):
    nodes=get_nodes(xml)
    direct=next((n for n in nodes if label in (n.get('text'),n.get('content-desc'))),None)
    return direct if direct is not None else next((n for n in nodes if label in [v.strip() for v in (n.get('content-desc') or '').split(',')]),None)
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
    end=time.monotonic()+timeout;latest=''
    while time.monotonic()<end:
        try:
            xml=snapshot();latest=xml;actual=match_state(xml,expected)
            if actual:return xml,actual
        except (ET.ParseError,subprocess.CalledProcessError):pass
        time.sleep(.4)
    states=[n.get('content-desc') for n in get_nodes(latest) if ' state: ' in (n.get('content-desc') or '')] if latest else []
    raise RuntimeError('Native state not observed: '+str(expected)+'; actual headers '+str(states))
def screen(path):
    path.write_bytes(subprocess.check_output(['adb','exec-out','screencap','-p']))
def center(b):return ((b[0]+b[2])//2,(b[1]+b[3])//2)
def support_bounds(xml):
    labels=['motion button','motion switch','motion slider track','motion slider thumb','motion tab short','motion tab long','motion select','motion option one','motion option two']
    result={}
    for label in labels:
        if find_node(xml,label) is not None:
            try:result[label]=bounds(xml,label)
            except RuntimeError:pass
    if 'motion slider thumb' not in result and find_node(xml,'Slider thumb') is not None:
        result['motion slider thumb']=bounds(xml,'Slider thumb')
    return result

def capture(name,label,gesture,duration,before_states,after_states,variant,extra=None):
    before_xml,before_state=wait_state(before_states)
    density_info=adb('shell','wm','density');density=float(re.findall(r'density:\s*(\d+)',density_info)[-1])/160
    size=adb('shell','wm','size');width_px=int(re.findall(r'(\d+)x\d+',size)[-1])
    track=None
    if gesture=='drag':
        track=bounds(before_xml,'motion slider track')
        # Android slider exposes extra accessibility touch area outside the actual 20dp-inset fixture.
        # Match the measured full-width button (same exact fixture column) to determine visual track width.
        full_width=bounds(before_xml,'motion button')
        visual_track=[full_width[0],track[1],full_width[2],track[3]]
        visual_width=visual_track[2]-visual_track[0]
        # Material Slider may merge its custom child into the progress semantics.
        # In that case use observed track bounds + exact 28dp rendered knob size,
        # and starting value from the actual native header. Record this basis.
        thumb_label='Slider thumb'
        observed_thumb=bounds(before_xml,thumb_label) if find_node(before_xml,thumb_label) is not None else None
        if observed_thumb is not None and observed_thumb[2]-observed_thumb[0] <= density*55:
            b=observed_thumb
            x,y=center(b); thumb_width=b[2]-b[0]
            geometry_basis='observed native thumb and full-width fixture button bounds; Material slider accessibility track is wider than rendered track'
        else:
            thumb_width=28*density
            value=float(before_state.rsplit(' ',1)[-1])
            x=round(visual_track[0]+thumb_width/2+(visual_width-thumb_width)*value/100)
            y=round((track[1]+track[3])/2)
            b=[round(x-thumb_width/2),round(y-10*density),round(x+thumb_width/2),round(y+10*density)]
            geometry_basis='observed full-width fixture bounds + 28x20dp rendered knob, native slider value; inferred thumb ROI'
        x2=round(x+(visual_width-thumb_width)*(.5 if extra=='right' else -.5));y2=y
    else:
        b=bounds(before_xml,label);x,y=center(b);x2,y2=x,y;geometry_basis='observed target bounds'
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
    meta={'clip':local.name,'sha256':digest(local),'componentId':name.split('-')[0],'variant':variant,
          'theme':'light','reducedMotion':False,'gesture':gesture,'transition':name.split('-',1)[1],
          'gestureDurationMs':duration,'sourceRun':os.environ['GITHUB_RUN_ID'],
          'gestureDispatchSecondsAfterHostRecordStart':dispatch,'gestureBoundsPx':b,
          'gestureStartPx':[x,y],'gestureEndPx':[x2,y2],'geometryBasis':geometry_basis,
          'sliderTrackBoundsPx':track,'sliderVisualTrackBoundsPx':visual_track if gesture=='drag' else None,'relatedBoundsBeforePx':support_bounds(before_xml),
          'relatedBoundsAfterPx':support_bounds(after_xml),'widthPx':stream['width'],'heightPx':stream['height'],
          'avgFrameRate':stream['avg_frame_rate'],'rFrameRate':stream['r_frame_rate'],
          'sourceCommit':os.environ['GITHUB_SHA'],'referenceSourceCommit':'13a45304e1996711ab0dc15f700d24d2027a5b6a','fixture':'motion-reference-v2',
          'platform':'android-emulator','density':density_info,'sdk':adb('shell','getprop','ro.build.version.sdk'),
          'before':before.name,'after':after.name,'beforeSha256':digest(before),'afterSha256':digest(after),
          'assertedBefore':before_state,'assertedAfter':after_state,'rawFrames':len(frames),
          'captureMethod':'Original Android screenrecord VFR; no held, interpolated or normalized frames'}
    (ROOT/(name+'.json')).write_text(json.dumps(meta,indent=2));print(json.dumps(meta),flush=True)
    return meta

def main():
    adb('shell','cmd','uimode','night','no')
    adb('shell','am','force-stop','dev.span.catalog')
    adb('shell','am','start','-W','-n','dev.span.catalog/.MotionParityActivity','--es','fixture','motion-reference-v2')
    wait_state(['Button state: Count 0'])
    plan=[
      ('button-press','motion button','hold',350,['Button state: Count 0'],['Button state: Count 1'],'primary',None),
      ('switch-select','motion switch','hold',350,['Switch state: Off'],['Switch state: On'],'default',None),
      ('switch-deselect','motion switch','hold',350,['Switch state: On'],['Switch state: Off'],'default',None),
      ('slider-increase','motion slider thumb','drag',400,['Slider state: 25'],['Slider state: 74','Slider state: 75','Slider state: 76'],'horizontal','right'),
      ('slider-decrease','motion slider thumb','drag',400,['Slider state: 74','Slider state: 75','Slider state: 76'],['Slider state: 24','Slider state: 25','Slider state: 26'],'horizontal','left'),
      ('tabs-long','motion tab long','tap',0,['Tabs state: Short'],['Tabs state: Longer label'],'primary',None),
      ('tabs-short','motion tab short','tap',0,['Tabs state: Longer label'],['Tabs state: Short'],'primary',None),
      ('select-open','motion select','tap',0,['Select state: Closed One'],['motion option two'],'popover',None),
      ('select-choose','motion option two','tap',0,['motion option two'],['Select state: Closed Two'],'popover',None),
    ]
    videos=[capture(*case) for case in plan]
    (ROOT/'manifest.json').write_text(json.dumps({'fixture':'motion-reference-v2','videos':videos,'missing':[]},indent=2))
if __name__=='__main__':main()
