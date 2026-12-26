"""Verify the actual complete Flutter Gallery APK and native representative actions."""
import hashlib,json,os,pathlib,re,subprocess,time,xml.etree.ElementTree as ET
OUT=pathlib.Path(os.environ['SPAN_AGGREGATE_OUT']);OUT.mkdir(parents=True,exist_ok=True)
def adb(*a):return subprocess.check_output(['adb',*map(str,a)],text=True,timeout=25).strip()
def get_xml():
    for _ in range(6):
        adb('shell','rm','-f','/sdcard/span-aggregate.xml')
        try:
            adb('shell','uiautomator','dump','/sdcard/span-aggregate.xml')
            s=adb('shell','cat','/sdcard/span-aggregate.xml');ET.fromstring(s);return s
        except (ET.ParseError,subprocess.CalledProcessError,subprocess.TimeoutExpired):time.sleep(.5)
    raise RuntimeError('No fresh Android accessibility tree')
def bounds(xml,label):
    for n in sorted(ET.fromstring(xml).iter('node'),key=lambda n:n.get('clickable')!='true'):
        if label in ((n.get('text') or '').splitlines()+(n.get('content-desc') or '').splitlines()):
            b=list(map(int,re.findall(r'\d+',n.get('bounds',''))))
            if len(b)==4 and b[2]>b[0] and b[3]>b[1]:return b
def wait(label):
    for _ in range(12):
        try:
            s=get_xml();b=bounds(s,label)
            if b:return s,b
        except (RuntimeError,ET.ParseError,subprocess.CalledProcessError):pass
        time.sleep(.5)
    raise RuntimeError('Actual native state absent: '+label)
def tap(label):
    _,b=wait(label);adb('shell','input','tap',(b[0]+b[2])//2,(b[1]+b[3])//2);return b
def screen(name):
    f=OUT/(name+'.png');f.write_bytes(subprocess.check_output(['adb','exec-out','screencap','-p']))
    return {'file':f.name,'sha256':hashlib.sha256(f.read_bytes()).hexdigest()}
def open_page(query,title,dark=False):
    adb('shell','am','force-stop','com.example.span_example')
    adb('shell','input','keyevent','KEYCODE_WAKEUP')
    adb('shell','wm','dismiss-keyguard')
    adb('shell','am','start','-W','-n','com.example.span_example/.MainActivity')
    s,_=wait('133 native Flutter component previews')
    if dark:
        tap('Dark theme');wait('Light theme');s,_=wait('133 native Flutter component previews')
    (OUT/('gallery-home-dark.xml' if dark else 'gallery-home.xml')).write_text(s);screen('gallery-home-dark' if dark else 'gallery-home')
    b=bounds(s,'Find a component')
    if not b:
        input_node=next((n for n in ET.fromstring(s).iter('node') if n.get('class')=='android.widget.EditText'),None)
        if input_node is None:raise RuntimeError('Gallery search has no accessible edit target')
        b=list(map(int,re.findall(r'\d+',input_node.get('bounds',''))))
    adb('shell','input','tap',(b[0]+b[2])//2,(b[1]+b[3])//2)
    adb('shell','input','text',query.replace(' ','%s'))
    tap(title)
    # Root label verifies that a real route, not the list row, is active.
    wait('Span · Flutter')
def capture(id,query,title,target,before,after,dark=False,component=None):
    open_page(query,title,dark)
    s,_=wait(before)
    if id.startswith('glass-'):wait('Translucent fallback')
    (OUT/(id+'-before.xml')).write_text(s);a=screen(id+'-before')
    _,b=wait(target);x=(b[0]+b[2])//2;y=(b[1]+b[3])//2
    remote='/sdcard/'+id+'.mp4';f=OUT/(id+'.mp4')
    adb('shell','rm','-f',remote)
    rec=subprocess.Popen(['adb','shell','screenrecord','--size','540x1200','--bit-rate','4000000','--time-limit','5',remote])
    time.sleep(1.2);adb('shell','input','tap',x,y);rec.wait(timeout=15)
    if rec.returncode:raise RuntimeError('Original native recording failed')
    adb('pull',remote,f);z,_=wait(after);(OUT/(id+'-after.xml')).write_text(z);c=screen(id+'-after')
    info=json.loads(subprocess.check_output(['ffprobe','-v','error','-show_streams','-of','json',str(f)]))['streams'][0]
    return {'componentId':component or id,'theme':'dark' if dark else 'light','sourceCommit':os.environ['GITHUB_SHA'],'sourceRun':os.environ['GITHUB_RUN_ID'],
      'gesture':'tap','gestureBoundsPx':b,'assertedBefore':before,'assertedAfter':after,
      'video':f.name,'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'widthPx':info['width'],'heightPx':info['height'],
      'before':a,'after':c,'captureMethod':'Original native Android display 540×1200/210dpi screenrecord, no generated frames',
      'verifiedRendererTier':'plain fallback' if id.startswith('glass-') else None}
if 'package:com.google.android.apps.nexuslauncher' in adb('shell','pm','list','packages','com.google.android.apps.nexuslauncher').splitlines():
    adb('shell','am','force-stop','com.google.android.apps.nexuslauncher')
adb('shell','cmd','uimode','night','no')
entries=[
  capture('number-stepper','number stepper','Number Stepper','Increase','Ready','Quantity 3'),
  capture('glass-button','glass button','Glass Button','Continue','Glass status: Ready','Glass status: Pressed'),
  capture('glass-button-dark','glass button','Glass Button','Continue','Glass status: Ready','Glass status: Pressed',dark=True,component='glass-button'),
  capture('motion-checkbox','motion checkbox','Motion Checkbox','Accept terms','Ready','Accepted'),
  capture('motion-bouncy-accordion','motion bouncy accordion','Motion Bouncy Accordion','Does it work in Flutter?','Ready','Expanded'),
]
(OUT/'manifest.json').write_text(json.dumps(entries,indent=2))
