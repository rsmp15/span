#!/usr/bin/env python3
"""Record actual user-facing Kotlin glass and advanced component interactions.
Actual native screenrecord VFR, or measured native framebuffer samples when the headless encoder omits static intervals. No synthetic motion, speed adjustment or interpolation.
"""
import argparse, hashlib, json, os, pathlib, re, subprocess, tempfile, time, threading, xml.etree.ElementTree as ET, shutil, zipfile, io, base64
from PIL import Image, ImageChops, ImageStat
from winscope import read_winscope
from datetime import datetime, timezone

PLAY = {
    'glass-button': ('Continue','tap','Pressed 1','glass-feedback',None),
    'glass-toolbar': ('Share','tap','Share','glass-feedback',None),
    'glass-tab-bar': ('Saved','tap','Saved','glass-feedback',None),
    'glass-navigation-bar': ('Done','tap','Done','glass-feedback',None),
    'glass-morphing-controls': ('+','two-taps','Photo','glass-feedback','Photo'),
    'glass-sheet': ('Open panel','two-taps','Done','glass-feedback','Done'),
    'glass-search-bar': ('EditText','type','Search: Notes','glass-feedback','Notes'),
    'glass-segmented-control': ('Week','tap','Week','glass-feedback',None),
    'glass-slider': ('slider','slider','Volume ','glass-feedback',None),
    'glass-switch': ('switch','tap','On','glass-feedback',None),
    'glass-menu': ('Options','two-taps','Share','glass-feedback','Share'),
    'glass-card': ('Details','tap','Details 1','glass-feedback',None),
    'autocomplete': ('advanced-choice-input','type-select','Selected: Texas','advanced-feedback',('Te','choice-us-tx')),
    'combo-box': ('advanced-choice-input','type-select','Selected: Lisbon','advanced-feedback',('Lisbon','custom-choice')),
    'morph-tabs': ('Week','tap','View: week','advanced-feedback',None),
    'number-stepper': ('step-increase','tap','Quantity: 3','advanced-feedback',None),
    'progress-bar': ('Advance','tap','Progress: 55%','advanced-feedback',None),
    'progress-circle': ('Advance','tap','Progress: 55%','advanced-feedback',None),
    'date-picker': ('date-trigger','two-taps','Date selected','advanced-feedback','date-confirm'),
    'flip-card': ('flip-card','tap','Back','advanced-feedback',None),
    'timeline': ('Shipped','tap','Selected: shipped','advanced-feedback',None),
    'model-selector': ('model-trigger','two-taps','Mode: deep','advanced-feedback','model-deep'),
    'chat-attachment': ('attachment-remove-sample','tap','0 attachment(s)','advanced-feedback',None),
    'motion-parallax-carousel': ('advanced-carousel','left','Page: summit','advanced-feedback',None),
    'motion-stack-carousel': ('advanced-carousel','left','Page: summit','advanced-feedback',None),
    'motion-swipe-actions': ('swipe-row','swipe-tap','Saved','advanced-feedback','swipe-save'),
    'motion-draggable-card': ('draggable-card','drag','Dropped: ','advanced-feedback',None),
}
PACKAGE='dev.span.catalog';SIZE=(720,1280)
THEME='light';RECORD_START=None;INPUTS=[];INITIAL_IME_DISMISSED=False;TRANSIENT_ROI=None;ACTUAL_DYNAMIC_BOUNDS=[];GEOMETRY_BASIS='actual native accessibility target bounds'
PRODUCT_SOURCE='ccafd40fe480fb6872881ebcc90efd44415a8a1b'

def run(*args,timeout=30,binary=False):
    result=subprocess.run(args,stdout=subprocess.PIPE,stderr=subprocess.PIPE,timeout=timeout)
    if result.returncode:raise RuntimeError(f'Native command failed {args[0]}: '+result.stderr.decode('utf-8','replace'))
    return result.stdout if binary else result.stdout.decode('utf-8','replace').strip()
def adb(*args,**kwargs):return run('adb',*map(str,args),**kwargs)
def shell(*args,**kwargs):
    mark=RECORD_START is not None and args and (args[0]=='input' or str(args[0]).startswith('input '))
    before_uptime=None;after_uptime=None
    if mark:
        try:before_uptime=float(adb('shell','cat','/proc/uptime').split()[0])
        except Exception:pass
    start=time.monotonic()
    result=adb('shell',*args,**kwargs)
    end=time.monotonic()
    if mark:
        try:after_uptime=float(adb('shell','cat','/proc/uptime').split()[0])
        except Exception:pass
        INPUTS.append({'nativeCommand':[str(x) for x in args],
          'hostStartSecondsAfterRecordStart':round(start-RECORD_START,6),
          'hostEndSecondsAfterRecordStart':round(end-RECORD_START,6),
          'deviceElapsedRealtimeBeforeCommandSeconds':before_uptime,'deviceElapsedRealtimeAfterCommandSeconds':after_uptime,
          'deviceClockReceiptNote':'Actual /proc/uptime bracket, 10ms resolution; not exact delivered gesture timestamp'})
    return result
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def xml():
    if os.environ.get('SPAN_NATIVE_SDK_DUMP')=='1':
        result=adb('shell','am','instrument','-w','-r','-e','action','dump','dev.span.nativecapture/.CaptureInstrumentation',timeout=25)
        prefix='INSTRUMENTATION_RESULT: span_xml_base64='
        encoded=next((line[len(prefix):].strip() for line in result.splitlines() if line.startswith(prefix)),None)
        if not encoded or 'INSTRUMENTATION_CODE: -1' not in result:raise RuntimeError('Actual SDK active-root hierarchy failed '+result[-900:])
        return base64.b64decode(encoded).decode('utf-8')
    path='/sdcard/span-expanded.xml'
    shell('rm','-f',path)
    result=shell('uiautomator','dump','--compressed',path,timeout=15)
    if 'ERROR' in result:raise RuntimeError('Actual hierarchy dump failed: '+result)
    return shell('cat',path)
def nodes(data):return [x for x in ET.fromstring(data).iter('node') if x.get('visible-to-user','true')!='false']
def bounds(node):
    b=[int(x) for x in re.findall(r'\d+',node.get('bounds',''))]
    return b if len(b)==4 and b[2]>b[0] and b[3]>b[1] else None
def field(n,key):return n.get(key,'')
def find(data,label,actionable=True):
    root=ET.fromstring(data);parents={child:parent for parent in root.iter() for child in parent}
    found=[]
    for n in root.iter('node'):
        b=bounds(n)
        if not b or field(n,'enabled')=='false' or field(n,'visible-to-user')=='false':continue
        t=field(n,'text'); d=field(n,'content-desc');rid=field(n,'resource-id');cls=field(n,'class')
        if label==rid or rid.endswith('/'+label):rank=0
        elif label in (t,d):rank=1
        elif label=='slider' and cls.endswith('SeekBar'):rank=0
        elif label=='switch' and (cls.endswith('Switch') or field(n,'checkable')=='true'):rank=0
        elif label=='EditText' and cls.endswith('EditText'):rank=0
        elif label.lower() in t.lower() or label.lower() in d.lower():rank=4
        else:continue
        target=n
        if actionable and label not in ('slider','EditText','advanced-choice-input','advanced-carousel','draggable-card','swipe-row'):
            while target.tag=='node' and field(target,'clickable')!='true' and field(target,'checkable')!='true':
                parent=parents.get(target)
                if parent is None or parent.tag!='node' or not bounds(parent):break
                target=parent
            if field(target,'clickable')!='true' and field(target,'checkable')!='true':target=n
        found.append((rank,bounds(target),field(n,'text'),field(n,'resource-id')))
    if not found:
        alternative={'date-confirm':'Confirm','model-deep':'Depth','choice-us-tx':'Texas','custom-choice':'Use "Lisbon"','step-increase':'+','flip-card':'Review card','attachment-remove-sample':'Remove','swipe-save':'Save'}.get(label)
        if alternative:return find(data,alternative,actionable)
        raise RuntimeError("Missing visible native target "+label)
    found.sort(key=lambda f:f[0]);return found[0][1]

def actual_feedback(data,tag):
    for n in nodes(data):
        rid=field(n,'resource-id')
        if rid==tag or rid.endswith('/'+tag):
            return field(n,'text') or field(n,'content-desc')
    raise RuntimeError("Actual feedback semantic missing: "+tag)
def valid_state(actual,expected):
    if expected=='Volume ':
        m=re.fullmatch(r'Volume (\d+)%',actual)
        return bool(m and int(m.group(1))>=64)
    if expected=='Dropped: ':
        return actual.startswith(expected) and actual!='Dropped: 0, 0'
    return actual==expected
def await_feedback(tag,expected,max_wait=12,reader=actual_feedback,validator=valid_state):
    end=time.monotonic()+max_wait
    while time.monotonic()<end:
        try:
            data=xml();actual=reader(data,tag)
            if validator(actual,expected):return data,actual
        except Exception:pass
        time.sleep(.45)
    raise RuntimeError(f'Expected real {tag} state {expected!r}; latest {actual if "actual" in locals() else "missing"}')
def awake():
    shell('input','keyevent','KEYCODE_WAKEUP')
    shell('wm','dismiss-keyguard')
    shell('svc','power','stayon','true')
    time.sleep(.4)
def launch(component):
    global INITIAL_IME_DISMISSED
    awake()
    shell('am','force-stop',PACKAGE)
    result=shell('am','start','-W','-n',PACKAGE+'/.MainActivity','--es','span_capture_component',component,'--es','span_capture_theme',THEME)
    if 'Error:' in result:raise RuntimeError(result)
    time.sleep(.8)
    last='';err=''
    for n in range(8):
        try:
            data=xml();last=data
            title=' '.join(w.capitalize() if w!='otp' else 'OTP' for w in component.removeprefix('motion-').split('-'))
            labels=[field(x,'text') for x in nodes(data)]
            # A real observed OS dialog may block the resumed gallery on an
            # unhealthy runner. Only in the approved missing-only repair, close
            # the positively identified Pixel Launcher ANR at its live bounds.
            if os.environ.get('SPAN_RECOVER_LAUNCHER_ANR')=='1' and "Pixel Launcher isn't responding" in labels:
                target=find(data,'Close app')
                print('Observed Pixel Launcher ANR before native recording; closing actual dialog at',target,flush=True)
                touch(target);time.sleep(.8)
                continue
            library=('SPAN / GLASS' if component.startswith('glass-') and component!='glass-view' else
                'SPAN / ADVANCED' if component in ('autocomplete','combo-box','morph-tabs','number-stepper','progress-bar','progress-circle','date-picker','flip-card','timeline','model-selector','chat-attachment','motion-parallax-carousel','motion-stack-carousel','motion-swipe-actions','motion-draggable-card') else
                'SPAN / MOTION' if component.startswith('motion-') else 'SPAN / CORE')
            if 'Live preview' in labels and title in labels and library in labels and any(field(x,'resource-id').endswith('span-capture-'+THEME) or field(x,'content-desc')=='Span capture appearance: '+THEME.capitalize() for x in nodes(data)):
                # Native input fields sometimes acquire focus and leave the IME
                # visible on launch. Close only an actually focused field's visible
                # keyboard before recording; retain the full strict theme margin gate.
                focused=any(field(x,'class').endswith('EditText') and field(x,'focused')=='true' for x in nodes(data))
                if focused:
                    actual=theme_proof(io.BytesIO(adb('exec-out','screencap','-p',binary=True)))
                    if actual['actualMarginPixelMatchFraction']<.98:
                        shell('input','keyevent','4');time.sleep(.45)
                        refreshed=xml()
                        if not any(field(x,'text')==title for x in nodes(refreshed)):raise RuntimeError('Actual route changed while dismissing initial IME')
                        data=refreshed;INITIAL_IME_DISMISSED=True
                return data
        except Exception as exc:err=repr(exc)
        time.sleep(.5)
    labels=[(field(x,'text'),field(x,'content-desc')) for x in nodes(last) if field(x,'text') or field(x,'content-desc')] if last else []
    resumed=[x.strip() for x in shell('dumpsys','activity','activities').splitlines() if 'mResumedActivity' in x or 'topResumedActivity' in x]
    raise RuntimeError(f'Actual capture route did not open {component}; launch {result!r}; latest labels {labels[:16]}; actual resumed {resumed}; dump {err}')
def snap(path):path.write_bytes(adb('exec-out','screencap','-p',binary=True))
def theme_proof(path):
    im=Image.open(path).convert('RGB')
    if im.size!=SIZE:raise RuntimeError('Actual device screenshot size '+str(im.size))
    expected=(6,6,7) if THEME=='dark' else (245,245,245)
    coords=[(x,y) for x in (5,9,710,714) for y in range(130,1150,10)]
    values=[im.getpixel(p) for p in coords]
    matches=sum(all(abs(a-b)<=3 for a,b in zip(v,expected)) for v in values)
    return {'expectedBackgroundRGB':expected,'actualMarginPixelMatchFraction':matches/len(values),
            'marginSamples':len(values),'actualSizePx':list(im.size)}
def end_frame_similarity(path,png):
    a=Image.open(path).convert('RGB');b=Image.open(png).convert('RGB')
    if a.size!=b.size:return 255.
    a=a.crop((24,100,696,1180));b=b.crop((24,100,696,1180))
    return sum(ImageStat.Stat(ImageChops.difference(a,b)).mean)/3
def endpoint_pixels(before,after,last):
    def crop(p):return Image.open(p).convert('RGB').crop((24,100,696,1180))
    a,b,c=crop(before),crop(after),crop(last)
    rgb=ImageChops.difference(a,b).split()
    mask=ImageChops.lighter(ImageChops.lighter(rgb[0],rgb[1]),rgb[2]).point(lambda p:255 if p>=24 else 0)
    count=mask.histogram()[255]
    if count<20:return {'changedPixels':count,'status':'insufficient changed pixels'}
    eb=sum(ImageStat.Stat(ImageChops.difference(c,a),mask).mean)/3
    ea=sum(ImageStat.Stat(ImageChops.difference(c,b),mask).mean)/3
    return {'changedPixels':count,'lastToBeforeMeanRGB':eb,'lastToAfterMeanRGB':ea,
        'status':'actual endpoint visually closer to after' if ea+2<eb else 'ambiguous or stale actual endpoint'}
def transient_roi_proof(raw,before_png,pts,roi):
    if not roi:raise RuntimeError('Actual transient source ROI not established')
    x1,y1,x2,y2=(int(v)//2*2 for v in roi);roi=[x1,y1,x2,y2];w=x2-x1;h=y2-y1
    if w<1 or h<1:raise RuntimeError('Invalid actual source ROI')
    original=Image.open(before_png).convert('RGB').crop((x1,y1,x2,y2))
    decoded=run('ffmpeg','-v','error','-i',str(raw),'-map','0:v:0','-vf',f'crop={w}:{h}:{x1}:{y1}','-fps_mode','passthrough','-pix_fmt','rgb24','-f','rawvideo','-',binary=True,timeout=60)
    size=w*h*3
    if len(decoded)!=size*len(pts):raise RuntimeError('Actual transient ROI raw decoded frame count mismatch')
    changed=[]
    for i in range(len(pts)):
        frame=Image.frombytes('RGB',(w,h),decoded[i*size:(i+1)*size])
        rgb=ImageChops.difference(frame,original).split()
        mask=ImageChops.lighter(ImageChops.lighter(rgb[0],rgb[1]),rgb[2]).point(lambda p:255 if p>=24 else 0)
        changed.append(mask.histogram()[255])
    best=max(range(len(changed)),key=lambda i:changed[i])
    result={'roiPx':roi,'maxChangedPixels':changed[best],'actualChangedFrameCount':sum(k>=20 for k in changed),
            'maxChangedOriginalPtsSeconds':pts[best],'actualChangedPixelsPerOriginalFrame':changed}
    if result['maxChangedPixels']<50 or result['actualChangedFrameCount']<2:raise RuntimeError('Actual transient source ROI motion not observed '+str(result))
    return result
def pt(b,f=.5,g=.5):return (round(b[0]+(b[2]-b[0])*f),round(b[1]+(b[3]-b[1])*g))
def touch(b):
    x,y=pt(b);shell('input','tap',x,y)
def sweep(b,f1,f2,duration=550):
    x,y=pt(b,f1);x2,y2=pt(b,f2);shell('input','swipe',x,y,x2,y2,duration)
def enter(b,value):
    touch(b);time.sleep(.4);shell('input','text',value)

def action_for(component,data):
    label,kind,expected,tag,extra=PLAY[component]
    b=find(data,label);second=None
    if kind in ('two-taps','type-select','swipe-tap'):
        if kind=='two-taps':touch(b)
        elif kind=='type-select':enter(b,extra[0])
        else:sweep(b,.8,.16)
        time.sleep(.65)
        second=find(xml(),extra[1] if kind=='type-select' else extra)
        data=launch(component);b=find(data,label)
    def action():
        if kind=='tap':touch(b)
        elif kind=='two-taps':
            touch(b);time.sleep(.82);touch(second)
        elif kind=='type':
            enter(b,extra);time.sleep(.5);shell('input','keyevent',4)
        elif kind=='type-select':
            enter(b,extra[0]);time.sleep(.8);touch(second)
        elif kind=='slider':sweep(b,.45,.82,420)
        elif kind=='left':sweep(b,.78,.18,650)
        elif kind=='swipe-tap':
            sweep(b,.8,.16,550);time.sleep(.65);touch(second)
        elif kind=='drag':
            x,y=pt(b);shell('input','swipe',x,y,x+60,y+70,480)
        else:raise RuntimeError(kind)
    return data,b,second,action,expected,tag,kind

def record_sampled(raw,tmp,action,seconds,presentation=False):
    """Record actual framebuffer PNGs on monotonic native-adb timestamps.
    A stationary UI may not yield MediaCodec samples on headless emulator.
    The frames are genuinely captured, not interpolated, looped or held.
    """
    frames=[];errors=[];ready=threading.Event();timing={}
    start=time.monotonic()
    def gesture():
        global RECORD_START
        try:
            if not ready.wait(5):raise RuntimeError('No actual initial native frame')
            delay=.9-(time.monotonic()-start)
            if delay>0:time.sleep(delay)
            timing['dispatch']=time.monotonic()-start
            RECORD_START=start
            try:action()
            finally:RECORD_START=None
        except Exception as exc:errors.append(exc)
    worker=threading.Thread(target=gesture,daemon=True);worker.start()
    while time.monotonic()-start<seconds-.22:
        t0=time.monotonic()
        data=subprocess.check_output(['adb','exec-out','screencap','-p'],timeout=8)
        stamp=(t0+time.monotonic())/2
        if not data.startswith(b'\x89PNG\r\n\x1a\n'):raise RuntimeError('Invalid actual framebuffer')
        frame=pathlib.Path(tmp)/f'frame-{len(frames):04d}.png'
        frame.write_bytes(data);frames.append((stamp,frame))
        if len(frames)>=2:ready.set()
    worker.join(timeout=8)
    if worker.is_alive() or errors:raise RuntimeError(f'Native sampled gesture failed {errors}')
    distinct=len({sha(path) for _,path in frames})
    if len(frames)<15 or distinct<(1 if presentation else 2):raise RuntimeError(f'Insufficient actual sampled frames {len(frames)}, distinct {distinct}')
    timeline=pathlib.Path(tmp)/'frames.txt'
    with timeline.open('w') as out:
        for i,(timestamp,path) in enumerate(frames):
            out.write(f"file '{path}'\noption framerate 1000\n")
            if i<len(frames)-1:
                out.write(f"duration {frames[i+1][0]-timestamp:.6f}\n")
    # Each sampled frame gets its measured interval to the next actual frame.
    # The final decoded frame is an actual screenshot; no extrapolated tail.
    run('ffmpeg','-y','-v','error','-f','concat','-safe','0','-i',str(timeline),'-an','-fps_mode','vfr',
        '-c:v','libx264','-bf','0','-enc_time_base','1:1000','-crf','17','-preset','fast','-pix_fmt','yuv420p','-video_track_timescale','1000',str(raw),timeout=120)
    return timing['dispatch'],dict(sampleCount=len(frames),distinctSourceFrames=distinct,
        captureElapsedMs=round((frames[-1][0]-frames[0][0])*1000),
        sampleElapsedMs=[round((t-frames[0][0])*1000,3) for t,_ in frames],
        firstActualSampleHostSeconds=round(frames[0][0]-start,6),sampleOriginalFiles=[{'file':p.name,'sha256':sha(p)} for _,p in frames])

def capture(component,dest,sampled=False,prepare_action=action_for,reader=actual_feedback,validator=valid_state,presentation=False,visual_only=False,transient=False,autonomous=False):
    global RECORD_START,INPUTS,GEOMETRY_BASIS,INITIAL_IME_DISMISSED,TRANSIENT_ROI,ACTUAL_DYNAMIC_BOUNDS
    INPUTS=[];INITIAL_IME_DISMISSED=False;TRANSIENT_ROI=None;ACTUAL_DYNAMIC_BOUNDS=[];GEOMETRY_BASIS='actual native accessibility target bounds'
    data=launch(component);data,b,second,action,expected,tag,kind=prepare_action(component,data)
    before=reader(data,tag)
    if not (presentation or visual_only or transient) and validator(before,expected):raise RuntimeError("Initial state already equals target")
    evidence=dest/'diagnostics';evidence.mkdir(exist_ok=True)
    before_png=evidence/(component+'-before.png');after_png=evidence/(component+'-after.png')
    (evidence/(component+'-before.xml')).write_text(data);snap(before_png)
    initial_theme=theme_proof(before_png)
    if initial_theme['actualMarginPixelMatchFraction']<.8:raise RuntimeError('Actual theme background not verified '+str(initial_theme))
    remote='/sdcard/span-expanded-'+component+'.mp4'
    shell('rm','-f',remote)
    # Multistep native flows need time for actual platform popup/IME transitions.
    seconds=7 if sampled or kind in ('two-taps','three-taps','cart-sequence','toggle-sequence','type-select','type','swipe-tap','long-drag','follow') else 5
    with tempfile.TemporaryDirectory() as tmp:
        raw=pathlib.Path(tmp)/'raw.mp4'
        sampling={}
        if sampled:
            dispatch,sampling=record_sampled(raw,tmp,action,seconds,presentation)
        else:
            start=time.monotonic()
            rec=subprocess.Popen(['adb','shell','screenrecord','--codec-name','c2.android.avc.encoder','--size','720x1280','--bit-rate','4500000','--time-limit',str(seconds),remote])
            try:
                time.sleep(.9);dispatch=time.monotonic()-start
                if rec.poll() is not None:raise RuntimeError("Native recorder ended before gesture")
                RECORD_START=start
                try:action()
                finally:RECORD_START=None
                rec.wait(timeout=seconds+15)
                if rec.returncode:raise RuntimeError("Native screenrecord failed")
            finally:
                if rec.poll() is None:rec.terminate();rec.wait(timeout=8)
            adb('pull',remote,raw);shell('rm','-f',remote)
        try:post,actual=await_feedback(tag,expected,reader=reader,validator=validator)
        except Exception:
            try:
                (evidence/(component+'-failed-after.xml')).write_text(xml());snap(evidence/(component+'-failed-after.png'))
            except Exception:pass
            raise
        (evidence/(component+'-after.xml')).write_text(post);snap(after_png)
        final_theme=theme_proof(after_png)
        raw_info=json.loads(run('ffprobe','-v','error','-show_streams','-show_format','-of','json',str(raw)))
        dur=float(raw_info['format']['duration'])
        if dur<2.0 or dur>seconds+.4:raise RuntimeError(f'Raw duration invalid: {dur:.3f}')
        # Primary presentation is the byte-identical genuine raw H264. Never
        # re-encode a final sample interval, invent a tail, or alter original PTS.
        path=dest/'kotlin'/(component+'.mp4')
        shutil.copyfile(raw,path)
        info=raw_info
        stream=next(x for x in info['streams'] if x['codec_type']=='video');duration=round(float(info['format']['duration'])*1000)
        assert stream['width']==720 and stream['height']==1280 and stream['codec_name']=='h264' and stream['pix_fmt']=='yuv420p' and stream.get('has_b_frames',0)==0
        assert 2000<=duration<=7500,f'Duration {duration}'
        packets=json.loads(run('ffprobe','-v','error','-select_streams','v:0','-show_packets','-show_entries','packet=pts_time,dts_time,duration_time','-of','json',str(raw)))['packets']
        assert packets and all(x['pts_time']==x['dts_time'] for x in packets),'Original raw B-frame/reordered DTS needs separate compatible review'
        assert all(float(a['pts_time'])<float(b['pts_time']) for a,b in zip(packets,packets[1:])),'Original raw presentation PTS not strictly ordered'
        raw_extent=max(float(x['pts_time'])+float(x['duration_time']) for x in packets)
        last_interval=float(packets[-1]['duration_time'])*1000
        assert abs(raw_extent-float(info['format']['duration']))<=.0011,'Original raw container extent differs from its actual coded sample extent'
        assert sha(path)==sha(raw),'Byte-identical original raw presentation failed'
        def presentation_timestamps(media):
            frame_info=json.loads(run('ffprobe','-v','error','-select_streams','v:0','-show_frames','-show_entries','frame=best_effort_timestamp_time','-of','json',str(media)))
            return [float(x['best_effort_timestamp_time']) for x in frame_info['frames']]
        raw_pts=presentation_timestamps(raw);output_pts=presentation_timestamps(path)
        assert len(raw_pts)==len(output_pts),f'Original actual frame count changed: {len(raw_pts)} -> {len(output_pts)}'
        max_pts_error=max(abs((a-raw_pts[0])-(b-output_pts[0])) for a,b in zip(raw_pts,output_pts))*1000
        assert max_pts_error<=1.05,f'Original presentation PTS changed by {max_pts_error}ms'
        if sampled:
            sample_error=max(abs((p-raw_pts[0])*1000-s) for p,s in zip(raw_pts,sampling['sampleElapsedMs']))
            assert len(raw_pts)==sampling['sampleCount'] and sample_error<=1.05,f'Actual sample timestamp mismatch {sample_error}ms'
        else:sample_error=None
        assert duration+1>=round(output_pts[-1]*1000),'Container duration shorter than actual final presentation PTS'
        hashes=run('ffmpeg','-v','error','-i',str(path),'-map','0:v:0','-fps_mode','passthrough','-enc_time_base','1:90000','-f','framemd5','-',timeout=50)
        decoded_lines=[line for line in hashes.splitlines() if line and not line.startswith('#')]
        assert len(decoded_lines)==len(output_pts),'Explicit passthrough frame MD5 count differs from actual presentation PTS count'
        unique=len({line.rsplit(',',1)[-1].strip() for line in decoded_lines})
        if unique<(3 if autonomous else 1 if presentation else 4 if transient else 2):raise RuntimeError("Native video lacks actual state-change frames")
        if component.startswith('motion-') and not presentation and not sampled and (len(raw_pts)<8 or unique<3):raise RuntimeError('Sparse original native motion capture; retry actual measured framebuffer acquisition')
        # Actual last decoded frame and pre/post screen evidence, for visual review.
        run('ffmpeg','-y','-v','error','-i',str(path),'-vf','reverse','-frames:v','1',str(evidence/(component+'-last.png')),timeout=90)
        actual_change=end_frame_similarity(before_png,after_png)
        if visual_only and (not INPUTS or actual_change<.30):raise RuntimeError(f'Actual visual state change not established: {actual_change:.3f}')
        if transient and not INPUTS:raise RuntimeError('Actual transient interaction not delivered')
        transient_proof=transient_roi_proof(raw,before_png,raw_pts,TRANSIENT_ROI) if transient else None
        actual_endpoint=endpoint_pixels(before_png,after_png,evidence/(component+'-last.png'))
        if not (presentation or transient) and actual_endpoint['status']!='actual endpoint visually closer to after':raise RuntimeError('Actual terminal pixels did not establish observed endpoint '+str(actual_endpoint))
        end_diff=end_frame_similarity(evidence/(component+'-last.png'),after_png)
        if end_diff>10:raise RuntimeError(f'Actual recorded terminal frame differs materially from observed settled state: {end_diff:.2f}')
        original=dest/'raw';original.mkdir(exist_ok=True)
        rawfile=original/(component+'.mp4');shutil.copyfile(raw,rawfile)
        raw_hashes=run('ffmpeg','-v','error','-i',str(raw),'-map','0:v:0','-fps_mode','passthrough','-enc_time_base','1:90000','-f','framemd5','-',timeout=60)
        assert len([line for line in raw_hashes.splitlines() if line and not line.startswith('#')])==len(raw_pts),'Explicit passthrough original decoded hash count differs from actual coded PTS count'
        native_clock=None
        if not sampled:
            try:native_clock=read_winscope(raw)
            except Exception as exc:native_clock={'status':'UNAVAILABLE','reason':str(exc)}
        raw_receipt=original/(component+'-frames.json');raw_receipt.write_text(json.dumps({'originalPresentationPtsSeconds':raw_pts,'decodedFrameMd5':raw_hashes.splitlines(),'decodedFrameMd5Mode':'ffmpeg -fps_mode passthrough -enc_time_base 1:90000; one real decoded checksum per original presentation frame, separately retained native coded PTS','presentationPtsSeconds':output_pts,'actualInputs':INPUTS,'nativeFrameClock':native_clock},indent=2)+'\n')
        sampled_zip=None
        if sampled:
            sampled_zip=original/(component+'-framebuffer.zip')
            # Preserve every actual capture timestamp/hash and each unique original PNG byte string.
            # Identical framebuffer PNG bytes are stored once, with a reversible per-sample reference;
            # no video frames are held, fabricated, omitted or retimed.
            seen=set()
            with zipfile.ZipFile(sampled_zip,'w',compression=zipfile.ZIP_DEFLATED) as archive:
                for item in sampling['sampleOriginalFiles']:
                    item['archiveFile']=item['sha256']+'.png'
                    if item['sha256'] not in seen:
                        archive.write(pathlib.Path(tmp)/item['file'],item['archiveFile']);seen.add(item['sha256'])
            sampling['sampleArchiveLosslessDeduplication']=True
            sampling['uniqueOriginalPngCount']=len(seen)
        return dict(componentId=component,framework='kotlin',file=f'kotlin/{component}.mp4',
                    sourceCommit=PRODUCT_SOURCE,captureHarnessCommit=os.environ['GITHUB_SHA'],sourceRun=f"https://github.com/{os.environ['GITHUB_REPOSITORY']}/actions/runs/{os.environ['GITHUB_RUN_ID']}",
                    device=dict(platform='android',name=shell('getprop','ro.product.model'),osVersion=shell('getprop','ro.build.version.release'),simulator=True),
                    interaction=f'Native {kind}; actual state {before!r} → {actual!r}',durationMs=duration,width=720,height=1280,
                    bytes=path.stat().st_size,sha256=sha(path),capturedAt=datetime.now(timezone.utc).isoformat(),theme=THEME,themeProof={'before':initial_theme,'after':final_theme,'actualThemeRoute':'span-capture-'+THEME,'actualInitialImeDismissed':INITIAL_IME_DISMISSED},
                    presentationOnly=presentation,autonomousMotionEvidence={'originalDistinctDecodedFrames':unique} if autonomous else None,visualOnlyEvidence=visual_only,transientVisualEvidence=transient,actualTransientRoiProof=transient_proof,actualBeforeAfterMeanRGBDifference=actual_change,actualEndpointPixelEvidence=actual_endpoint,geometryBasis=GEOMETRY_BASIS,actualHierarchyMethod=('Android SDK UiAutomation active root, verified instrumentation' if os.environ.get('SPAN_NATIVE_SDK_DUMP')=='1' else 'Android UIAutomator actual native hierarchy'),actualNativeInputs=INPUTS,actualDynamicTargetBounds=ACTUAL_DYNAMIC_BOUNDS,clickOverlay='none in raw or native presentation derivative',
                    rawEvidence={'nativeFrameClockStatus':native_clock.get('status') if native_clock else 'SAMPLED_HOST_MONOTONIC_MIDPOINT','file':str(rawfile.relative_to(dest)),'sha256':sha(rawfile),'frameReceipt':str(raw_receipt.relative_to(dest)),'frameReceiptSha256':sha(raw_receipt),'actualFramebufferArchive':str(sampled_zip.relative_to(dest)) if sampled_zip else None,'actualFramebufferArchiveSha256':sha(sampled_zip) if sampled_zip else None},
                    gestureBoundsPx=b,secondaryGestureBoundsPx=second,gestureDispatchSecondsAfterHostRecordStart=dispatch,
                    recording=dict(primaryPresentationMode='byte-identical original raw H264',rawPresentationExtentMs=round(raw_extent*1000,6),presentationExtentMs=round(raw_extent*1000,6),rawFinalPacketDurationMs=round(last_interval,6),presentationFinalPacketDurationMs=round(last_interval,6),terminalSampleIntervalDeltaMs=0,terminalActualScreenshotMeanRGBDifference=end_diff,nativeSourceDurationMs=round(dur*1000),timelineScale=1.0,normalizedDurationMs=duration,finalFrameHoldMs=0,
                        method=('Actual Android framebuffer captures at measured real timestamps; original VFR H264 byte-identical presentation, no synthetic frames or tail hold' if sampled else 'Actual Android screenrecord original H264 byte-identical presentation, no retiming or tail hold'),distinctDecodedFrames=unique,encodedBFrames=0,originalPresentationFrameCount=len(raw_pts),maxOriginalPresentationPtsErrorMs=round(max_pts_error,3),maxSampleTimestampErrorMs=round(sample_error,3) if sample_error is not None else None,**sampling),
                    assertedBefore=before,assertedAfter=actual,beforeSha256=sha(before_png),afterSha256=sha(after_png))
