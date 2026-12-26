"""Real device advanced showcase captures and native document picker check."""
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import time
import xml.etree.ElementTree as ET

out=Path(os.environ['SPAN_ADVANCED_OUT'])
out.mkdir(parents=True, exist_ok=True)
families=['autocomplete','combo-box','morph-tabs','number-stepper','progress-bar','progress-circle',
          'date-picker','flip-card','timeline','model-selector','chat-attachment','motion-parallax-carousel',
          'motion-stack-carousel','motion-swipe-actions','motion-draggable-card']

def adb(*args):
    return subprocess.check_output(['adb',*map(str,args)],text=True).strip()

def nodes():
    adb('shell','uiautomator','dump','/sdcard/advanced.xml')
    return list(ET.fromstring(adb('shell','cat','/sdcard/advanced.xml')).iter('node'))

def locate(label, tree=None):
    for node in tree if tree is not None else nodes():
        if any(label in (v or '').splitlines() for v in (node.get('text'),node.get('content-desc'))):
            b=list(map(int,re.findall(r'\d+',node.get('bounds',''))))
            if len(b)==4 and b[2]>b[0] and b[3]>b[1]:
                return b
    return None

def require(label, attempts=9):
    for _ in range(attempts):
        try:
            b=locate(label)
            if b: return b
        except (ET.ParseError,subprocess.CalledProcessError):
            pass
        time.sleep(.5)
    raise RuntimeError('Visible accessible node is missing: '+label)

def tap(label):
    b=require(label)
    adb('shell','input','tap',(b[0]+b[2])//2,(b[1]+b[3])//2)
    return b

def screenshot(name):
    f=out/(name+'.png')
    f.write_bytes(subprocess.check_output(['adb','exec-out','screencap','-p']))
    if len(f.read_bytes())<10000 or f.read_bytes()[:8]!=b'\x89PNG\r\n\x1a\n':
        raise RuntimeError('Invalid screencap '+name)
    return {'file':f.name,'sha256':hashlib.sha256(f.read_bytes()).hexdigest()}

def record_gesture(component,target,result,direction):
    b=require(target)
    remote='/sdcard/'+component+'.mp4'
    f=out/(component+'.mp4')
    adb('shell','rm','-f',remote)
    match=re.findall(r'(\d+)x(\d+)',adb('shell','wm','size'))[-1]
    width=int(match[0])
    y=(b[1]+b[3])//2
    x=(b[0]+b[2])//2
    if direction=='left': start=min(width-35,max(x,int(width*.75))); end=int(width*.2)
    else: start=x; end=int(width*.83)
    rec=subprocess.Popen(['adb','shell','screenrecord','--bit-rate','8000000','--time-limit','5',remote])
    time.sleep(1.2)
    adb('shell','input','swipe',start,y,end,y,450)
    rec.wait(timeout=15)
    if rec.returncode: raise RuntimeError('Screenrecord failed')
    require(result)
    adb('pull',remote,f)
    meta=json.loads(subprocess.check_output(['ffprobe','-v','error','-show_streams','-of','json',str(f)]))['streams'][0]
    return {'video':f.name,'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),
            'gesture':'swipe','touchPx':[start,y,end,y],'target':target,'result':result,
            'widthPx':meta['width'],'heightPx':meta['height'],'after':screenshot(component+'-after')}

# A harmless device-local file; the gallery selects the actual file through
# Android's system document picker, never a fake picker.
fixture=out/'Span-demo.txt'
fixture.write_text('Span showcase attachment validation\n')
adb('shell','mkdir','-p','/sdcard/Download')
adb('push',fixture,'/sdcard/Download/Span-demo.txt')
adb('shell','am','broadcast','-a','android.intent.action.MEDIA_SCANNER_SCAN_FILE','-d','file:///sdcard/Download/Span-demo.txt')
adb('shell','am','start','-W','-n','com.example.span_example/.MainActivity')
manifest=[]

def picker():
    tap('Add attachment')
    time.sleep(1.5)
    file='Span-demo.txt'
    tree=nodes()
    if not locate(file,tree):
        for label in ('Downloads','Download'):
            if locate(label,tree):
                tap(label); break
        else:
            for label in ('Show roots','Open navigation drawer','Show navigation drawer'):
                if locate(label,tree):
                    tap(label); time.sleep(.5); break
            # Emulator DocumentsUI always provides Downloads in its roots.
            tap('Downloads')
    tap(file)
    time.sleep(.8)
    tree=nodes()
    for action in ('Open','OPEN','Select','SELECT'):
        if locate(action,tree):
            tap(action); break
    require('1 attached')
    require(file)
    return screenshot('chat-attachment-after')

for index,component in enumerate(families):
    require(component)
    time.sleep(.9)
    entry={'id':component,'sourceCommit':os.environ['GITHUB_SHA'],'sourceRun':os.environ['GITHUB_RUN_ID'],
           'device':adb('shell','wm','size'),'screenshot':screenshot(component)}
    if component=='chat-attachment':
        entry['picker']=picker()
    elif component in ('motion-parallax-carousel','motion-stack-carousel'):
        entry['interaction']=record_gesture(component,'Highland','Card 2','left')
    elif component=='motion-draggable-card':
        entry['interaction']=record_gesture(component,'Drag me','Right dock','right')
    manifest.append(entry)
    if index+1<len(families): tap('Next advanced demo')
(out/'manifest.json').write_text(json.dumps(manifest,indent=2))
print('Captured',len(manifest),'actual component screens')
assert len(manifest)==15
