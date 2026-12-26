"""Optical button only: real native direct tap before recording. Never navigate
to another shader surface, so this isolates input from route/GPU lifecycle."""
import json,os,pathlib,re,subprocess,time,hashlib,xml.etree.ElementTree as ET
OUT=pathlib.Path(os.environ['SPAN_GLASS_OUT']);OUT.mkdir(parents=True,exist_ok=True)
def adb(*a):return subprocess.check_output(['adb',*map(str,a)],text=True).strip()
def raw():
    for _ in range(5):
        try:
            adb('shell','rm','-f','/sdcard/span-optical.xml')
            adb('shell','uiautomator','dump','/sdcard/span-optical.xml')
            r=adb('shell','cat','/sdcard/span-optical.xml');ET.fromstring(r);return r
        except (ET.ParseError,subprocess.CalledProcessError):time.sleep(.5)
    raise RuntimeError('Actual hierarchy absent')
def find(r,label):
    for n in sorted(ET.fromstring(r).iter('node'),key=lambda n:n.get('clickable')!='true'):
        if label in (n.get('text') or '').splitlines()+(n.get('content-desc') or '').splitlines():
            b=list(map(int,re.findall(r'\d+',n.get('bounds',''))))
            if len(b)==4 and b[2]>b[0] and b[3]>b[1]:return b
def wait(label):
    for _ in range(10):
        try:
            r=raw();b=find(r,label)
            if b:return r,b
        except (RuntimeError,ET.ParseError,subprocess.CalledProcessError):pass
        time.sleep(.4)
    raise RuntimeError('Native actual target/state absent: '+label)
def screen(name):
    p=OUT/(name+'.png');p.write_bytes(subprocess.check_output(['adb','exec-out','screencap','-p']))
    return {'file':p.name,'sha256':hashlib.sha256(p.read_bytes()).hexdigest()}
def launch():
    adb('shell','input','keyevent','KEYCODE_HOME')
    adb('shell','am','force-stop','com.example.span_example')
    adb('shell','am','start','-W','--activity-new-task','--activity-clear-task','-n','com.example.span_example/.MainActivity')
    wait('glass-button');wait('Optical glass');wait('Glass status: Ready')
def action(name,record):
    launch();r,b=wait('Continue')
    (OUT/(name+'-before.xml')).write_text(r);before=screen(name+'-before')
    x,y=(b[0]+b[2])//2,(b[1]+b[3])//2
    remote='/sdcard/'+name+'.mp4';f=OUT/(name+'.mp4')
    if record:
        adb('shell','rm','-f',remote)
        rec=subprocess.Popen(['adb','shell','screenrecord','--bit-rate','4000000','--time-limit','6',remote]);time.sleep(1.2)
    adb('shell','input','tap',x,y)
    if record:
        rec.wait(timeout=15)
        if rec.returncode:raise RuntimeError('Native recording failed')
        adb('pull',remote,f)
    r,_=wait('Glass status: Pressed');wait('Optical glass')
    (OUT/(name+'-after.xml')).write_text(r);after=screen(name+'-after')
    result={'sourceCommit':os.environ['GITHUB_SHA'],'sourceRun':os.environ['GITHUB_RUN_ID'],'componentId':'glass-button',
          'nativeRendererTier':'liquid','gesture':'physical ADB tap','gestureBoundsPx':b,'pointPx':[x,y],
          'assertedBefore':'Glass status: Ready','assertedAfter':'Glass status: Pressed','before':before,'after':after}
    if record:
        result['video']=f.name;result['sha256']=hashlib.sha256(f.read_bytes()).hexdigest()
    (OUT/(name+'.json')).write_text(json.dumps(result,indent=2));return result
adb('shell','cmd','uimode','night','no')
entries=[action('direct-optical-tap',False)]
(OUT/'manifest.json').write_text(json.dumps(entries,indent=2))
entries.append(action('recorded-optical-tap',True))
(OUT/'manifest.json').write_text(json.dumps(entries,indent=2))
