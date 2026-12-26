"""Capture actual Flutter glass hardware-rendered components on Android."""
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import time
import xml.etree.ElementTree as ET

out = Path(os.environ["SPAN_GLASS_OUT"])
out.mkdir(parents=True, exist_ok=True)
families = ['button','toolbar','tab-bar','navigation-bar','morphing-controls','sheet',
            'search-bar','segmented-control','slider','switch','menu','card']

def adb(*args):
    return subprocess.check_output(['adb',*map(str,args)], text=True).strip()

def read_nodes():
    for i in range(6):
        adb('shell','rm','-f','/sdcard/glass.xml')
        adb('shell','uiautomator','dump','/sdcard/glass.xml')
        try:return list(ET.fromstring(adb('shell','cat','/sdcard/glass.xml')).iter('node'))
        except (ET.ParseError,subprocess.CalledProcessError):time.sleep(.5)
    raise RuntimeError('Actual fresh native hierarchy unavailable')

def locate(label, nodes=None):
    for node in sorted(nodes if nodes is not None else read_nodes(), key=lambda n:n.get('clickable')!='true'):
        if any(label in (field or '').splitlines() for field in (node.get('text'),node.get('content-desc'))):
            b=list(map(int, re.findall(r'\d+',node.get('bounds',''))))
            if len(b)==4 and b[2]>b[0] and b[3]>b[1]:
                return b
    raise RuntimeError(f'Actual accessible node missing: {label}')

def tap(label):
    b=locate(label)
    adb('shell','input','tap',(b[0]+b[2])//2,(b[1]+b[3])//2)
    return b

def screenshot(name):
    path=out/(name+'.png')
    path.write_bytes(subprocess.check_output(['adb','exec-out','screencap','-p']))
    if path.stat().st_size < 10000 or path.read_bytes()[:8]!=b'\x89PNG\r\n\x1a\n':
        raise RuntimeError('Invalid native screenshot: '+name)
    return {'file':path.name,'sha256':hashlib.sha256(path.read_bytes()).hexdigest()}

def await_label(label):
    for i in range(12):
        try:
            locate(label)
            return
        except (RuntimeError, subprocess.CalledProcessError, ET.ParseError):
            time.sleep(.4)
    raise RuntimeError('Native page not reached: '+label)

def diagnostic(name):
    try:
        (out/(name+'.xml')).write_text(adb('shell','cat','/sdcard/glass.xml'))
        (out/(name+'-logcat.txt')).write_text(adb('logcat','-d','-s','flutter:I'))
        screenshot(name)
    except Exception as error: print('Diagnostic:',error,flush=True)

def restart():
    adb('shell','am','force-stop','com.example.span_example')
    adb('shell','am','start','-W','-n','com.example.span_example/.MainActivity')
    adb('shell','input','keyevent','KEYCODE_WAKEUP')
    adb('shell','wm','dismiss-keyguard')
    try:
        await_label('glass-button')
    except Exception:
        diagnostic('startup-failed')
        raise

def navigate(index):
    restart()
    for j in range(index):
        tap('Next glass demo')
        await_label('glass-'+families[j+1])

adb('shell','cmd','uimode','night','no')
restart()
manifest=[]
for index, family in enumerate(families):
    component='glass-'+family
    await_label(component)
    time.sleep(1.5)
    nodes=read_nodes()
    labels={node.get('text') or node.get('content-desc') for node in nodes}
    tier='liquid' if 'Optical glass' in labels else 'plain' if 'Translucent fallback' in labels else None
    if not tier:
        diagnostic(component+'-tier-missing')
        raise RuntimeError('Renderer capability label absent: '+component)
    entry={
        'id':component,'tier':tier,'sourceCommit':os.environ['GITHUB_SHA'],
        'sourceRun':os.environ['GITHUB_RUN_ID'],
        'screen':adb('shell','wm','size'),'density':adb('shell','wm','density'),
        'captureProfile':'Native emulator display 540x1200 at 210dpi, same logical dp; original actual pixels',
        'screenshot':screenshot(component),
    }
    (out/(component+'-baseline.xml')).write_text(adb('shell','cat','/sdcard/glass.xml'))
    manifest.append(entry)
    if index+1 < len(families): tap('Next glass demo')
(out/'manifest.json').write_text(json.dumps(manifest,indent=2))

# Attempt independent native interactions only after all baseline screenshots.
# Keep failed footage and final UI hierarchy for diagnosis, never count it as
# accepted evidence unless the expected real response is observed.
interactions={
    'button':(['Continue','Glass action'],'Pressed'),
    'morphing-controls':(['Join glass controls'],'Joined'),
    'card':(['Save collection'],'Saved'),
}
errors=[]
for family,(targets,result) in interactions.items():
    component='glass-'+family
    entry=manifest[families.index(family)]
    for attempt,target in enumerate(targets):
        try:
            navigate(families.index(family))
            time.sleep(1.5)
            b=locate(target)
            x,y=(b[0]+b[2])//2,(b[1]+b[3])//2
            remote='/sdcard/'+component+'.mp4'
            local=out/(component+('-attempt-'+str(attempt+1) if attempt else '')+'.mp4')
            adb('shell','rm','-f',remote)
            proc=subprocess.Popen(['adb','shell','screenrecord','--size','540x1200','--bit-rate','4000000','--time-limit','5',remote])
            time.sleep(1.3)
            print(component, target,'native target',b,'gesture',x,y,flush=True)
            adb('shell','input','tap',x,y)
            proc.wait(timeout=15)
            if proc.returncode: raise RuntimeError('Native screen recording failed')
            adb('pull',remote,local)
            try:
                await_label(result)
            except Exception:
                diagnostic(component+'-failed-'+str(attempt+1))
                raise
            meta=json.loads(subprocess.check_output(['ffprobe','-v','error','-show_streams','-of','json',str(local)]))['streams'][0]
            entry['interaction']={
                'target':target,'result':result,'gestureBoundsPx':b,
                'video':local.name,'sha256':hashlib.sha256(local.read_bytes()).hexdigest(),
                'widthPx':meta['width'],'heightPx':meta['height'],'avgFrameRate':meta['avg_frame_rate'],
                'after':screenshot(component+'-after'),
            }
            break
        except Exception as error:
            diagnostic(component+'-diagnostic-'+str(attempt+1))
            print(component,'attempt',attempt+1,error,flush=True)
    if 'interaction' not in entry: errors.append(component)
    (out/'manifest.json').write_text(json.dumps(manifest,indent=2))
print(json.dumps({'glassScreens':len(manifest),'tiers':sorted({m['tier'] for m in manifest}),
    'recordings':sum('interaction' in m for m in manifest),'unverifiedInteractions':errors}))
if errors: raise RuntimeError('Native interactions unverified: '+', '.join(errors))
assert len(manifest)==12
