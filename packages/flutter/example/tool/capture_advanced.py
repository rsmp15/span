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
    last=None
    for _ in range(5):
        try:
            adb('shell','rm','-f','/sdcard/advanced.xml')
            adb('shell','uiautomator','dump','/sdcard/advanced.xml')
            return list(ET.fromstring(adb('shell','cat','/sdcard/advanced.xml')).iter('node'))
        except (ET.ParseError,subprocess.CalledProcessError) as error:
            last=error; time.sleep(.6)
    raise RuntimeError('Native accessibility hierarchy unavailable: '+str(last))

def locate(label, tree=None):
    for node in sorted(tree if tree is not None else nodes(),key=lambda n:n.get('clickable')!='true'):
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
        except (ET.ParseError,subprocess.CalledProcessError,RuntimeError):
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
    rec=subprocess.Popen(['adb','shell','screenrecord','--size','540x1200','--bit-rate','4000000','--time-limit','5',remote])
    time.sleep(1.2)
    adb('shell','input','swipe',start,y,end,y,450)
    rec.wait(timeout=15)
    if rec.returncode: raise RuntimeError('Screenrecord failed')
    adb('pull',remote,f)
    screenshot(component+'-result-unreviewed')
    require(result)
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
def restart():
    adb('shell','input','keyevent','KEYCODE_HOME')
    adb('shell','am','force-stop','com.example.span_example')
    adb('shell','input','keyevent','KEYCODE_WAKEUP')
    adb('shell','wm','dismiss-keyguard')
    adb('shell','am','start','-W','-f','0x10008000','-n','com.example.span_example/.MainActivity')
    require(families[0])

def navigate(index):
    restart()
    for i in range(index):
        tap('Next advanced demo')
        require(families[i+1])

def dump_state(name):
    try:
        tree=nodes()
        (out/(name+'.json')).write_text(json.dumps([n.attrib for n in tree],indent=2))
    except Exception as error: print('UI inspection failed:',error,flush=True)
    try: screenshot(name)
    except Exception: pass
    try:
        (out/(name+'-focus.txt')).write_text(adb('shell','dumpsys','activity','activities'))
        (out/(name+'-flutter-log.txt')).write_text(adb('logcat','-d','-s','flutter:I','ActivityTaskManager:I'))
    except Exception: pass

def candidate(tree, words, *, include_id=False):
    for n in sorted(tree,key=lambda node:node.get('clickable')!='true'):
        fields=[n.get('text') or '',n.get('content-desc') or '']
        if include_id: fields.append(n.get('resource-id') or '')
        if any(word.lower() in field.lower() for word in words for field in fields):
            b=list(map(int,re.findall(r'\d+',n.get('bounds',''))))
            if len(b)==4 and b[2]>b[0] and b[3]>b[1]: return b
    return None

def tap_bounds(b):adb('shell','input','tap',(b[0]+b[2])//2,(b[1]+b[3])//2)

def picker():
    tap('Add attachment')
    time.sleep(2)
    dump_state('picker-open')
    filename='Span-demo.txt'
    selected=False
    for turn in range(10):
        try:
            tree=nodes()
        except RuntimeError:
            time.sleep(.8);continue
        # DocumentsUI exposes a distinct clickable preview icon whose
        # content-desc contains the filename. Select only the actual file
        # title TextView, never the external preview/OPEN-WITH action.
        item=next((list(map(int,re.findall(r'\d+',n.get('bounds','')))) for n in tree
                   if n.get('text')==filename and 'Preview the file' not in (n.get('content-desc') or '')),None)
        if item and (len(item)!=4 or item[2]<=item[0] or item[3]<=item[1]):item=None
        if item:
            tap_bounds(item);selected=True;break
        # Only act on observed document-picker nodes; on current Android the
        # hamburger may be labelled Show roots or use a toolbar navigation ID.
        root=candidate(tree,['downloads'])
        if root:
            tap_bounds(root);time.sleep(.7);continue
        nav=candidate(tree,['show roots','open navigation drawer','show navigation drawer','toolbar_navigation','navigation_button'],include_id=True)
        if nav:
            tap_bounds(nav);time.sleep(.7);continue
        internal=candidate(tree,['internal storage','pixel','emulated'])
        if internal:
            tap_bounds(internal);time.sleep(.7);continue
        download=candidate(tree,['download'])
        if download:
            tap_bounds(download);time.sleep(.7);continue
        time.sleep(.8)
    if not selected:
        dump_state('picker-file-not-found')
        raise RuntimeError('Native Android picker did not expose the seeded file')
    # Some ACTION_OPEN_DOCUMENT multi-select routes require a confirmation.
    # Wait for either actual app state or an actual picker action.
    for _ in range(6):
        time.sleep(.7)
        try:tree=nodes()
        except RuntimeError:continue
        if locate('1 attached',tree):break
        active=adb('shell','dumpsys','activity','activities')
        if 'com.android.documentsui' in active.lower() or 'com.google.android.documentsui' in active.lower():
            for label in ('Open','OPEN','Select','SELECT','Done','DONE'):
                action=locate(label,tree)
                if action:tap_bounds(action);break
    require('1 attached')
    require(filename)
    focus=adb('shell','dumpsys','activity','activities')
    (out/'picker-return-focus.txt').write_text(focus)
    resumed=[line for line in focus.splitlines() if 'mResumedActivity' in line or 'topResumedActivity' in line]
    if not any('com.example.span_example' in line for line in resumed):raise RuntimeError('Native document picker did not return to the gallery app')
    return screenshot('chat-attachment-after')

restart()
manifest=[]
for index,component in enumerate(families):
    require(component)
    time.sleep(.9)
    entry={'id':component,'sourceCommit':os.environ['GITHUB_SHA'],'sourceRun':os.environ['GITHUB_RUN_ID'],
           'device':adb('shell','wm','size'),'screenshot':screenshot(component)}
    (out/(component+'-baseline.json')).write_text(json.dumps([n.attrib for n in nodes()],indent=2))
    manifest.append(entry)
    if index+1<len(families): tap('Next advanced demo')
(out/'manifest.json').write_text(json.dumps(manifest,indent=2))
errors=[]
for component in ('motion-draggable-card','motion-parallax-carousel','motion-stack-carousel','motion-swipe-actions','chat-attachment'):
    try:
        index=families.index(component)
        # Draggable page is already visible after the complete baseline pass.
        # Then progress through the other native motion pages in one pass;
        # run the separate Android document picker last so it cannot poison
        # the independent gesture captures.
        if component=='motion-draggable-card':require(component)
        elif component=='motion-stack-carousel' or component=='motion-swipe-actions':
            try:tap('Next advanced demo');require(component,attempts=2)
            except RuntimeError:navigate(index)
        else:navigate(index)
        entry=manifest[index]
        if component=='chat-attachment': entry['picker']=picker()
        elif component in ('motion-parallax-carousel','motion-stack-carousel'):
            entry['interaction']=record_gesture(component,'Highland','Card 2','left')
        elif component=='motion-swipe-actions':
            if locate('Archive',nodes()):raise RuntimeError('Closed native row exposed hidden Archive action')
            entry['interaction']=record_gesture(component,'Design review','Archive','left')
            tap('Archive');require('Archived');entry['action']=screenshot(component+'-archive')
            time.sleep(.4)
            if locate('Archive',nodes()):raise RuntimeError('Closed row still exposes hidden Archive action')
            entry['actualHiddenActionSemanticsBeforeAndAfter']=True
        else:
            entry['interaction']=record_gesture(component,'Drag me','Right dock','right')
    except Exception as error:
        errors.append(component);dump_state(component+'-failed')
        print(component,error,flush=True)
    (out/'manifest.json').write_text(json.dumps(manifest,indent=2))
print('Actual component screenshots',len(manifest),'unverified interactions',errors,flush=True)
if errors:raise RuntimeError('Native verification incomplete: '+', '.join(errors))
assert len(manifest)==15
