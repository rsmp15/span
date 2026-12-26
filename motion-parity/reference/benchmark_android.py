"""Compare real Android capture strategies on the same previously green RN APK.

Native full-size H.264 and half-size H.264, plus authenticated local SDK
display-stream RGB if supported. No interpolation, duplicate insertion,
retiming, mocked widgets, or new application build. A capture method is only
recommended if actual changing-frame sampling improves.
"""
import csv,hashlib,io,json,os,pathlib,re,subprocess,sys,time
import cv2,numpy as np
from PIL import Image
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parents[1]))
from compare import load_clip,process,sample_stats
from assess import timeline,active_frame_quality,state_evidence
from capture_v2 import adb,snapshot,bounds,center,screen

P=pathlib.Path
OUT=P('motion-parity/capture-benchmark');OUT.mkdir(parents=True,exist_ok=True)
SOURCE='13a45304e1996711ab0dc15f700d24d2027a5b6a'
CASES=[('accordion-expand','motion accordion','tap',0),('accordion-collapse','motion accordion','tap',0),
       ('checkbox-select','motion checkbox','hold',350),('checkbox-deselect','motion checkbox','hold',350)]

def digest(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def launch(reset=True):
    # Reuse the exact app package and activity from the successful reference
    # run. Keep concrete diagnostics if an emulator presents another screen.
    package='dev.span.motionref'
    if reset:adb('shell','am','force-stop',package)
    adb('shell','input','keyevent','KEYCODE_WAKEUP')
    adb('shell','wm','dismiss-keyguard')
    adb('shell','cmd','uimode','night','no')
    package_path=adb('shell','pm','path',package)
    if 'package:' not in package_path:raise RuntimeError('Expected reference package was not installed')
    result=adb('shell','am','start','-W','-n',package+'/.MainActivity')
    print('Reference launch:',result,flush=True)
    if 'Error' in result:
        result=adb('shell','monkey','-p',package,'-c','android.intent.category.LAUNCHER','1')
        print('Reference launcher fallback:',result,flush=True)
    last_xml='';last_error=''
    for _ in range(20):
        try:
            last_xml=snapshot()
            return bounds(last_xml,'motion accordion')
        except Exception as error:
            last_error=type(error).__name__+': '+str(error)
            time.sleep(.5)
    (OUT/'launch-ui.xml').write_text(last_xml)
    (OUT/'launch-error.txt').write_text(last_error)
    screen(OUT/'launch-screen.png')
    logs=subprocess.check_output(['adb','logcat','-d','-t','500','AndroidRuntime:E','ReactNativeJS:V','ActivityTaskManager:I','*:S'],text=True)
    (OUT/'launch-logcat.txt').write_text(logs)
    print('Reference launch diagnostics:',last_error,logs[-2500:],flush=True)
    raise RuntimeError('Actual reference screen did not launch: '+last_error)
def gesture(label_box,kind,duration):
    x,y=center(label_box)
    if kind=='hold':adb('shell','input','swipe',x,y,x,y,duration)
    else:adb('shell','input','tap',x,y)
def scaled_bounds(box,ow,oh,w,h):
    return [round(v*(w/ow if i%2==0 else h/oh)) for i,v in enumerate(box)]
def geometry():
    w,h=map(int,re.findall(r'(\d+)x(\d+)',adb('shell','wm','size'))[-1])
    dp=float(re.findall(r'density:\s*(\d+)',adb('shell','wm','density'))[-1])/160
    return w,h,dp
def meta_base(name,kind,duration,box,w,h):
    ow,oh,dp=geometry()
    return {'componentId':name.split('-')[0],'variant':'default' if name.startswith('accordion') else 'primary',
        'fixture':'motion-reference-v1','theme':'light','reducedMotion':False,'platform':'android-emulator',
        'gesture':kind,'transition':name.split('-',1)[1],'gestureDurationMs':duration,
        'sourceCommit':SOURCE,'sourceRun':os.getenv('GITHUB_RUN_ID'),
        'apkSourceRun':'51998128728','apkSourceWorkflowHead':'784ce92827a271578c1c28b447c6e722d4bbc712',
        'gestureBoundsPx':scaled_bounds(box,ow,oh,w,h),'actualOriginalGestureBoundsPx':box,
        'widthPx':w,'heightPx':h,'originalDeviceWidthPx':ow,'originalDeviceHeightPx':oh,
        'density':dp*w/ow,'originalDensity':dp,'sdk':adb('shell','getprop','ro.build.version.sdk')}
def save_csv(path,rows):
    if rows:
        with path.open('w') as f:
            writer=csv.DictWriter(f,fieldnames=list(rows[0]));writer.writeheader();writer.writerows(rows)
def analyze(dest,meta,pts,frames):
    mp=dest/'metadata.json';mp.write_text(json.dumps(meta,indent=2))
    rp=dest/'regions.json'
    subprocess.run([sys.executable,'motion-parity/calibrate.py','--reference',str(mp),'--out',str(rp)],check=True)
    config=json.loads(rp.read_text());rows=process(pts,frames,config['features'],'reference')
    response=timeline(rows);features={}
    for key,feature_rows in rows.items():
        save_csv(dest/f'{key}.csv',feature_rows)
        # Changed consecutive visual samples, not codec frame count alone.
        diffs=[abs(feature_rows[i]['meanDelta']-feature_rows[i-1]['meanDelta']) for i in range(1,len(feature_rows))]
        active_changes=[i+1 for i,v in enumerate(diffs) if v>.003]
        gap=[feature_rows[i]['tMs']-feature_rows[i-1]['tMs'] for i in active_changes]
        row={'observedChangingSamples':len(active_changes),
             'medianGapBeforeChangingSampleMs':float(np.median(gap)) if gap else None,
             'maxGapBeforeChangingSampleMs':float(max(gap)) if gap else None,
             'stateEvidence':state_evidence(feature_rows,key,meta['transition'])}
        if response and response['globalSettledMs'] is not None:
            active=response['globalSettledMs']-response['globalOnsetMs']
            row['activeQuality']=active_frame_quality(feature_rows,response['globalOnsetMs'],active)
        features[key]=row
    stats=sample_stats(pts)
    out={'status':'ACTUAL_SAMPLE_EVIDENCE','metadata':meta,'sampleStats':stats,'timeline':response,'features':features}
    (dest/'report.json').write_text(json.dumps(out,indent=2));return out
def record_video(strategy,case,size=None,bitrate=18000000):
    name,label,kind,duration=case;dest=OUT/strategy/name;dest.mkdir(parents=True,exist_ok=True)
    box=bounds(snapshot(),label);screen(dest/'before.png')
    clip=dest/'raw.mp4';remote='/sdcard/span-benchmark.mp4';adb('shell','rm','-f',remote)
    args=['adb','shell','screenrecord','--bit-rate',str(bitrate),'--time-limit','5']
    if size:args+=['--size',size]
    proc=subprocess.Popen(args+[remote])
    try:
        started=time.monotonic_ns();time.sleep(1.2)
        begin=time.monotonic_ns();gesture(box,kind,duration);end=time.monotonic_ns()
        if proc.wait(timeout=15):raise RuntimeError('Native screenrecord failed')
    finally:
        if proc.poll() is None:proc.terminate();proc.wait(timeout=3)
    adb('pull',remote,clip);screen(dest/'after.png')
    probe=json.loads(subprocess.check_output(['ffprobe','-v','error','-select_streams','v:0','-show_streams','-of','json',clip]))['streams'][0]
    meta=meta_base(name,kind,duration,box,probe['width'],probe['height'])
    meta.update({'clip':clip.name,'sha256':digest(clip),'captureMethod':'Android screenrecord, original VFR, requested size '+str(size),
        'captureBitrateRequested':bitrate,'gestureHostStartNs':begin,'gestureHostEndNs':end,
        'gestureDispatchSecondsAfterHostRecordStart':(begin-started)/1e9,
        'before':'before.png','after':'after.png','beforeSha256':digest(dest/'before.png'),'afterSha256':digest(dest/'after.png')})
    mp=dest/'metadata.json';mp.write_text(json.dumps(meta,indent=2))
    _,pts,frames=load_clip(mp);return analyze(dest,meta,pts,frames)
def native_rgb(frame):
    return np.frombuffer(frame['raw'],np.uint8).reshape(frame['height'],frame['width'],3)
def record_stream(display,case):
    name,label,kind,duration=case;dest=OUT/'host-grpc-rgb'/name;dest.mkdir(parents=True,exist_ok=True)
    box=bounds(snapshot(),label);screen(dest/'before.png')
    baseline=display.baseline()
    if baseline is None or not baseline['timestampUs']:raise RuntimeError('No actual timestamped emulator baseline')
    raw=native_rgb(baseline)
    png=cv2.cvtColor(cv2.imread(str(dest/'before.png')),cv2.COLOR_BGR2RGB)
    png=cv2.resize(png,(baseline['width'],baseline['height']),interpolation=cv2.INTER_AREA)
    direct=float(np.abs(raw.astype(np.int16)-png.astype(np.int16)).mean())
    flipped=float(np.abs(np.flipud(raw).astype(np.int16)-png.astype(np.int16)).mean())
    flip=flipped+1<direct
    if min(direct,flipped)>15:raise RuntimeError('SDK stream baseline does not match observed static native display')
    stream,begin,end=display.capture(lambda:gesture(box,kind,duration))
    screen(dest/'after.png')
    meta=meta_base(name,kind,duration,box,baseline['width'],baseline['height'])
    meta.update({'captureMethod':'Authenticated local Android Emulator SDK RGB888 streamScreenshot; exact estimated generation timestamps and sequence IDs',
        'captureOrientation':'vertical flip verified against actual baseline' if flip else 'SDK display orientation verified against actual baseline',
        'baselineMAEDirect':direct,'baselineMAEFlipped':flipped,'gestureHostStartNs':begin,'gestureHostEndNs':end,
        'droppedStreamSequenceNumbers':sum(max(0,b['sequence']-a['sequence']-1) for a,b in zip(stream,stream[1:])),
        'before':'before.png','after':'after.png','beforeSha256':digest(dest/'before.png'),'afterSha256':digest(dest/'after.png')})
    frames=[];times=[];manifest=[];preceding=0
    for i,frame in enumerate([baseline]+stream):
        if frame['width']!=baseline['width'] or frame['height']!=baseline['height']:raise RuntimeError('Native stream dimensions changed')
        raw_array=native_rgb(frame);pixels=np.flipud(raw_array) if flip else raw_array
        f=dest/f'frame-{i:04d}.png';Image.fromarray(pixels).save(f)
        ts=frame['timestampUs'];usable=ts>preceding
        manifest.append({'file':f.name,'pngSha256':digest(f),'originalRGBSha256':hashlib.sha256(frame['raw']).hexdigest(),
                         'timestampUs':ts,'sequence':frame['sequence'],'sampleSource':'getScreenshot actual baseline' if i==0 else 'streamScreenshot actual frame',
                         'hostArrivalMonotonicNs':frame['hostArrivalMonotonicNs'],'usableStrictlyIncreasingTimestamp':usable})
        if usable:
            frames.append(np.array(pixels));times.append(ts);preceding=ts
    if len(frames)<4:raise RuntimeError('Too few timestamped actual display frames')
    pts=(np.asarray(times,dtype=np.float64)-times[0])/1e6
    meta['frameManifest']='frames.json';meta['observedStreamFrames']=len(stream);meta['actualTimestampedFramesUsed']=len(frames)
    (dest/'frames.json').write_text(json.dumps(manifest,indent=2))
    return analyze(dest,meta,pts,frames)
def main():
    summary={'sourceRun':'51998128728','sourceCommit':SOURCE,'methods':{},'limits':'Real original native samples only. No method may prove undisplayed frames or hidden input latency.'}
    launch(reset=False)
    for strategy,size,bitrate in [('screenrecord-native',None,18000000),('screenrecord-half','540x1200',8000000)]:
        reports={}
        try:
            if strategy!='screenrecord-native':launch()
            for case in CASES:reports[case[0]]=record_video(strategy,case,size,bitrate)
        except Exception as e:reports['error']=type(e).__name__+': '+str(e)
        summary['methods'][strategy]=reports
    reports={}
    try:
        from local_display_stream import LocalDisplay
        serial=adb('get-serialno')
        launch()
        with LocalDisplay(serial) as display:
            for case in CASES:reports[case[0]]=record_stream(display,case)
    except Exception as e:reports['error']=type(e).__name__+': '+str(e)
    summary['methods']['host-grpc-rgb']=reports
    (OUT/'summary.json').write_text(json.dumps(summary,indent=2))
    for method,reports in summary['methods'].items():
        print(method,[(case,{k:row.get('observedChangingSamples') for k,row in r['features'].items()} if isinstance(r,dict) and 'features' in r else r) for case,r in reports.items()],flush=True)
    # Useful partial evidence is retained if the alternate host stream is
    # unavailable. Both standard screenrecord strategies must have all cases.
    for method in ('screenrecord-native','screenrecord-half'):
        if 'error' in summary['methods'][method] or len(summary['methods'][method])!=len(CASES):
            raise RuntimeError('At least one real screenrecord benchmark did not complete')
if __name__=='__main__':main()
