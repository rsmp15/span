"""Actual native Flutter source-gallery preview recordings. No rendered mock, retime, or overlay."""
import base64, collections, hashlib, json, os, pathlib, re, select, statistics, subprocess, sys, time, xml.etree.ElementTree as ET

OUT=pathlib.Path(os.environ['SPAN_RECORD_OUT']);OUT.mkdir(parents=True,exist_ok=True)
THEME=os.environ['SPAN_RECORD_THEME'];SOURCE=os.environ['SPAN_PRODUCT_SHA']
if THEME not in ('light','dark'):raise RuntimeError('Invalid actual theme')
PLAN=json.loads(pathlib.Path(os.environ['SPAN_RECORD_PLAN']).read_text())
sys.path.insert(0,os.environ['SPAN_WINSCOPE_DIR'])
from winscope import read_winscope
def adb(*a,timeout=25):return subprocess.check_output(['adb',*map(str,a)],text=True,timeout=timeout).strip()
def sdk(action,**extras):
    args=['adb','shell','am','instrument','-w','-r','-e','action',action]
    for k,v in extras.items():args+=['-e',k,str(v)]
    out=subprocess.check_output(args+['dev.span.nativecapture/.CaptureInstrumentation'],text=True,timeout=45)
    result={}
    for line in out.splitlines():
        if line.startswith('INSTRUMENTATION_RESULT: span_'):
            k,_,v=line[len('INSTRUMENTATION_RESULT: '):].partition('=');result[k]=v
    if 'span_capture_error' in result or 'INSTRUMENTATION_CODE: -1' not in out:raise RuntimeError('Actual SDK '+action+' failed: '+out[-900:])
    return result
def pull_raw(remote,local):
    errors=[]
    for attempt in range(4):
        try:
            if adb('get-state',timeout=8)!='device':
                adb('wait-for-device',timeout=30)
            adb('pull',remote,local,timeout=35)
            if not local.exists() or local.stat().st_size<100:raise RuntimeError('Pulled raw file is absent or short')
            return {'attempts':attempt+1,'priorErrors':errors,'rawPulledBytes':local.stat().st_size}
        except Exception as e:
            errors.append(str(e))
            try:adb('wait-for-device',timeout=25)
            except Exception as offline:errors.append(str(offline))
            time.sleep(.6)
    raise RuntimeError('Actual original raw transport recovery exhausted: '+str(errors))
def prearm_tap(name,node):
    b=rect(node);x=(b[0]+b[2])//2;y=(b[1]+b[3])//2
    args=['adb','shell','am','instrument','-w','-r','-e','action','scheduled','-e','gate',name,'-e','gesture','tap']
    for k,v in {'x':x,'y':y,'x2':x,'y2':y,'duration':0,'async':'true','finalDwell':8}.items():args+=['-e',k,str(v)]
    proc=subprocess.Popen(args+['dev.span.nativecapture/.CaptureInstrumentation'],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,bufsize=0)
    buf=b'';needle=('INSTRUMENTATION_STATUS: span_ready='+name).encode();until=time.monotonic()+45
    try:
        while needle not in buf:
            left=until-time.monotonic()
            if left<=0:raise RuntimeError('Actual SDK prearm readiness timeout')
            available,_,_=select.select([proc.stdout],[],[],left)
            if not available:raise RuntimeError('Actual SDK prearm readiness timeout')
            data=os.read(proc.stdout.fileno(),4096)
            if not data:raise RuntimeError('Actual SDK prearm exited before readiness: '+buf.decode(errors='replace')[-800:])
            buf+=data
        return (proc,buf,name,node)
    except Exception:
        if proc.poll() is None:proc.terminate()
        raise
def finish_armed(armed,started):
    proc,initial,name,node=armed;b=rect(node);x=(b[0]+b[2])//2;y=(b[1]+b[3])//2
    t=time.monotonic()-started
    adb('shell','run-as','dev.span.nativecapture','touch','files/native-gates/'+name)
    rest,_=proc.communicate(timeout=45)
    output=(initial+rest).decode(errors='replace');result={}
    for line in output.splitlines():
        if line.startswith('INSTRUMENTATION_RESULT: '):
            k,sep,v=line[len('INSTRUMENTATION_RESULT: '):].partition('=')
            if sep and k.startswith('span_'):result[k]=v
    if 'span_capture_error' in result or 'INSTRUMENTATION_CODE: -1' not in output:
        raise RuntimeError('Actual prearmed native input failed '+output[-1000:])
    return {'gesture':'tap','targetActualNode':dict(node.attrib),'boundsPx':b,'startPx':[x,y],'endPx':[x,y],
        'nominalDurationMs':0,'hostDispatchStartSeconds':t,'hostDispatchEndSeconds':time.monotonic()-started,
        'nativeSdkReceipt':result,'targetBasis':'actual before XML, native SDK prearmed before recorder, actual private gate release'}
def snapshot():
    for i in range(3):
        try:
            x=base64.b64decode(sdk('dump')['span_xml_base64']).decode();ET.fromstring(x);return x
        except (RuntimeError,KeyError,ET.ParseError,subprocess.SubprocessError):time.sleep(.2)
    adb('shell','rm','-f','/sdcard/span-new-record.xml')
    adb('shell','uiautomator','dump','/sdcard/span-new-record.xml')
    x=adb('shell','cat','/sdcard/span-new-record.xml');ET.fromstring(x);return x
def nodes(xml):return [n for n in ET.fromstring(xml).iter('node') if n.get('visible-to-user','true')=='true']
def labels(n):
    vals=[n.get('text') or '',n.get('content-desc') or '',n.get('hint-text') or '']
    return list(dict.fromkeys(v for value in vals for v in [value,*value.splitlines()] if v))
def rect(n):
    b=list(map(int,re.findall(r'\d+',n.get('bounds',''))))
    if len(b)!=4 or b[2]<=b[0] or b[3]<=b[1]:raise RuntimeError('Invalid actual node bounds '+str(n.attrib))
    return b
def matching(xml,p):
    found=[]
    for n in nodes(xml):
        if p.get('label') is not None and p['label'] not in labels(n):continue
        if p.get('regex') is not None and not any(re.search(p['regex'],v) for v in labels(n)):continue
        if any(n.get(k)!=v for k,v in p.items() if k not in ('label','regex','absent','position','sameBoundsAs','allowNonClickable')):continue
        if p.get('sameBoundsAs') is not None and not any(n.get('bounds')==other.get('bounds') for other in matching(xml,p['sameBoundsAs'])):continue
        found.append(n)
    return found
def check(xml,preds):
    return all(bool(matching(xml,p))!=bool(p.get('absent')) for p in preds)
def title(slug):return ' '.join('OTP' if w=='otp' else w[0].upper()+w[1:] for w in slug.split('-'))
def route_ok(xml,slug,require_marker=True):return check(xml,[{'label':title(slug)},{'label':'Component not found','absent':True}]+([{'label':'Span · Flutter'}] if require_marker else []))
def wait_state(slug,preds,seconds=12,require_route=True,require_marker=True):
    end=time.monotonic()+seconds;last=''
    while time.monotonic()<end:
        try:
            last=snapshot()
            if (not require_route or route_ok(last,slug,require_marker)) and check(last,preds):return last
        except (RuntimeError,ET.ParseError,subprocess.SubprocessError):pass
        time.sleep(.25)
    raise RuntimeError('Actual native state missing '+slug+' '+str(preds))
def node_state(xml,preds):
    answer=[]
    for p in preds:
        ms=matching(xml,p);answer.append({'requested':p,'observed':[dict(n.attrib) for n in ms]})
    return answer
def screen(path):
    path.write_bytes(subprocess.check_output(['adb','exec-out','screencap','-p'],timeout=15))
    if path.read_bytes()[:8]!=b'\x89PNG\r\n\x1a\n':raise RuntimeError('Actual native PNG absent')
def digest(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def png_rgb(path,filter=None):
    args=['ffmpeg','-v','error','-i',str(path)]
    if filter:args+=['-vf',filter]
    return subprocess.check_output(args+['-frames:v','1','-f','rawvideo','-pix_fmt','rgb24','pipe:1'],timeout=20)
def theme_png(path):
    # In the actual existing GalleryPage the 20dp body side margin is the
    # source scaffold token; sample only that blank native screen region.
    raw=png_rgb(path,'crop=8:550:2:180')
    colors=collections.Counter(tuple(raw[i:i+3]) for i in range(0,len(raw),3))
    rgb,count=colors.most_common(1)[0]
    expected=(245,245,245) if THEME=='light' else (6,6,7)
    return {'dominantActualMarginRgb':rgb,'dominantFraction':count/(len(raw)//3),
        'exactSourceBackgroundRgb':expected,'exactSourceBackgroundFraction':colors[expected]/(len(raw)//3),
        'themeDecoded':('light' if statistics.mean(rgb)>130 else 'dark')}
def save_state(stem,phase,xml):
    p=OUT/(stem+'-'+phase+'.png');screen(p);(OUT/(stem+'-'+phase+'.xml')).write_text(xml)
    return {'file':p.name,'sha256':digest(p),'xml':stem+'-'+phase+'.xml',
      'themePixelEvidence':theme_png(p)}
def launch(slug):
    # A real failed OS picker can keep the prior activity task foreground.
    # Only dismiss the actually observed disposable CI DocumentsUI package.
    try:
        foreground=snapshot()
        packages={n.get('package') for n in nodes(foreground)}
        for package in ('com.google.android.documentsui','com.android.documentsui'):
            if package in packages:
                adb('shell','input','keyevent','KEYCODE_BACK');adb('shell','am','force-stop',package)
    except Exception:pass
    adb('shell','am','force-stop','com.example.span_example')
    adb('logcat','-c')
    adb('shell','am','start','-W','--ez','enable-impeller','false','--es','span_capture_component',slug,
        '--es','span_capture_theme',THEME,'-n','com.example.span_example/.MainActivity',timeout=35)
    xml=wait_state(slug,[],20)
    logs=adb('logcat','-d','-s','flutter:I')
    expected='SPAN_NATIVE_CAPTURE_ROUTE '+slug+' '+THEME+' registry=133'
    if expected not in logs:raise RuntimeError('Actual source route/theme launch marker absent '+expected)
    return xml,expected
def actual_target(xml,selector,gesture):
    found=matching(xml,selector)
    found=[n for n in found if n.get('enabled','true')=='true']
    if gesture in ('tap','hold') and not selector.get('allowNonClickable'):
        found=[n for n in found if n.get('clickable')=='true']
    if not found:raise RuntimeError('Actual native target absent or not actionable '+str(selector))
    return found[selector.get('position',0)]
def await_target(slug,action,seconds=8):
    end=time.monotonic()+seconds
    while time.monotonic()<end:
        try:
            xml=snapshot();return xml,actual_target(xml,action['target'],action['gesture'])
        except (RuntimeError,ET.ParseError,subprocess.SubprocessError):time.sleep(.2)
    raise RuntimeError('Actual native target unavailable '+slug+' '+str(action))
def native_tap_node(n,started):
    b=rect(n);x=(b[0]+b[2])//2;y=(b[1]+b[3])//2
    t=time.monotonic()-started
    receipt=sdk('tap',x=x,y=y,x2=x,y2=y,duration=0)
    return {'gesture':'tap','targetActualNode':dict(n.attrib),'boundsPx':b,'startPx':[x,y],'endPx':[x,y],
        'nominalDurationMs':0,'hostDispatchStartSeconds':t,'hostDispatchEndSeconds':time.monotonic()-started,
        'nativeSdkReceipt':receipt}
def focused_field(seconds=8,expected=None):
    end=time.monotonic()+seconds
    while time.monotonic()<end:
        try:
            xml=snapshot()
            fields=[n for n in nodes(xml) if n.get('class')=='android.widget.EditText' and n.get('focused')=='true']
            if len(fields)==1 and (expected is None or fields[0].get('text')==expected):return fields[0]
        except (RuntimeError,ET.ParseError,subprocess.SubprocessError):pass
        time.sleep(.2)
    raise RuntimeError('Actual focused native editor value not observed: '+str(expected))
def act(slug,action,started,preverified_node=None):
    g=action['gesture']
    if g=='back':
        t=time.monotonic()-started;adb('shell','input','keyevent','KEYCODE_BACK')
        return {'gesture':'back','hostDispatchStartSeconds':t,'hostDispatchEndSeconds':time.monotonic()-started,'nativeInputClock':'unavailable for ADB keyevent'}
    if g=='text':
        n=preverified_node
        if n is None:_,n=await_target(slug,action)
        focus=native_tap_node(n,started);field=focused_field()
        # Actual editor focus is verified before waiting for native IME
        # attachment. Verify the first delivered character, then exact text.
        time.sleep(.6)
        field=focused_field()
        initial=field.get('text') or ''
        if initial:
            adb('shell','input','keyevent','KEYCODE_MOVE_END')
            adb('shell','input','keyevent',*(['KEYCODE_DEL']*len(initial)))
            focused_field(expected='')
        value=action['text'];t=time.monotonic()-started
        adb('shell','input','text',value[0].replace(' ','%s'))
        try:focused_field(seconds=3,expected=value[0])
        except RuntimeError:
            current=focused_field().get('text') or ''
            if current:raise RuntimeError('Actual first character incorrect: '+current)
            adb('shell','input','text',value[0].replace(' ','%s'));focused_field(seconds=3,expected=value[0])
        if len(value)>1:adb('shell','input','text',value[1:].replace(' ','%s'))
        actual=focused_field(expected=value)
        return {**focus,'gesture':'text','actualFocusedEditor':dict(actual.attrib),'actualTypedText':value,
                'textHostDispatchStartSeconds':t,'textHostDispatchEndSeconds':time.monotonic()-started,
                'nativeInputClock':'SDK focus tap clock exact; ADB text key clock unavailable'}
    if g=='picker':
        filename=action['filename'];navigation=[]
        def picker_adb_tap(n,parent=None):
            b=rect(n);x=(b[0]+b[2])//2;y=(b[1]+b[3])//2;t=time.monotonic()-started
            adb('shell','input','tap',x,y)
            event={'gesture':'tap','targetActualNode':dict(n.attrib),'boundsPx':b,'startPx':[x,y],'endPx':[x,y],
                'hostDispatchStartSeconds':t,'hostDispatchEndSeconds':time.monotonic()-started,'nativeInputClock':'unavailable for actual ADB picker tap'}
            if parent is not None:event['actualClickableFilenameParent']=dict(parent.attrib)
            return event
        def exact_file(xml):
            root=ET.fromstring(xml);parents={child:parent for parent in root.iter() for child in parent}
            for node in root.iter('node'):
                if node.get('text')!=filename or 'Preview the file' in (node.get('content-desc') or ''):continue
                if node.get('package') not in ('com.google.android.documentsui','com.android.documentsui'):continue
                ancestor=node
                while ancestor is not None:
                    if ancestor.get('clickable')=='true' and 'Preview the file' not in (ancestor.get('content-desc') or ''):
                        return node,ancestor
                    ancestor=parents.get(ancestor)
            return None
        for turn in range(10):
            xml=snapshot();selection=exact_file(xml)
            if selection:
                node,parent=selection
                chosen=picker_adb_tap(node,parent)
                for attempt in range(10):
                    time.sleep(.35);tree=snapshot()
                    if route_ok(tree,slug) and check(tree,[{'label':'1 attached'}]):
                        return {**chosen,'gesture':'picker','navigationReceipts':navigation}
                    for label in ('Open','OPEN','Select','SELECT','Done','DONE'):
                        found=[n for n in matching(tree,{'label':label}) if n.get('clickable')=='true' and n.get('package') in ('com.google.android.documentsui','com.android.documentsui')]
                        if found:navigation.append(picker_adb_tap(found[0]));break
                    # If the exact file row is genuinely still present after
                    # actual native selection, one actual ADB title tap is a
                    # bounded fallback, not a preview icon or guessed point.
                    if attempt==4:
                        again=exact_file(tree)
                        if again:
                            title_node,clickable_parent=again;bb=rect(title_node);xx=(bb[0]+bb[2])//2;yy=(bb[1]+bb[3])//2
                            t=time.monotonic()-started;adb('shell','input','tap',xx,yy)
                            navigation.append({'gesture':'tap','actualFilenameNode':dict(title_node.attrib),'actualClickableFilenameParent':dict(clickable_parent.attrib),
                                'startPx':[xx,yy],'boundsPx':bb,'hostDispatchStartSeconds':t,'hostDispatchEndSeconds':time.monotonic()-started,
                                'nativeInputClock':'unavailable for actual ADB fallback title tap'})
                return {**chosen,'gesture':'picker','navigationReceipts':navigation}
            for p in [{'regex':'^Downloads$'},{'regex':'Show roots|Open navigation drawer|Show navigation drawer'},{'regex':'^Internal storage$|Pixel|Emulated'},{'regex':'^Download$'}]:
                found=[n for n in matching(xml,p) if n.get('enabled')=='true' and n.get('package') in ('com.google.android.documentsui','com.android.documentsui')]
                if found:navigation.append(native_tap_node(found[0],started));break
            time.sleep(.45)
        raise RuntimeError('Actual native system document picker did not expose seeded title with clickable parent '+filename)
    selector={**action['target']}
    if action.get('allowNonClickable'):selector['allowNonClickable']=True
    n=preverified_node
    if n is None:_,n=await_target(slug,{**action,'target':selector})
    b=rect(n);x=(b[0]+b[2])//2;y=(b[1]+b[3])//2;x2=x;y2=y
    dur=action.get('duration',0)
    if g=='drag':
        x=round(b[0]+(b[2]-b[0])*action.get('startFraction',.25))
        x2=round(b[0]+(b[2]-b[0])*action.get('endFraction',.75))
        if 'deltaXPx' in action:x2=x+action['deltaXPx']
    elif g=='vertical-drag':
        y=round(b[1]+(b[3]-b[1])*action.get('startFraction',.3))
        y2=round(b[1]+(b[3]-b[1])*action.get('endFraction',.75))
        if 'deltaYPx' in action:y2=y+action['deltaYPx']
    elif g=='hold-drag':
        x=round(b[0]+(b[2]-b[0])*action.get('startXFraction',.07));x2=x
        y2=y+action.get('deltaYPx',190)
    x2=max(2,min(537,x2));y2=max(2,min(1165,y2))
    t=time.monotonic()-started
    extras={'x':x,'y':y,'x2':x2,'y2':y2,'duration':dur}
    if g=='hold-drag':extras['hold_ms']=action.get('holdMs',450)
    receipt=sdk(g,**extras)
    return {'gesture':g,'targetActualNode':dict(n.attrib),'boundsPx':b,'startPx':[x,y],'endPx':[x2,y2],
        'nominalDurationMs':dur,'hostDispatchStartSeconds':t,'hostDispatchEndSeconds':time.monotonic()-started,
        'nativeSdkReceipt':receipt,'targetBasis':'actual before XML observed before recorder' if preverified_node is not None else 'actual fresh native hierarchy'}
BODY_FILTER='crop=540:1064:0:100,scale=270:532:flags=area'
FRAME_BYTES=270*532*3
def visual_movie(path,before,after,static):
    first=png_rgb(before,BODY_FILTER);last=png_rgb(after,BODY_FILTER)
    changed=[i for i,(a,b) in enumerate(zip(first,last)) if abs(a-b)>12]
    frames=[];unique=set();themes=[]
    proc=subprocess.Popen(['ffmpeg','-v','error','-i',str(path),'-vf',BODY_FILTER,
        '-fps_mode','passthrough','-f','rawvideo','-pix_fmt','rgb24','pipe:1'],stdout=subprocess.PIPE,stderr=subprocess.PIPE)
    while True:
        frame=proc.stdout.read(FRAME_BYTES)
        if not frame:break
        if len(frame)!=FRAME_BYTES:raise RuntimeError('Actual decode returned short frame')
        unique.add(hashlib.sha256(frame).hexdigest())
        # Native blank margin inside recorded body; exclude title and status bar.
        sample=[frame[(y*270+x)*3+c] for y in range(70,300,20) for x in (1,2,3) for c in range(3)]
        lum=statistics.median(sample);themes.append('light' if lum>125 else 'dark')
        if changed:
            d0=sum(abs(frame[i]-first[i]) for i in changed)/len(changed)
            d1=sum(abs(frame[i]-last[i]) for i in changed)/len(changed)
        else:d0=d1=0
        frames.append({'beforeDistance':round(d0,4),'afterDistance':round(d1,4),'actualMarginMedian':lum})
    err=proc.stderr.read();proc.wait(timeout=20)
    if proc.returncode:raise RuntimeError('Actual decode failure '+err.decode(errors='replace')[-800:])
    before_seen=any(f['beforeDistance']+2<f['afterDistance'] for f in frames)
    after_seen=any(f['afterDistance']+2<f['beforeDistance'] for f in frames)
    return {'contentRoiPx':[0,100,540,1164],'decodedFrames':len(frames),'distinctActualBodyFrameHashes':len(unique),'changedEndpointChannels':len(changed),
        'actualBeforeVisualSeen':before_seen,'actualAfterVisualSeen':after_seen,
        'actualDecodedThemeFrames':dict(collections.Counter(themes)),
        'themeEveryDecodedFrame':bool(frames) and all(t==THEME for t in themes),
        'visualStateQualified':bool(frames) and (static or (len(changed)>=3 and before_seen and after_seen)),
        'frameDistances':frames}
def capture(slug,plan):
    stem=slug+'-'+THEME;phase='launch';xml=''
    try:
        xml,launch_marker=launch(slug)
        initial_route=save_state(stem,'route',xml)
        if initial_route['themePixelEvidence']['exactSourceBackgroundFraction']<.65:raise RuntimeError('Actual initial route theme mismatch')
        if plan.get('preScroll') or plan.get('preScrollToEnd'):
            for _ in range(5):
                if not plan.get('preScrollToEnd') and check(xml,plan['before']):break
                adb('shell','input','swipe',270,980,270,330,350);time.sleep(.4);xml=snapshot()
        before_xml=wait_state(slug,plan.get('before',[]),require_marker=False);phase='before'
        before=save_state(stem,'before',before_xml)
        if before['themePixelEvidence']['exactSourceBackgroundFraction']<.65:
            raise RuntimeError('Actual source theme background mismatch '+str(before))
        actions=plan.get('actions',[]);static=bool(plan.get('presentationOnly'))
        if not actions and not static:raise RuntimeError('No actual interaction or explicit presentation-only reason')
        preverified=None
        if actions and actions[0].get('target'):
            selector={**actions[0]['target']}
            if actions[0].get('allowNonClickable'):selector['allowNonClickable']=True
            preverified=actual_target(before_xml,selector,actions[0]['gesture'])
        remote='/data/local/tmp/'+stem+'.mp4';local=OUT/(stem+'.mp4')
        adb('shell','rm','-f',remote)
        recording_seconds=35 if any(a['gesture']=='picker' for a in actions) else 20 if any(a['gesture']=='text' for a in actions) else 15 if len(actions)>1 else 10 if actions else 5
        armed=prearm_tap(stem,preverified) if plan.get('prearmFirst') and preverified is not None else None
        started=time.monotonic();receipts=[];phase='record'
        args=['adb','shell','screenrecord','--verbose','--bit-rate','4500000','--time-limit',str(recording_seconds),remote]
        with (OUT/(stem+'-screenrecord.log')).open('w') as log:
            rec=subprocess.Popen(args,stdout=log,stderr=subprocess.STDOUT,text=True)
            try:
                time.sleep(1.2)
                if rec.poll() is not None:raise RuntimeError('Actual native recording exited before input')
                for index,action in enumerate(actions):
                    if index==0 and armed is not None:
                        receipts.append(finish_armed(armed,started));armed=None
                    else:receipts.append(act(slug,action,started,preverified if index==0 else None))
                    time.sleep(.1 if plan.get('transient') else .25)
                phase='after'
                after_xml=wait_state(slug,plan.get('after',[]),require_route=not plan.get('overlayOpen'),require_marker=False)
                if not plan.get('transient'):
                    time.sleep(.45)
                    after_xml=wait_state(slug,plan.get('after',[]),seconds=4,require_route=not plan.get('overlayOpen'),require_marker=False)
                after=save_state(stem,'after',after_xml)
                rec.wait(timeout=recording_seconds+18)
            finally:
                if rec.poll() is None:rec.terminate();rec.wait(timeout=5)
                if armed is not None and armed[0].poll() is None:armed[0].terminate();armed[0].wait(timeout=5)
        if rec.returncode:raise RuntimeError('Actual native screenrecord failed')
        transport=pull_raw(remote,local)
        try:adb('shell','rm','-f',remote)
        except Exception:pass
        (OUT/(stem+'-input.json')).write_text(json.dumps(receipts,indent=2))
        if after['themePixelEvidence']['themeDecoded']!=THEME:raise RuntimeError('Actual after screenshot theme mismatch')
        phase='decode'
        probe=json.loads(subprocess.check_output(['ffprobe','-v','error','-select_streams','v:0','-show_streams','-show_frames','-of','json',str(local)],timeout=30))
        (OUT/(stem+'-ffprobe.json')).write_text(json.dumps(probe,indent=2))
        stream=probe['streams'][0];pts=[float(f['best_effort_timestamp_time']) for f in probe['frames']]
        if (stream['width'],stream['height'])!=(540,1200) or not pts or not all(a<b for a,b in zip(pts,pts[1:])):
            raise RuntimeError('Actual native raw PTS/profile invalid')
        visual=visual_movie(local,OUT/before['file'],OUT/after['file'],static)
        try:clock=read_winscope(local)
        except Exception as e:clock={'status':'UNAVAILABLE_OR_UNVERIFIED','reason':str(e)}
        (OUT/(stem+'-winscope.json')).write_text(json.dumps(clock,indent=2))
        ts=clock.get('nativeFrameElapsedNs',[])
        for receipt in receipts:
            native=receipt.get('nativeSdkReceipt')
            if native and len(ts)==len(pts):
                down=int(native['span_touch_down_elapsed_ns']);up=int(native['span_touch_up_delivery_end_elapsed_ns'])
                if ts[0]<=down<=ts[-1]:
                    receipt['actualOverlayAnchorPtsSeconds']=pts[0]+(down-ts[0])/1e9
                    receipt['actualInputClockBrackets']=ts[0]<=down and ts[-1]>=up
        qualified=visual['themeEveryDecodedFrame'] and visual['visualStateQualified'] and visual['decodedFrames']==len(pts) and (static or len(pts)>=3)
        meta={'componentId':slug,'theme':THEME,'themeSource':'Actual Span theme and OS night mode; decoded native pixel evidence',
          'sourceCommit':SOURCE,'captureHarnessCommit':os.environ['GITHUB_SHA'],'sourceRun':os.environ['GITHUB_RUN_ID'],
          'sourceApkSha256':os.environ['SPAN_APK_SHA'],'apkCaptureSourceCommit':os.environ.get('SPAN_APK_CAPTURE_SHA'),'apkSourceRun':os.environ.get('SPAN_APK_RUN'),'fixture':'actual-source-gallery-route','nativeLaunchMarker':launch_marker,
          'presentationOnly':static,'presentationReason':plan.get('presentationOnly'),'rendererTier':'Android opaque theme fallback' if slug=='glass-view' else 'plain fallback' if slug.startswith('glass-') else 'native Android',
          'routeTitle':title(slug),'initialRoute':initial_route,'initialRouteMarkerObserved':True,'actualBefore':node_state(before_xml,plan.get('before',[])),'actualAfter':node_state(after_xml,plan.get('after',[])),
          'actualStateEndpointsPassed':True,'before':before,'after':after,'inputEvents':receipts,
          'video':local.name,'sha256':digest(local),'rawFrames':len(pts),'firstPts':pts[0],'lastPts':pts[-1],
          'widthPx':540,'heightPx':1200,'avgFrameRate':stream['avg_frame_rate'],'rFrameRate':stream['r_frame_rate'],
          'actualOsNightMode':adb('shell','cmd','uimode','night'),'nativeDisplaySize':adb('shell','wm','size'),'nativeDensity':adb('shell','wm','density'),'sdk':adb('shell','getprop','ro.build.version.sdk'),
          'nativeFrameClockStatus':clock.get('status'),'visualQualification':visual,'qualified':qualified,
          'nativeRawTransport':transport,'captureMethod':'Original actual Android native screenrecord VFR; no synthesized/held/interpolated frames or click overlays'}
        (OUT/(stem+'.json')).write_text(json.dumps(meta,indent=2))
        print(stem,'actual state passed, decoded frames',len(pts),'qualified',qualified,flush=True)
        return meta
    except Exception as e:
        try:
            if 'remote' in locals() and 'local' in locals() and not local.exists():
                try:pull_raw(remote,local)
                except Exception:pass
            if 'receipts' in locals():(OUT/(stem+'-input.json')).write_text(json.dumps(receipts,indent=2))
            x=snapshot();(OUT/(stem+'-failure.xml')).write_text(x);screen(OUT/(stem+'-failure.png'))
            (OUT/(stem+'-logcat.txt')).write_text(adb('logcat','-d','-s','flutter:I','ActivityTaskManager:I'))
        except Exception:pass
        result={'componentId':slug,'theme':THEME,'sourceCommit':SOURCE,'captureHarnessCommit':os.environ['GITHUB_SHA'],
                'sourceRun':os.environ['GITHUB_RUN_ID'],'qualified':False,'failurePhase':phase,'error':str(e)}
        (OUT/(stem+'-failure.json')).write_text(json.dumps(result,indent=2))
        print(stem,'FAILED',phase,str(e),flush=True)
        return result
adb('shell','input','keyevent','KEYCODE_WAKEUP');adb('shell','wm','dismiss-keyguard')
adb('shell','cmd','uimode','night','yes' if THEME=='dark' else 'no')
adb('shell','settings','put','global','stay_on_while_plugged_in','7')
adb('shell','settings','put','system','show_touches','0')
adb('shell','settings','put','system','pointer_location','0')
known='com.google.android.apps.nexuslauncher'
if 'package:'+known in adb('shell','pm','list','packages',known).splitlines():adb('shell','am','force-stop',known)
if 'chat-attachment' in PLAN:
    fixture=OUT/'Span-demo.txt';fixture.write_text('Span native gallery demo attachment\n')
    adb('shell','mkdir','-p','/sdcard/Download');adb('push',fixture,'/sdcard/Download/Span-demo.txt')
    adb('shell','am','broadcast','-a','android.intent.action.MEDIA_SCANNER_SCAN_FILE','-d','file:///sdcard/Download/Span-demo.txt')
results=[]
for slug,plan in PLAN.items():
    results.append(capture(slug,plan))
    (OUT/'manifest.json').write_text(json.dumps({'sourceCommit':SOURCE,'captureHarnessCommit':os.environ['GITHUB_SHA'],
        'theme':THEME,'results':results},indent=2))
print('Actual qualified',sum(x['qualified'] for x in results),'of',len(results),flush=True)
if not all(x['qualified'] for x in results):raise RuntimeError('Incomplete actual native preview qualification; see retained per-case evidence')
