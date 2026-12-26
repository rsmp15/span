"""Actual native Flutter optical/fallback gallery evidence, every family."""
import base64,hashlib,json,os,pathlib,re,subprocess,time,xml.etree.ElementTree as ET
OUT=pathlib.Path(os.environ['SPAN_GLASS_OUT']);OUT.mkdir(parents=True,exist_ok=True)
FAMILIES=['button','toolbar','tab-bar','navigation-bar','morphing-controls','sheet','search-bar',
          'segmented-control','slider','switch','menu','card']
def adb(*args):return subprocess.check_output(['adb',*map(str,args)],text=True,timeout=25).strip()
STATE_SOURCE=os.environ['SPAN_APK_SOURCE_SHA']
HIERARCHY_METHODS=set()
def xml():
    for i in range(4):
        try:
            output=adb('shell','am','instrument','-w','-r','-e','action','dump','dev.span.nativecapture/.CaptureInstrumentation')
            line=next(l for l in output.splitlines() if l.startswith('INSTRUMENTATION_RESULT: span_xml_base64='))
            raw=base64.b64decode(line.split('=',1)[1]).decode('utf-8');ET.fromstring(raw)
            if 'INSTRUMENTATION_CODE: -1' in output:
                HIERARCHY_METHODS.add('actual SDK UiAutomation active window');return raw
        except (StopIteration,ET.ParseError,subprocess.SubprocessError,ValueError):pass
        try:
            adb('shell','rm','-f','/sdcard/glass.xml')
            adb('shell','uiautomator','dump','/sdcard/glass.xml')
            raw=adb('shell','cat','/sdcard/glass.xml');ET.fromstring(raw)
            HIERARCHY_METHODS.add('fresh actual Android UiAutomator CLI fallback');return raw
        except (ET.ParseError,subprocess.SubprocessError):time.sleep(.4)
    raise RuntimeError('Fresh native hierarchy unavailable')
def nodes(raw):return [n for n in ET.fromstring(raw).iter('node') if n.get('visible-to-user','true')=='true']
def labels(n):return (n.get('text') or '').splitlines()+(n.get('content-desc') or '').splitlines()
def find(raw,label,*,prefix=False):
    for n in sorted(nodes(raw),key=lambda n:n.get('clickable')!='true'):
        if any(v.startswith(label) for v in labels(n)) if prefix else label in labels(n):
            b=list(map(int,re.findall(r'\d+',n.get('bounds',''))))
            if len(b)==4 and b[2]>b[0] and b[3]>b[1]:return n,b
    return None
def wait(label,prefix=False):
    for _ in range(8):
        try:
            r=xml();hit=find(r,label,prefix=prefix)
            if hit:return r,*hit
        except (RuntimeError,ET.ParseError,subprocess.CalledProcessError):pass
        time.sleep(.4)
    raise RuntimeError('Native state or target missing: '+label)
def point(b):return [(b[0]+b[2])//2,(b[1]+b[3])//2]
def tap(label,actions):
    try: raw,n,b=wait(label)
    except RuntimeError:
        raw,n,b=wait(label,prefix=True)
    x,y=point(b);adb('shell','input','tap',x,y)
    actions.append({'gesture':'tap','label':label,'boundsPx':b,'pointPx':[x,y]})
def screen(name):
    f=OUT/(name+'.png');f.write_bytes(subprocess.check_output(['adb','exec-out','screencap','-p']))
    if f.stat().st_size<5000 or f.read_bytes()[:8]!=b'\x89PNG\r\n\x1a\n':raise RuntimeError('Invalid native image '+name)
    return {'file':f.name,'sha256':hashlib.sha256(f.read_bytes()).hexdigest()}
def diagnostic(name):
    try:(OUT/(name+'.xml')).write_text(xml())
    except Exception as e:print('Native hierarchy unavailable',e,flush=True)
    try:(OUT/(name+'-logcat.txt')).write_text(adb('logcat','-d','-s','flutter:I','ActivityTaskManager:I'))
    except Exception:pass
    try:screen(name)
    except Exception:pass
def restart(family):
    adb('shell','input','keyevent','KEYCODE_HOME')
    adb('shell','am','force-stop','com.example.span_example')
    adb('shell','input','keyevent','KEYCODE_WAKEUP')
    adb('shell','wm','dismiss-keyguard')
    adb('shell','am','start','-W','-f','0x10008000','--es','route','/glass-'+family,'-n','com.example.span_example/.MainActivity')
    try:wait('glass-'+family)
    except Exception:diagnostic('glass-'+family+'-startup-failed');raise
def interaction(family):
    component='glass-'+family
    r,_,_=wait('Glass status: Ready')
    (OUT/(component+'-before.xml')).write_text(r);before=screen(component+'-before')
    remote='/sdcard/'+component+'.mp4';f=OUT/(component+'.mp4')
    adb('shell','rm','-f',remote)
    rec=subprocess.Popen(['adb','shell','screenrecord','--bit-rate','4000000','--time-limit','10',remote])
    acts=[]
    expectation={
      'button':('Continue','Pressed'), 'toolbar':('Like','Liked'),'tab-bar':('Explore','Explore'),
      'navigation-bar':('More','More'),'morphing-controls':('Join glass controls','Joined'),
      'sheet':('Open sheet','Dark'),'search-bar':('Find photos','Search: Mountains'),
      'segmented-control':('Saved','Saved'),'slider':('Volume','Volume '),
      'switch':('Enable glass setting','On'),'menu':('Actions','Rename'),'card':('Save collection','Saved')}
    target,result=expectation[family];start=time.monotonic()
    try:
        time.sleep(1.2)
        if family=='slider':
            rr=xml();hit=find(rr,'35%, Volume') or find(rr,target,prefix=True)
            if not hit:
                hit=next(((n,list(map(int,re.findall(r'\d+',n.get('bounds',''))))) for n in nodes(rr) if n.get('class')=='android.widget.SeekBar'),None)
            if not hit:raise RuntimeError('Actual slider semantics absent')
            _,b=hit;x=round(b[0]+(b[2]-b[0])*.85);y=point(b)[1]
            adb('shell','input','tap',x,y);acts.append({'gesture':'tap','label':target,'boundsPx':b,'pointPx':[x,y]})
        else:
            tap(target,acts)
            if family=='sheet':
                wait('Choose appearance');tap('Dark',acts)
            elif family=='menu':
                wait('Rename');tap('Rename',acts)
            elif family=='search-bar':
                adb('shell','input','text','Mountains');acts.append({'gesture':'native keyboard input','value':'Mountains'})
        rec.wait(timeout=20)
        if rec.returncode:raise RuntimeError('Native recording failed')
    finally:
        if rec.poll() is None:rec.terminate();rec.wait(timeout=5)
    adb('pull',remote,f)
    try:
        if family=='slider':
            rr,n,_=wait('Glass status: Volume ',prefix=True)
            observed=next(v for v in labels(n) if v.startswith('Glass status: Volume '))
            v=int(re.search(r'(\d+)%',observed).group(1))
            if v<=35:raise RuntimeError('Actual slider did not increase: '+observed)
        else:
            observed='Glass status: '+result
            rr,_,_=wait(observed)
        (OUT/(component+'-after.xml')).write_text(rr);after=screen(component+'-after')
    except Exception:
        diagnostic(component+'-interaction-failed');raise
    if family=='search-bar':
        adb('shell','input','keyevent','KEYCODE_BACK')
    info=json.loads(subprocess.check_output(['ffprobe','-v','error','-select_streams','v:0','-show_streams','-show_frames','-of','json',str(f)]))
    (OUT/(component+'-ffprobe.json')).write_text(json.dumps(info,indent=2))
    stream=info['streams'][0]
    return {'sourceCommit':STATE_SOURCE,'captureHarnessCommit':os.environ['GITHUB_SHA'],'apkSourceRun':os.environ['SPAN_APK_SOURCE_RUN'],'sourceRun':os.environ['GITHUB_RUN_ID'],
      'id':component,'assertedBefore':'Glass status: Ready','assertedAfter':observed,
      'hierarchyMethods':sorted(HIERARCHY_METHODS),'actions':acts,'hostElapsedSeconds':time.monotonic()-start,'video':f.name,'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),
      'widthPx':stream['width'],'heightPx':stream['height'],'rawFrames':len(info['frames']),'before':before,'after':after,
      'captureMethod':'Original native Android screenrecord; no generated/interpolated frames'}
adb('shell','cmd','uimode','night','no')
known='com.google.android.apps.nexuslauncher'
if 'package:'+known in adb('shell','pm','list','packages',known).splitlines():adb('shell','am','force-stop',known)
manifest=[];errors=[]
groups={1:FAMILIES[:3],2:FAMILIES[3:6],3:FAMILIES[6:9],4:FAMILIES[9:]}
selected=groups[int(os.getenv('SPAN_GLASS_GROUP','1'))]
for family in selected:
    component='glass-'+family
    entry={'id':component,'sourceCommit':os.environ['GITHUB_SHA'],'sourceRun':os.environ['GITHUB_RUN_ID']}
    manifest.append(entry)
    try:
        # Direct FlutterActivity initial route, then force-stop/restart for
        # each family. Each shard lives on a fresh emulator runner, without
        # memory retained from Gradle builds or previous routes.
        restart(family);r=xml()
        tier='liquid' if find(r,'Optical glass') else 'plain' if find(r,'Translucent fallback') else None
        if tier is None:raise RuntimeError('Actual renderer tier absent')
        (OUT/(component+'-baseline.xml')).write_text(r)
        entry.update(tier=tier,screen=adb('shell','wm','size'),density=adb('shell','wm','density'),screenshot=screen(component))
        (OUT/'manifest.json').write_text(json.dumps(manifest,indent=2))
        entry['interaction']=interaction(family)
        (OUT/'manifest.json').write_text(json.dumps(manifest,indent=2))
        if tier=='liquid' and family=='button':
            tap('Reduce visual effects',[]);wait('Translucent fallback')
            entry['explicitFallbackSwitch']=screen(component+'-fallback')
        elif tier=='plain':entry['fallback']=entry['screenshot']
        (OUT/'manifest.json').write_text(json.dumps(manifest,indent=2))
    except Exception as e:
        errors.append(component);print(component,e,flush=True);diagnostic(component+'-failed')
        (OUT/'manifest.json').write_text(json.dumps(manifest,indent=2))
        # If Android itself disappeared, don't repeatedly probe dead device.
        if 'emulator-5554' not in subprocess.check_output(['adb','devices'],text=True):break
print('Native glass shard',selected,'unverified interactions:',errors,flush=True)
if len(manifest)!=len(selected) or errors:raise RuntimeError('Incomplete actual shard evidence: '+', '.join(errors))
expected=os.getenv('SPAN_GLASS_PROFILE')
if expected=='optical' and any(v.get('tier')!='liquid' for v in manifest):raise RuntimeError('Actual native optical tier unsupported')
if expected=='plain' and any(v.get('tier')!='plain' for v in manifest):raise RuntimeError('Unexpected optical tier in fallback profile')
