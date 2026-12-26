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

def route_title(slug):return ' '.join('OTP' if word=='otp' else word[0].upper()+word[1:] for word in slug.split('-'))
def matching(label,attempts=4):
    for _ in range(attempts):
        try:
            r=get_xml();b=bounds(r,label)
            if b:return r,b
        except (RuntimeError,ET.ParseError,subprocess.SubprocessError):pass
        time.sleep(.3)
    return None
def current_gallery():
    result=matching('133 native Flutter component previews')
    if result:return result[0]
    raise RuntimeError('Actual gallery list root not observed')
def restart():
    adb('shell','am','force-stop','com.example.span_example')
    adb('shell','input','keyevent','KEYCODE_WAKEUP');adb('shell','wm','dismiss-keyguard')
    adb('shell','am','start','-W','--ez','enable-impeller','false','-n','com.example.span_example/.MainActivity')
    s,_=wait('133 native Flutter component previews');return s
def field(xml):
    fields=[n for n in nodes(xml) if n.get('class')=='android.widget.EditText' and n.get('clickable')=='true']
    if len(fields)!=1:raise RuntimeError('Actual gallery requires one visible native editable search target')
    return fields[0]
def keyboard_shown():
    return 'mInputShown=true' in adb('shell','dumpsys','input_method')
def go_back():
    if keyboard_shown():adb('shell','input','keyevent','KEYCODE_BACK');time.sleep(.2)
    adb('shell','input','keyevent','KEYCODE_BACK')
    result=matching('133 native Flutter component previews',3)
    if result:return result[0]
    # Some focused route editors consume the first back. Verify actual root
    # after each physical back; never assert a route from an assumed state.
    adb('shell','input','keyevent','KEYCODE_BACK')
    return current_gallery()
def await_editor_focus():
    last=None
    for _ in range(10):
        try:
            r=get_xml();n=field(r);last=n.get('text')
            if n.get('focused')=='true':
                # The input connection may still be attaching after a Flutter
                # focus event. Require the actual IME when present and allow
                # one real frame/keyboard cycle before dispatching characters.
                shown=keyboard_shown()
                time.sleep(.5 if shown else .8)
                r=get_xml();n=field(r)
                if n.get('focused')=='true':return r,n
        except (RuntimeError,ET.ParseError,subprocess.SubprocessError):pass
        time.sleep(.25)
    raise RuntimeError('Actual native editor focus not established; last='+str(last))
def search_value(expected,attempts=5):
    for _ in range(attempts):
        try:
            r=get_xml();n=field(r)
            if n.get('text')==expected:return r
        except (RuntimeError,ET.ParseError,subprocess.SubprocessError):pass
        time.sleep(.3)
    return None
def clear_search():
    for _ in range(4):
        r,n=await_editor_focus();actual=n.get('text') or ''
        if not actual:return r
        adb('shell','input','keyevent','KEYCODE_MOVE_END')
        adb('shell','input','keyevent',*(['KEYCODE_DEL']*len(actual)))
        r=search_value('',3)
        if r is not None:return r
    raise RuntimeError('Actual native editor could not be cleared')
def open_route(slug,home):
    node=field(home);b=rect(node);tap_bounds(b)
    await_editor_focus()
    search_xml=None
    # Actual recorded diagnostic showed the first injected character can be
    # lost when native input connection readiness lags. Dispatch the first
    # letter only after verified focus, confirm it from the real editor, and
    # retry actual clear/type if the keyboard drops a character.
    for _ in range(3):
        clear_search()
        adb('shell','input','text',slug[0])
        if search_value(slug[0],4) is None:continue
        if len(slug)>1:adb('shell','input','text',slug[1:])
        search_xml=search_value(slug,5)
        if search_xml is not None:break
    if search_xml is None:raise RuntimeError('Actual exact native search value not observed: '+slug)
    (OUT/(slug+'-search.xml')).write_text(search_xml)
    if keyboard_shown():adb('shell','input','keyevent','KEYCODE_BACK')
    title=route_title(slug);result=matching(title,3)
    for _ in range(3):
        if result:break
        # A filtered list can still have more matching slugs; scroll the
        # actual native list to reveal the exact route title.
        adb('shell','input','swipe',270,920,270,430,300);result=matching(title,3)
    if not result:raise RuntimeError('Actual native filtered list title absent: '+title)
    search,row=result
    if field(search).get('text')!=slug:raise RuntimeError('Actual native search changed before route tap')
    (OUT/(slug+'-filtered.xml')).write_text(search)
    tap_bounds(row)
    route=None
    for _ in range(7):
        r=get_xml()
        if bounds(r,'Span · Flutter') and bounds(r,title):route=r;break
        time.sleep(.3)
    if route is None:raise RuntimeError('Actual component route/title not observed: '+slug)
    if bounds(route,'Component not found'):raise RuntimeError('Actual missing component page: '+slug)
    tier=None
    if slug.startswith('glass-') and slug!='glass-view':
        if not bounds(route,'Translucent fallback'):raise RuntimeError('Actual explicit plain tier missing: '+slug)
        tier='plain fallback'
    time.sleep(.25)
    frame=save(slug,route)
    f=OUT/frame['file'];data=f.read_bytes();frame.update(widthPx=int.from_bytes(data[16:20],'big'),heightPx=int.from_bytes(data[20:24],'big'))
    logs=adb('logcat','-d','-s','flutter:I')
    bad=[line for line in logs.splitlines() if any(key in line for key in ['EXCEPTION CAUGHT BY','Unhandled exception:','A RenderFlex overflowed','Another exception was thrown'])]
    if bad:
        (OUT/(slug+'-render-error.txt')).write_text(logs)
        raise RuntimeError('Actual Flutter render exception on route '+slug+': '+bad[0])
    return {'componentId':slug,'nativeTitle':title,'sourceCommit':SOURCE,'sourceRun':RUN,'captureHarnessCommit':os.environ['GITHUB_SHA'],
      'captureHarnessRun':os.environ['GITHUB_RUN_ID'],'sourceApkSha256':os.environ['SPAN_AGGREGATE_APK_SHA'],
      'rootRegistryCount':133,'observedSearchValue':slug,'actualSearchBoundsPx':b,'actualRouteListRowBoundsPx':row,
      'actualRouteTitleBoundsPx':bounds(route,title),'actualRouteMarkerBoundsPx':bounds(route,'Span · Flutter'),
      'verifiedRendererTier':tier,'screenshot':frame,'routeXml':slug+'.xml','captureMethod':'Actual native display PNG after physical search and route navigation only; no component action or timing claim'}
ids=json.loads(pathlib.Path('packages/flutter/example/tool/component-route-ids.json').read_text())
assert len(ids)==len(set(ids))==133
shard=int(os.environ['SPAN_ROUTE_SHARD']);selected=['accordion','alert','glass-search-bar'] if os.getenv('SPAN_ROUTE_PILOT')=='1' else ids[shard::4]
adb('shell','cmd','uimode','night','no')
known='com.google.android.apps.nexuslauncher'
if 'package:'+known in adb('shell','pm','list','packages',known).splitlines():adb('shell','am','force-stop',known)
entries=[];errors=[]
home=restart()
save('gallery-root',home)
for slug in selected:
    try:
        adb('logcat','-c')
        item=open_route(slug,home);entries.append(item)
        print('Actual native route rendered: '+slug,flush=True)
        home=go_back()
    except Exception as e:
        errors.append({'componentId':slug,'error':str(e)})
        print('Native route failed: '+slug+' '+str(e),flush=True);diagnostic(slug+'-failure')
        if len(errors)>=2 and not entries:break
        try:home=restart()
        except Exception:break
    finally:
        (OUT/'manifest.json').write_text(json.dumps({'sourceCommit':SOURCE,'sourceRun':RUN,'shard':shard,'expectedIds':selected,'routes':entries,'errors':errors},indent=2))
if errors or len(entries)!=len(selected):raise RuntimeError('Actual native route coverage incomplete: '+str(errors))
(OUT/'actual-renderer-logcat.txt').write_text(adb('logcat','-d','-s','flutter:I'))
print('Actual native route count:',len(entries),flush=True)
