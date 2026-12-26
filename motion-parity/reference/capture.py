"""Record actual native Android emulator interactions; no mock images."""
import hashlib, json, os, pathlib, re, subprocess, time, xml.etree.ElementTree as ET
import cv2,numpy as np
ROOT=pathlib.Path('motion-parity/evidence')
ROOT.mkdir(parents=True,exist_ok=True)
def adb(*args): return subprocess.check_output(['adb',*map(str,args)],text=True).strip()
def native_xml():
    adb('shell','uiautomator','dump','/sdcard/span-motion.xml')
    return adb('shell','cat','/sdcard/span-motion.xml')
def label_matches(node,label):
    if label in (node.get('text'),node.get('content-desc')):return True
    return label in ('motion checkbox','cadence witness control') and (node.get('content-desc') or '').startswith(label+',')
def bounds(label):
    xml=native_xml()
    for node in ET.fromstring(xml).iter('node'):
        if label_matches(node,label):
            return [int(i) for i in re.findall(r'\d+',node.get('bounds',''))]
    raise RuntimeError("Actual component accessibility node missing: "+label)
def command_point(bb): return ((bb[0]+bb[2])//2,(bb[1]+bb[3])//2)
def current_state(name,xml):
    nodes=list(ET.fromstring(xml).iter('node'))
    if name.startswith('accordion'):
        visible=any('motion content visible' in (n.get('text'),n.get('content-desc')) for n in nodes)
        return 'expanded' if visible else 'collapsed'
    checkbox=next(n for n in nodes if label_matches(n,'motion checkbox'))
    checked=checkbox.get('checked')
    if checkbox.get('checkable')!='true' or checked not in ('true','false'):
        raise RuntimeError('Missing actual checkbox checkable state')
    return 'selected' if checked=='true' else 'unselected'
def screenshot(path):path.write_bytes(subprocess.check_output(['adb','exec-out','screencap','-p']))
def witness_changes(bb):
    x1,y1,x2,y2=bb;patterns=set()
    for _ in range(5):
        frame=cv2.imdecode(np.frombuffer(subprocess.check_output(['adb','exec-out','screencap','-p']),np.uint8),cv2.IMREAD_COLOR)
        roi=frame[y1:y2,x1:x2];h,w=roi.shape[:2]
        values=[]
        for yy,xx in ((0,0),(0,1),(1,0),(1,1)):
            cell=roi[round((yy*.5+.12)*h):round((yy*.5+.38)*h),round((xx*.5+.12)*w):round((xx*.5+.38)*w)]
            values.append(int(cell.mean()<100))
        patterns.add(tuple(values));time.sleep(.08)
    return len(patterns)>1
def capture(name,label,gesture='tap'):
    expected={'accordion-expand':('collapsed','expanded'),'accordion-collapse':('expanded','collapsed'),
              'checkbox-select':('unselected','selected'),'checkbox-deselect':('selected','unselected')}[name]
    beforexml=native_xml();beforestate=current_state(name,beforexml)
    if beforestate!=expected[0]:raise RuntimeError(f'Native initial state {name}: {beforestate}')
    before=ROOT/(name+'-before.png');after=ROOT/(name+'-after.png')
    screenshot(before);(ROOT/(name+'-before.xml')).write_text(beforexml)
    b=bounds(label); x,y=command_point(b)
    control=bounds('cadence witness control');cx,cy=command_point(control)
    density=adb('shell','wm','density')
    scale=float(re.findall(r'density:\s*(\d+)',density)[-1])/160
    witness_bounds=[round(cx-4*scale),round(cy-4*scale),round(cx+4*scale),round(cy+4*scale)]
    adb('shell','input','tap',cx,cy);time.sleep(.4)
    if not witness_changes(witness_bounds):
        adb('shell','input','tap',cx,cy)
        raise RuntimeError('Actual cadence witness did not change before native capture')
    remote='/sdcard/'+name+'.mp4'; local=ROOT/(name+'.mp4')
    adb('shell','rm','-f',remote)
    started=time.monotonic()
    rec=subprocess.Popen(['adb','shell','screenrecord','--bit-rate','18000000','--time-limit','5',remote])
    time.sleep(1.2)
    dispatch=time.monotonic()-started
    if gesture=='hold':
        adb('shell','input','swipe',x,y,x,y,350)
    else:
        adb('shell','input','tap',x,y)
    rec.wait(timeout=15)
    adb('shell','input','tap',cx,cy);time.sleep(.4)
    if rec.returncode: raise RuntimeError("screenrecord failed")
    if witness_changes(witness_bounds):raise RuntimeError('Actual cadence witness did not pause for native accessibility state')
    adb('pull',remote,local)
    afterxml=native_xml();afterstate=current_state(name,afterxml)
    if afterstate!=expected[1]:raise RuntimeError(f'Native final state {name}: {afterstate}')
    screenshot(after);(ROOT/(name+'-after.xml')).write_text(afterxml)
    info=json.loads(subprocess.check_output(['ffprobe','-v','error','-show_streams','-of','json',local]))['streams'][0]
    width,height=info['width'],info['height']
    meta={'clip':local.name,'sha256':hashlib.sha256(local.read_bytes()).hexdigest(),
          'componentId':name.split('-')[0],'variant':'default' if name.startswith('accordion') else 'primary',
          'theme':'light','reducedMotion':False,'gesture':gesture,'transition':name.split('-',1)[1],
          'gestureDurationMs':350 if gesture=='hold' else 0,
          'sourceRun':os.getenv('GITHUB_RUN_ID'),'gestureDispatchSecondsAfterHostRecordStart':dispatch,
          'gestureBoundsPx':b,'widthPx':info['width'],'heightPx':info['height'],
          'avgFrameRate':info['avg_frame_rate'],'rFrameRate':info['r_frame_rate'],
          'sourceCommit':'13a45304e1996711ab0dc15f700d24d2027a5b6a',
          'fixture':'motion-reference-v1-cadence','platform':'android-emulator',
          'density':density,'sdk':adb('shell','getprop','ro.build.version.sdk'),
          'captureCadenceMarker':True,'cadenceWitnessBoundsPx':witness_bounds,'cadenceControlBoundsPx':control,
          'cadenceWitnessNote':'Four 4dp binary cells, centered in actual observed fixture control; active verified by actual native screenshot change during capture only, paused for accessibility state',
          'assertedBefore':beforestate,'assertedAfter':afterstate,'before':before.name,'after':after.name,
          'beforeSha256':hashlib.sha256(before.read_bytes()).hexdigest(),'afterSha256':hashlib.sha256(after.read_bytes()).hexdigest()}
    (ROOT/(name+'.json')).write_text(json.dumps(meta,indent=2))
    return meta
adb('shell','cmd','uimode','night','no')
adb('shell','am','start','-W','-n','dev.span.motionref/.MainActivity')
for i in range(25):
    try:
        bounds('motion accordion'); break
    except (RuntimeError, ET.ParseError, subprocess.CalledProcessError): time.sleep(1)
else: raise RuntimeError('Reference UI did not launch')
# Open -> close and select -> deselect each on real native controls, stable
# initial/final frames. 350ms same-position hold observes press transform too.
for name,label,gesture in [
    ('accordion-expand','motion accordion','tap'),
    ('accordion-collapse','motion accordion','tap'),
    ('checkbox-select','motion checkbox','hold'),
    ('checkbox-deselect','motion checkbox','hold')]:
    print(json.dumps(capture(name,label,gesture)))
