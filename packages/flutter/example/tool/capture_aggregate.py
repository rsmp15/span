"""Actual native aggregate source APK interaction recapture, pinned original build bytes."""
import base64,hashlib,json,os,pathlib,re,subprocess,time,xml.etree.ElementTree as ET
OUT=pathlib.Path(os.environ['SPAN_AGGREGATE_OUT']);OUT.mkdir(parents=True,exist_ok=True)
SOURCE=os.environ['SPAN_AGGREGATE_SOURCE_SHA'];RUN=os.environ['SPAN_AGGREGATE_SOURCE_RUN']
methods=set()
def adb(*a):return subprocess.check_output(['adb',*map(str,a)],text=True,timeout=25).strip()
def get_xml():
    for i in range(4):
        try:
            r=adb('shell','am','instrument','-w','-r','-e','action','dump','dev.span.nativecapture/.CaptureInstrumentation')
            line=next(l for l in r.splitlines() if l.startswith('INSTRUMENTATION_RESULT: span_xml_base64='))
            raw=base64.b64decode(line.split('=',1)[1]).decode('utf8');ET.fromstring(raw)
            if 'INSTRUMENTATION_CODE: -1' in r:methods.add('SDK UiAutomation active window');return raw
        except (StopIteration,ET.ParseError,subprocess.SubprocessError,ValueError):pass
        try:
            adb('shell','rm','-f','/sdcard/span-aggregate.xml')
            adb('shell','uiautomator','dump','/sdcard/span-aggregate.xml')
            raw=adb('shell','cat','/sdcard/span-aggregate.xml');ET.fromstring(raw)
            methods.add('fresh native UiAutomator CLI');return raw
        except (ET.ParseError,subprocess.SubprocessError):time.sleep(.4)
    raise RuntimeError('No fresh native Android tree')
def nodes(xml):return [n for n in ET.fromstring(xml).iter('node') if n.get('visible-to-user','true')=='true']
def labels(n):return (n.get('text') or '').splitlines()+(n.get('content-desc') or '').splitlines()+(n.get('hint-text') or '').splitlines()
def rect(n):
    b=list(map(int,re.findall(r'\d+',n.get('bounds',''))))
    if len(b)!=4 or b[2]<=b[0] or b[3]<=b[1]:raise RuntimeError('Actual invalid native bounds')
    return b
def bounds(xml,label):
    for n in sorted(nodes(xml),key=lambda n:n.get('clickable')!='true'):
        if label in labels(n):return rect(n)
def wait(label):
    for _ in range(8):
        try:
            r=get_xml();b=bounds(r,label)
            if b:return r,b
        except (RuntimeError,ET.ParseError,subprocess.SubprocessError):pass
        time.sleep(.4)
    raise RuntimeError('Actual native state absent: '+label)
def tap_bounds(b):
    adb('shell','input','tap',(b[0]+b[2])//2,(b[1]+b[3])//2)
def tap(label):
    _,b=wait(label);tap_bounds(b);return b
def screen(name):
    f=OUT/(name+'.png');f.write_bytes(subprocess.check_output(['adb','exec-out','screencap','-p'],timeout=20))
    if f.read_bytes()[:8]!=b'\x89PNG\r\n\x1a\n' or f.stat().st_size<5000:raise RuntimeError('Invalid native screenshot')
    return {'file':f.name,'sha256':hashlib.sha256(f.read_bytes()).hexdigest()}
def save(name,r):
    (OUT/(name+'.xml')).write_text(r);return screen(name)
def diagnostic(name):
    try:save(name,get_xml())
    except Exception:pass
    for suffix,cmd in [('logcat.txt',('logcat','-d','-s','flutter:I','ActivityTaskManager:I')),('focus.txt',('shell','dumpsys','activity','activities'))]:
        try:(OUT/(name+'-'+suffix)).write_text(adb(*cmd))
        except Exception:pass
def open_page(id,slug,title,dark):
    adb('shell','am','force-stop','com.example.span_example')
    adb('shell','input','keyevent','KEYCODE_WAKEUP');adb('shell','wm','dismiss-keyguard')
    adb('shell','am','start','-W','--ez','enable-impeller','false','-n','com.example.span_example/.MainActivity')
    s,_=wait('133 native Flutter component previews')
    if dark:
        tap('Dark theme');wait('Light theme');s,_=wait('133 native Flutter component previews')
    home=save(id+'-gallery-home',s)
    fields=[n for n in nodes(s) if n.get('class')=='android.widget.EditText' and n.get('clickable')=='true']
    if len(fields)!=1:raise RuntimeError('Expected one real native gallery edit target, got '+str(len(fields)))
    b=rect(fields[0]);tap_bounds(b)
    # The gallery matches exact component slugs. Avoid Android shell space
    # conversion; actual user interaction remains search input then list tap.
    adb('shell','input','text',slug);time.sleep(.6)
    r=get_xml();save(id+'-search-active',r)
    if 'mInputShown=true' in adb('shell','dumpsys','input_method'):
        adb('shell','input','keyevent','KEYCODE_BACK')
    s,row=wait(title);search=save(id+'-search-result',s)
    tap_bounds(row);s,_=wait('Span · Flutter');route=save(id+'-route',s)
    return {'home':home,'search':search,'route':route,'searchBoundsPx':b,'rowBoundsPx':row}
def capture(id,slug,title,target,before,after,dark=False,component=None):
    navigation=open_page(id,slug,title,dark)
    s,_=wait(before)
    tier=None
    if id.startswith('glass-'):
        wait('Translucent fallback');tier='plain fallback'
    a=save(id+'-before',s);native_search_hint=None
    if id=='glass-search-bar':
        r,_=wait(target)
        fields=[n for n in nodes(r) if n.get('class')=='android.widget.EditText' and n.get('clickable')=='true']
        if len(fields)!=1:raise RuntimeError('Actual native accessible search field absent')
        native_search_hint=fields[0].get('hint-text')
        if native_search_hint!=target:raise RuntimeError('Actual Android EditText hint differs: '+str(native_search_hint))
        b=rect(fields[0]);tap_bounds(b);adb('shell','input','text','Mountains')
    else:
        _,b=wait(target);tap_bounds(b)
    z,_=wait(after);c=save(id+'-after',z)
    return {'componentId':component or id,'theme':'dark' if dark else 'light','sourceCommit':SOURCE,'sourceRun':RUN,
      'captureHarnessCommit':os.environ['GITHUB_SHA'],'captureHarnessRun':os.environ['GITHUB_RUN_ID'],
      'navigation':navigation,'gesture':'physical tap plus native keyboard' if id=='glass-search-bar' else 'physical tap','gestureBoundsPx':b,'assertedBefore':before,'assertedAfter':after,
      'before':a,'after':c,'hierarchyMethods':sorted(methods),'displaySize':adb('shell','wm','size'),'density':adb('shell','wm','density'),
      'captureMethod':'Actual native Android display PNG/XML before/after original physical input; not video', 'verifiedRendererTier':tier,
      'actualNativeSearchHint':native_search_hint}
adb('shell','cmd','uimode','night','no')
known='com.google.android.apps.nexuslauncher'
if 'package:'+known in adb('shell','pm','list','packages',known).splitlines():adb('shell','am','force-stop',known)
groups={
 'controls':[
 ('number-stepper','number-stepper','Number Stepper','Increase','Ready','Quantity 3'),
 ('motion-checkbox','motion-checkbox','Motion Checkbox','Accept terms','Ready','Accepted'),
 ('motion-bouncy-accordion','motion-bouncy-accordion','Motion Bouncy Accordion','Does it work in Flutter?','Ready','Expanded')],
 'glass':[
 ('glass-button','glass-button','Glass Button','Continue','Glass status: Ready','Glass status: Pressed'),
 ('glass-button-dark','glass-button','Glass Button','Continue','Glass status: Ready','Glass status: Pressed',True,'glass-button'),
 ('glass-search-bar','glass-search-bar','Glass Search Bar','Find photos','Glass status: Ready','Glass status: Search: Mountains')]}
entries=[]
for case in groups[os.environ['SPAN_AGGREGATE_GROUP']]:
    try:
        entries.append(capture(*case));(OUT/'manifest.json').write_text(json.dumps(entries,indent=2))
    except Exception:
        diagnostic(case[0]+'-failure');raise
(OUT/'actual-renderer-logcat.txt').write_text(adb('logcat','-d','-s','flutter:I'))
print('Actual aggregate native route/state assertions:',[(v['componentId'],v['assertedAfter']) for v in entries],flush=True)
