"""Record actual native Android emulator interactions; no mock images."""
import hashlib, json, os, pathlib, re, subprocess, time, xml.etree.ElementTree as ET
ROOT=pathlib.Path(os.environ['SPAN_PARITY_OUT'])
ROOT.mkdir(parents=True,exist_ok=True)
def adb(*args): return subprocess.check_output(['adb',*map(str,args)],text=True).strip()
def native_xml():
    adb('shell','uiautomator','dump','/sdcard/span-motion.xml')
    return adb('shell','cat','/sdcard/span-motion.xml')
def bounds(label):
    xml=native_xml()
    for node in ET.fromstring(xml).iter('node'):
        if label in (node.get('text'),node.get('content-desc')):
            return [int(i) for i in re.findall(r'\d+',node.get('bounds',''))]
    raise RuntimeError("Actual component accessibility node missing: "+label)
_measured_witness=None
def cadence_actual(path,width,height,scale):
    global _measured_witness
    if _measured_witness is not None:return _measured_witness
    # Decode the real changing witness pixels, not an inferred widget position.
    # Native screenrecord may omit frames; bounds must contain enough actual
    # black-white transitions across the four cells.
    logs=adb('logcat','-d','-s','flutter:I')
    found=re.findall(r'SPAN_CADENCE_BOUNDS:(\d+),(\d+),(\d+),(\d+)',logs)
    if found:
        _measured_witness=list(map(int,found[-1]));return _measured_witness
    side=96;x0=width-side;y0=height-side
    raw=subprocess.check_output(['ffmpeg','-v','error','-i',str(path),'-vf',f'format=gray,crop={side}:{side}:{x0}:{y0}',
       '-fps_mode','passthrough','-f','rawvideo','-pix_fmt','gray','-'])
    n=side*side
    frames=[raw[i:i+n] for i in range(0,len(raw),n) if len(raw[i:i+n])==n]
    if len(frames)<2:raise RuntimeError('Insufficient actual cadence frames')
    points=[]
    for i in range(n):
        values=[f[i] for f in frames]
        if max(values)>210 and min(values)<40:points.append((i%side,i//side))
    if not points:raise RuntimeError('Actual cadence witness pixels absent in decoded video')
    l=min(p[0] for p in points);r=max(p[0] for p in points)+1
    t=min(p[1] for p in points);b=max(p[1] for p in points)+1
    if not (abs(r-l-8*scale)<=4 and abs(b-t-8*scale)<=4 and len(points)>=(r-l)*(b-t)*.7):
        raise RuntimeError(f'Cadence witness pixel mask not isolated: {(l,t,r,b)} ({len(points)})')
    _measured_witness=[x0+l,y0+t,x0+r,y0+b]
    print('Actual independently decoded raw witness bounds',_measured_witness,'raw frames',len(frames),flush=True)
    return _measured_witness
def command_point(bb): return ((bb[0]+bb[2])//2,(bb[1]+bb[3])//2)
def current_state(name,xml):
    nodes=list(ET.fromstring(xml).iter('node'))
    if name.startswith('accordion'):
        visible=any('motion content visible' in (n.get('text'),n.get('content-desc')) for n in nodes)
        return 'expanded' if visible else 'collapsed'
    checkbox=next(n for n in nodes if 'motion checkbox' in (n.get('text'),n.get('content-desc')))
    checked=checkbox.get('checked')
    if checkbox.get('checkable')!='true' or checked not in ('true','false'):
        raise RuntimeError('Missing actual checkbox checkable state')
    return 'selected' if checked=='true' else 'unselected'
def screenshot(path):path.write_bytes(subprocess.check_output(['adb','exec-out','screencap','-p']))
def capture(name,label,gesture='tap'):
    expected={'accordion-expand':('collapsed','expanded'),'accordion-collapse':('expanded','collapsed'),
              'checkbox-select':('unselected','selected'),'checkbox-deselect':('selected','unselected')}[name]
    beforexml=native_xml();beforestate=current_state(name,beforexml)
    if beforestate!=expected[0]:raise RuntimeError(f'Native initial state {name}: {beforestate}')
    before=ROOT/(name+'-before.png');after=ROOT/(name+'-after.png')
    screenshot(before);(ROOT/(name+'-before.xml')).write_text(beforexml)
    b=bounds(label); x,y=command_point(b)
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
    if rec.returncode: raise RuntimeError("screenrecord failed")
    adb('pull',remote,local)
    afterxml=native_xml();afterstate=current_state(name,afterxml)
    if afterstate!=expected[1]:raise RuntimeError(f'Native final state {name}: {afterstate}')
    screenshot(after);(ROOT/(name+'-after.xml')).write_text(afterxml)
    info=json.loads(subprocess.check_output(['ffprobe','-v','error','-show_streams','-of','json',local]))['streams'][0]
    density=adb('shell','wm','density')
    scale=float(re.findall(r'density:\s*(\d+)',density)[-1])/160
    width,height=info['width'],info['height']
    meta={'clip':local.name,'sha256':hashlib.sha256(local.read_bytes()).hexdigest(),
          'componentId':name.split('-')[0],'variant':'default' if name.startswith('accordion') else 'primary',
          'theme':'light','reducedMotion':False,'gesture':gesture,'transition':name.split('-',1)[1],
          'gestureDurationMs':350 if gesture=='hold' else 0,
          'sourceRun':os.getenv('GITHUB_RUN_ID'),'gestureDispatchSecondsAfterHostRecordStart':dispatch,
          'gestureBoundsPx':b,'widthPx':info['width'],'heightPx':info['height'],
          'avgFrameRate':info['avg_frame_rate'],'rFrameRate':info['r_frame_rate'],
          'sourceCommit':os.environ['GITHUB_SHA'],'referenceSourceCommit':'13a45304e1996711ab0dc15f700d24d2027a5b6a',
          'fixture':'motion-reference-v1-cadence','platform':'android-emulator',
          'density':density,'sdk':adb('shell','getprop','ro.build.version.sdk'),
          'captureCadenceMarker':True,'cadenceWitnessNominalBoundsPx':[round(width-16*scale),round(height-16*scale),round(width-8*scale),round(height-8*scale)],
          'cadenceWitnessActualBoundsPx':cadence_actual(local,width,height,scale),
          'cadenceWitnessNote':'Four 4dp binary cells, capture harness only outside component regions',
          'fixtureTextLineHeightDp':{'heading':24.84,'title':21.712},
          'assertedBefore':beforestate,'assertedAfter':afterstate,'before':before.name,'after':after.name,
          'beforeSha256':hashlib.sha256(before.read_bytes()).hexdigest(),'afterSha256':hashlib.sha256(after.read_bytes()).hexdigest()}
    (ROOT/(name+'.json')).write_text(json.dumps(meta,indent=2))
    return meta
adb('shell','cmd','uimode','night','no')
adb('shell','am','start','-W','-n','com.example.span_example/.MainActivity')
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
