#!/usr/bin/env python3
"""Record actual user-facing Kotlin glass and advanced component interactions.
Actual native screenrecord VFR, or measured native framebuffer samples when the headless encoder omits static intervals. No synthetic motion, speed adjustment or interpolation.
"""
import argparse, hashlib, json, os, pathlib, re, subprocess, tempfile, time, threading, xml.etree.ElementTree as ET
from datetime import datetime, timezone

PLAY = {
    'glass-switch': ('switch','toggle-sequence','On','glass-feedback',None),
    'glass-card': ('Details','three-same','Details 3','glass-feedback',None),
    'chat-attachment': ('attachment-remove-sample','picker-cancel-remove','0 attachment(s)','advanced-feedback','attachment-add'),
    'date-picker': ('date-trigger','date-live-confirm','Date selected','advanced-feedback','Confirm'),
}
PACKAGE='dev.span.catalog';SIZE=(720,1280)

def run(*args,timeout=30,binary=False):
    result=subprocess.run(args,stdout=subprocess.PIPE,stderr=subprocess.PIPE,timeout=timeout)
    if result.returncode:raise RuntimeError(f'Native command failed {args[0]}: '+result.stderr.decode('utf-8','replace'))
    return result.stdout if binary else result.stdout.decode('utf-8','replace').strip()
def adb(*args,**kwargs):return run('adb',*map(str,args),**kwargs)
def shell(*args,**kwargs):return adb('shell',*args,**kwargs)
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def xml():
    path='/sdcard/span-expanded.xml'
    shell('rm','-f',path)
    result=shell('uiautomator','dump','--compressed',path,timeout=15)
    if 'ERROR' in result:raise RuntimeError('Actual hierarchy dump failed: '+result)
    return shell('cat',path)
def nodes(data):return list(ET.fromstring(data).iter('node'))
def bounds(node):
    b=[int(x) for x in re.findall(r'\d+',node.get('bounds',''))]
    return b if len(b)==4 and b[2]>b[0] and b[3]>b[1] else None
def field(n,key):return n.get(key,'')
def find(data,label,actionable=True):
    root=ET.fromstring(data);parents={child:parent for parent in root.iter() for child in parent}
    found=[]
    for n in root.iter('node'):
        b=bounds(n)
        if not b or field(n,'enabled')=='false':continue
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
    awake()
    shell('am','force-stop',PACKAGE)
    result=shell('am','start','-W','-n',PACKAGE+'/.MainActivity','--es','span_capture_component',component)
    if 'Error:' in result:raise RuntimeError(result)
    time.sleep(.8)
    last='';err=''
    for n in range(8):
        try:
            data=xml();last=data
            title=' '.join(w.capitalize() for w in component.removeprefix('motion-').split('-'))
            labels=[field(x,'text') for x in nodes(data)]
            if 'Live preview' in labels and title in labels:return data
        except Exception as exc:err=repr(exc)
        time.sleep(.5)
    labels=[(field(x,'text'),field(x,'content-desc')) for x in nodes(last) if field(x,'text') or field(x,'content-desc')] if last else []
    resumed=[x.strip() for x in shell('dumpsys','activity','activities').splitlines() if 'mResumedActivity' in x or 'topResumedActivity' in x]
    raise RuntimeError(f'Actual capture route did not open {component}; launch {result!r}; latest labels {labels[:16]}; actual resumed {resumed}; dump {err}')
def snap(path):path.write_bytes(adb('exec-out','screencap','-p',binary=True))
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
    if kind=='picker-cancel-remove':
        attach=find(data,extra)
        # Preflight requires the actual native Android chooser, not a fake sheet.
        touch(attach);time.sleep(1.0)
        resumed=[line for line in shell('dumpsys','activity','activities').splitlines() if 'mResumedActivity' in line or 'topResumedActivity' in line]
        if not any('documentsui' in line.lower() for line in resumed):raise RuntimeError('Actual Android documents chooser not observed')
        shell('input','keyevent',4);time.sleep(.6)
        data=launch(component);b=find(data,label);second=find(data,extra)
    elif kind=='date-live-confirm':
        touch(b);time.sleep(1.0)
        second=find(xml(),extra)
        if second[2]-second[0]>350:raise RuntimeError(f'Actual Confirm target merged unexpectedly: {second}')
        data=launch(component);b=find(data,label)
    def action():
        if kind in ('toggle-sequence','three-same'):
            for i in range(3):
                touch(b)
                if i<2:time.sleep(.75)
        elif kind=='picker-cancel-remove':
            touch(second);time.sleep(1.25)
            shell('input','keyevent',4);time.sleep(.75)
            touch(b)
        elif kind=='date-live-confirm':
            touch(b);time.sleep(1.0)
            # Resolve the actual visible, settled native date dialog during the recorded interaction.
            live=find(xml(),extra)
            if live[2]-live[0]>350:raise RuntimeError(f'Actual Confirm target too wide: {live}')
            second[:]=live
            touch(live)
        else:raise RuntimeError(kind)
    return data,b,second,action,expected,tag,kind

def record_sampled(raw,tmp,action,seconds):
    """Record actual framebuffer PNGs on monotonic native-adb timestamps.
    A stationary UI may not yield MediaCodec samples on headless emulator.
    The frames are genuinely captured, not interpolated, looped or held.
    """
    frames=[];errors=[];ready=threading.Event();timing={}
    start=time.monotonic()
    def gesture():
        try:
            if not ready.wait(5):raise RuntimeError('No actual initial native frame')
            delay=.9-(time.monotonic()-start)
            if delay>0:time.sleep(delay)
            timing['dispatch']=time.monotonic()-start
            action()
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
    if len(frames)<15 or distinct<4:raise RuntimeError(f'Insufficient actual sampled frames {len(frames)}, distinct {distinct}')
    timeline=pathlib.Path(tmp)/'frames.txt'
    with timeline.open('w') as out:
        for i,(timestamp,path) in enumerate(frames):
            out.write(f"file '{path}'\n")
            if i<len(frames)-1:
                out.write(f"duration {frames[i+1][0]-timestamp:.6f}\n")
    # Each sampled frame gets its measured interval to the next actual frame.
    # The final decoded frame is an actual screenshot; no extrapolated tail.
    run('ffmpeg','-y','-v','error','-f','concat','-safe','0','-i',str(timeline),'-an','-fps_mode','vfr',
        '-c:v','libx264','-crf','17','-preset','fast','-pix_fmt','yuv420p','-video_track_timescale','1000',str(raw),timeout=120)
    return timing['dispatch'],dict(sampleCount=len(frames),distinctSourceFrames=distinct,
        captureElapsedMs=round((frames[-1][0]-frames[0][0])*1000),
        sampleElapsedMs=[round((t-frames[0][0])*1000,3) for t,_ in frames])

def capture(component,dest,sampled=False,prepare_action=action_for,reader=actual_feedback,validator=valid_state):
    data=launch(component);data,b,second,action,expected,tag,kind=prepare_action(component,data)
    before=reader(data,tag)
    if validator(before,expected):raise RuntimeError("Initial state already equals target")
    evidence=dest/'diagnostics';evidence.mkdir(exist_ok=True)
    before_png=evidence/(component+'-before.png');after_png=evidence/(component+'-after.png')
    (evidence/(component+'-before.xml')).write_text(data);snap(before_png)
    remote='/sdcard/span-expanded-'+component+'.mp4'
    shell('rm','-f',remote)
    # Multistep native flows need time for actual platform popup/IME transitions.
    seconds=7
    with tempfile.TemporaryDirectory() as tmp:
        raw=pathlib.Path(tmp)/'raw.mp4'
        sampling={}
        if sampled:
            dispatch,sampling=record_sampled(raw,tmp,action,seconds)
        else:
            start=time.monotonic()
            rec=subprocess.Popen(['adb','shell','screenrecord','--size','720x1280','--bit-rate','5000000','--time-limit',str(seconds),remote])
            try:
                time.sleep(.9);dispatch=time.monotonic()-start
                if rec.poll() is not None:raise RuntimeError("Native recorder ended before gesture")
                action();rec.wait(timeout=seconds+15)
                if rec.returncode:raise RuntimeError("Native screenrecord failed")
            finally:
                if rec.poll() is None:rec.terminate();rec.wait(timeout=8)
            adb('pull',remote,raw);shell('rm','-f',remote)
        post,actual=await_feedback(tag,expected,reader=reader,validator=validator)
        (evidence/(component+'-after.xml')).write_text(post);snap(after_png)
        raw_info=json.loads(run('ffprobe','-v','error','-show_streams','-show_format','-of','json',str(raw)))
        dur=float(raw_info['format']['duration'])
        if dur<2.0 or dur>seconds+.4:raise RuntimeError(f'Raw duration invalid: {dur:.3f}')
        # Keep actual hardware timestamps. Encode compatible H264 without adding or interpolating frames.
        path=dest/'kotlin'/(component+'.mp4')
        run('ffmpeg','-y','-v','error','-i',str(raw),'-an','-vf','setpts=PTS-STARTPTS,scale=720:1280:force_original_aspect_ratio=decrease,pad=720:1280:(ow-iw)/2:(oh-ih)/2','-fps_mode','vfr','-video_track_timescale','1000','-c:v','libx264','-crf','21','-preset','fast','-pix_fmt','yuv420p','-movflags','+faststart',str(path),timeout=100)
        info=json.loads(run('ffprobe','-v','error','-show_streams','-show_format','-of','json',str(path)))
        stream=next(x for x in info['streams'] if x['codec_type']=='video');duration=round(float(info['format']['duration'])*1000)
        assert stream['width']==720 and stream['height']==1280 and stream['codec_name']=='h264' and stream['pix_fmt']=='yuv420p'
        assert 2000<=duration<=7500,f'Duration {duration}'
        hashes=run('ffmpeg','-v','error','-i',str(path),'-f','framemd5','-',timeout=50)
        unique=len({line.rsplit(',',1)[-1].strip() for line in hashes.splitlines() if line and not line.startswith('#')})
        if unique<4:raise RuntimeError("Native video lacks meaningful distinct frames")
        # Actual last decoded frame and pre/post screen evidence, for visual review.
        run('ffmpeg','-y','-v','error','-i',str(path),'-vf','reverse','-frames:v','1',str(evidence/(component+'-last.png')),timeout=90)
        return dict(componentId=component,framework='kotlin',file=f'kotlin/{component}.mp4',
                    sourceCommit=os.environ['SPAN_KOTLIN_SOURCE_COMMIT'],sourceBuildRun=os.environ['SPAN_KOTLIN_SOURCE_RUN'],sourceBuildArtifact=os.environ['SPAN_KOTLIN_SOURCE_ARTIFACT'],sourceApkSha256=os.environ['SPAN_KOTLIN_APK_SHA256'],captureHarnessCommit=os.environ['GITHUB_SHA'],sourceRun=f"https://github.com/{os.environ['GITHUB_REPOSITORY']}/actions/runs/{os.environ['GITHUB_RUN_ID']}",
                    device=dict(platform='android',name=shell('getprop','ro.product.model'),osVersion=shell('getprop','ro.build.version.release'),simulator=True),
                    interaction=f'Native {kind}; actual state {before!r} → {actual!r}',durationMs=duration,width=720,height=1280,
                    bytes=path.stat().st_size,sha256=sha(path),capturedAt=datetime.now(timezone.utc).isoformat(),theme='light',
                    gestureBoundsPx=b,secondaryGestureBoundsPx=second,gestureDispatchSecondsAfterHostRecordStart=dispatch,
                    recording=dict(nativeSourceDurationMs=round(dur*1000),timelineScale=1.0,normalizedDurationMs=duration,finalFrameHoldMs=0,
                        method=('Actual Android framebuffer captures at measured real timestamps; VFR H264 encoding, no synthetic frames or tail hold' if sampled else 'Actual Android screenrecord, original VFR timestamps; H264 compatible encode only'),distinctDecodedFrames=unique,**sampling),
                    assertedBefore=before,assertedAfter=actual,beforeSha256=sha(before_png),afterSha256=sha(after_png))

def main():
    p=argparse.ArgumentParser();p.add_argument('--output',type=pathlib.Path,required=True);p.add_argument('--shard',type=int,default=0);p.add_argument('--shards',type=int,default=3);p.add_argument('--ids',nargs='+',default=[])
    args=p.parse_args();args.output.mkdir(parents=True,exist_ok=True);(args.output/'kotlin').mkdir(exist_ok=True)
    shell('wm','size','720x1280');shell('wm','density','200');awake()
    for key in ['window_animation_scale','transition_animation_scale','animator_duration_scale']:shell('settings','put','global',key,'1')
    shell('settings','put','system','show_touches','1')
    ids=args.ids or [k for n,k in enumerate(PLAY) if n%args.shards==args.shard]
    entries=[];errors={}
    for component in ids:
        for attempt in range(3):
            try:
                result=capture(component,args.output,sampled=(attempt>0));entries.append(result)
                print(component,result['interaction'],result['durationMs'],flush=True);break
            except Exception as exc:
                (args.output/'kotlin'/(component+'.mp4')).unlink(missing_ok=True)
                print(component,'capture rejected',repr(exc),flush=True)
                if attempt==2:errors[component]=repr(exc)
        (args.output/'manifest.json').write_text(json.dumps({'schemaVersion':1,'videos':entries},indent=2)+'\n')
    (args.output/'errors.json').write_text(json.dumps(errors,indent=2))
    assert len(entries)==len(ids),f'{len(entries)}/{len(ids)} captured: {errors}'

if __name__=='__main__':main()
