"""Record actual native Android emulator interactions; no mock images."""
import hashlib, json, os, pathlib, re, subprocess, time, xml.etree.ElementTree as ET
ROOT=pathlib.Path('kotlin-motion-cadence-evidence')
ROOT.mkdir(parents=True,exist_ok=True)
def adb(*args): return subprocess.check_output(['adb',*map(str,args)],text=True).strip()
def bounds(label):
    adb('shell','rm','-f','/sdcard/span-motion.xml')
    dumped=adb('shell','uiautomator','dump','/sdcard/span-motion.xml')
    if 'ERROR' in dumped:raise RuntimeError('UIAutomator dump: '+dumped)
    xml=adb('shell','cat','/sdcard/span-motion.xml')
    for node in ET.fromstring(xml).iter('node'):
        if label in (node.get('text'),node.get('content-desc')):
            return [int(i) for i in re.findall(r'\d+',node.get('bounds',''))]
    raise RuntimeError("Actual component accessibility node missing: "+label)
def command_point(bb): return ((bb[0]+bb[2])//2,(bb[1]+bb[3])//2)
def marker_bounds():
    logs=adb('logcat','-d','-s','SpanCadence:I','*:S')
    matches=re.findall(r'SpanCadence\s*:\s*bounds (\d+) (\d+) (\d+) (\d+)',logs)
    if not matches:raise RuntimeError('Actual cadence witness geometry not logged')
    x,y,w,h=map(int,matches[-1]);return [x,y,x+w,y+h]
def snapshot(path):path.write_bytes(subprocess.check_output(['adb','exec-out','screencap','-p']))
def toggle_marker(enabled):
    result=adb('shell','am','broadcast','-a','dev.span.catalog.CADENCE','--ez','enabled','true' if enabled else 'false')
    if 'Broadcast completed' not in result:raise RuntimeError('Cadence witness broadcast failed: '+result)
def capture(name,label,gesture='tap'):
    b=bounds(label); x,y=command_point(b)
    marker=marker_bounds()
    before=ROOT/(name+'-before.png');after=ROOT/(name+'-after.png');snapshot(before)
    remote='/sdcard/'+name+'.mp4'; local=ROOT/(name+'.mp4')
    adb('shell','rm','-f',remote)
    toggle_marker(True)
    time.sleep(.25)
    if 'active true' not in adb('logcat','-d','-s','SpanCadence:I','*:S'):raise RuntimeError('Actual witness did not activate')
    started=time.monotonic()
    rec=subprocess.Popen(['adb','shell','screenrecord','--bit-rate','18000000','--time-limit','5',remote])
    try:
        time.sleep(1.2)
        dispatch=time.monotonic()-started
        if gesture=='hold':adb('shell','input','swipe',x,y,x,y,350)
        else:adb('shell','input','tap',x,y)
        rec.wait(timeout=15)
        if rec.returncode:raise RuntimeError("screenrecord failed")
    finally:
        if rec.poll() is None:rec.terminate();rec.wait(timeout=5)
        toggle_marker(False)
    adb('pull',remote,local)
    snapshot(after)
    probe=json.loads(subprocess.check_output(['ffprobe','-v','error','-select_streams','v:0','-show_streams','-show_frames','-of','json',local]))
    (ROOT/(name+'-ffprobe.json')).write_text(json.dumps(probe,indent=2))
    info=probe['streams'][0]
    if len(probe['frames'])<15:raise RuntimeError('Insufficient actual native cadence frames')
    if marker[0]<0 or marker[1]<0 or marker[2]>info['width'] or marker[3]>info['height']:raise RuntimeError('Cadence marker outside decoded screen bounds')
    if info.get('codec_type')!='video': raise RuntimeError('Native screenrecord did not produce a video stream')
    meta={'clip':local.name,'sha256':hashlib.sha256(local.read_bytes()).hexdigest(),
          'componentId':name.split('-')[0],'variant':'default' if name.startswith('accordion') else 'primary',
          'theme':'light','reducedMotion':False,'gesture':gesture,'transition':name.split('-',1)[1],
          'gestureDurationMs':350 if gesture=='hold' else 0,
          'sourceRun':os.getenv('GITHUB_RUN_ID'),'gestureDispatchSecondsAfterHostRecordStart':dispatch,
          'gestureBoundsPx':b,'widthPx':info['width'],'heightPx':info['height'],
          'avgFrameRate':info['avg_frame_rate'],'rFrameRate':info['r_frame_rate'],
          'sourceCommit':'c34e7943c63f4df9787bb3eae95d6ccf00dbe309','harnessCommit':os.getenv('GITHUB_SHA'),
          'fixture':'motion-reference-v1-cadence','captureCadenceMarker':True,'cadenceMarkerBoundsPx':marker,'markerSizeDp':8,'markerMarginDp':8,'markerNavigationInsetApplied':True,'markerBitOrder':'TL bit0,TR bit1,BL bit2,BR bit3; black=1 white=0',
          'beforeSha256':hashlib.sha256(before.read_bytes()).hexdigest(),'afterSha256':hashlib.sha256(after.read_bytes()).hexdigest(),'rawFrames':len(probe['frames']),'platform':'android-emulator',
          'density':adb('shell','wm','density'),'sdk':adb('shell','getprop','ro.build.version.sdk')}
    (ROOT/(name+'.json')).write_text(json.dumps(meta,indent=2))
    return meta
adb('shell','input','keyevent','KEYCODE_WAKEUP')
adb('shell','wm','dismiss-keyguard')
adb('shell','svc','power','stayon','true')
adb('logcat','-c')
adb('shell','cmd','uimode','night','no')
adb('shell','am','force-stop','dev.span.catalog')
print(adb('shell','am','start','-W','-n','dev.span.catalog/.MotionParityActivity'),flush=True)
time.sleep(1)
for i in range(25):
    try:
        bounds('motion accordion'); break
    except (RuntimeError, ET.ParseError, subprocess.CalledProcessError): time.sleep(1)
else:
    snapshot(ROOT/'fixture-launch-failure.png')
    (ROOT/'fixture-launch-logcat.txt').write_text(adb('logcat','-d','-t','200'))
    (ROOT/'fixture-launch-resumed.txt').write_text(adb('shell','dumpsys','activity','activities'))
    raise RuntimeError('Matched native Compose fixture did not launch; diagnostics preserved')
# Open -> close and select -> deselect each on real native controls, stable
# initial/final frames. 350ms same-position hold observes press transform too.
for name,label,gesture in [
    ('accordion-expand','motion accordion','tap'),
    ('accordion-collapse','motion accordion','tap'),
    ('checkbox-select','motion checkbox','hold'),
    ('checkbox-deselect','motion checkbox','hold')]:
    print(json.dumps(capture(name,label,gesture)))
