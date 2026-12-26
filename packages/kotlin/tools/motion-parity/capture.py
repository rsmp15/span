"""Record actual native Android emulator interactions; no mock images."""
import hashlib, json, os, pathlib, re, subprocess, time, xml.etree.ElementTree as ET
ROOT=pathlib.Path('kotlin-motion-evidence')
ROOT.mkdir(parents=True,exist_ok=True)
def adb(*args): return subprocess.check_output(['adb',*map(str,args)],text=True).strip()
def bounds(label):
    adb('shell','uiautomator','dump','/sdcard/span-motion.xml')
    xml=adb('shell','cat','/sdcard/span-motion.xml')
    for node in ET.fromstring(xml).iter('node'):
        if label in (node.get('text'),node.get('content-desc')):
            return [int(i) for i in re.findall(r'\d+',node.get('bounds',''))]
    raise RuntimeError("Actual component accessibility node missing: "+label)
def command_point(bb): return ((bb[0]+bb[2])//2,(bb[1]+bb[3])//2)
def capture(name,label,gesture='tap'):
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
    info=json.loads(subprocess.check_output(['ffprobe','-v','error','-show_streams','-of','json',local]))['streams'][0]
    if info.get('codec_type')!='video': raise RuntimeError('Native screenrecord did not produce a video stream')
    meta={'clip':local.name,'sha256':hashlib.sha256(local.read_bytes()).hexdigest(),
          'componentId':name.split('-')[0],'variant':'default' if name.startswith('accordion') else 'primary',
          'theme':'light','reducedMotion':False,'gesture':gesture,'transition':name.split('-',1)[1],
          'gestureDurationMs':350 if gesture=='hold' else 0,
          'sourceRun':os.getenv('GITHUB_RUN_ID'),'gestureDispatchSecondsAfterHostRecordStart':dispatch,
          'gestureBoundsPx':b,'widthPx':info['width'],'heightPx':info['height'],
          'avgFrameRate':info['avg_frame_rate'],'rFrameRate':info['r_frame_rate'],
          'sourceCommit':os.getenv('GITHUB_SHA'),
          'fixture':'motion-reference-v1','platform':'android-emulator',
          'density':adb('shell','wm','density'),'sdk':adb('shell','getprop','ro.build.version.sdk')}
    (ROOT/(name+'.json')).write_text(json.dumps(meta,indent=2))
    return meta
adb('shell','cmd','uimode','night','no')
adb('shell','am','force-stop','dev.span.catalog')
adb('shell','am','start','-W','-n','dev.span.catalog/.MotionParityActivity')
for i in range(25):
    try:
        bounds('motion accordion'); break
    except (RuntimeError, ET.ParseError, subprocess.CalledProcessError): time.sleep(1)
else: raise RuntimeError('Matched native Compose fixture did not launch')
# Open -> close and select -> deselect each on real native controls, stable
# initial/final frames. 350ms same-position hold observes press transform too.
for name,label,gesture in [
    ('accordion-expand','motion accordion','tap'),
    ('accordion-collapse','motion accordion','tap'),
    ('checkbox-select','motion checkbox','hold'),
    ('checkbox-deselect','motion checkbox','hold')]:
    print(json.dumps(capture(name,label,gesture)))
