"""Bounded official emulator display stream probe, actual raw RGB bytes only.

Host emulator estimated frame-generation timestamp/sequence are not guest
input clocks or media PTS. Never infer omitted frames or interpolate.
"""
import csv,hashlib,json,os,pathlib,re,statistics,subprocess,threading,time
import grpc
from google.protobuf.empty_pb2 import Empty
import emulator_controller_pb2 as proto
import emulator_controller_pb2_grpc as service
import numpy as np
from PIL import Image
import cv2
import capture_v2 as b
P=pathlib.Path;ROOT=b.ROOT;WIDTH=540;HEIGHT=1200;MAX=160

def digest(data):return hashlib.sha256(data).hexdigest()
def connect():
    serial=b.adb('get-serialno')
    if not serial.startswith('emulator-'):raise RuntimeError('Not the disposable Android emulator')
    roots=[os.getenv('XDG_RUNTIME_DIR'),'/run/user/'+str(os.getuid()),os.getenv('ANDROID_EMULATOR_HOME'),
           os.getenv('ANDROID_PREFS_ROOT'),os.getenv('ANDROID_SDK_HOME'),str(P.home()/'.android')]
    matches={}
    for root in roots:
        if not root:continue
        for folder in (P(root)/'avd'/'running',P(root)/'running'):
            if not folder.is_dir():continue
            for path in folder.glob('pid_*.ini'):
                props=dict(line.split('=',1) for line in path.read_text().splitlines() if '=' in line)
                if 'emulator-'+props.get('port.serial','')==serial and props.get('grpc.port') and props.get('grpc.token'):
                    matches[str(path.resolve())]=(int(props['grpc.port']),props['grpc.token'])
    if len(matches)!=1:raise RuntimeError('Exact token-protected local emulator discovery unavailable; no unsecured fallback')
    port,token=next(iter(matches.values()))
    channel=grpc.insecure_channel('127.0.0.1:'+str(port),options=[('grpc.max_receive_message_length',16*1024*1024)])
    stub=service.EmulatorControllerStub(channel);auth=(('authorization','Bearer '+token),)
    try:status=stub.getStatus(Empty(),metadata=auth,timeout=10)
    except grpc.RpcError as err:raise RuntimeError('Token-protected local emulator status failed: '+str(err.code())) from None
    if not status.booted:raise RuntimeError('Actual emulator not booted')
    return channel,stub,auth,status.version

def state(xml):
    if b.find_node(xml,'motion accordion') is None:return None
    return 'expanded' if b.find_node(xml,'motion content visible') is not None else 'collapsed'
def wait_state(expected):
    end=time.monotonic()+15;xml=''
    while time.monotonic()<end:
        try:
            xml=b.snapshot()
            if state(xml)==expected:return xml
        except (RuntimeError,subprocess.SubprocessError):pass
        time.sleep(.3)
    (ROOT/'failure.xml').write_text(xml);b.screen(ROOT/'failure.png')
    raise RuntimeError('Actual native source state not observed: '+expected)

def follower(pixels,d):
    # Actual fixture's only green follower marker, in a source-visible
    # bounding window independent of motion estimation. Cadence witness is
    # outside this ROI; raw reconstruction preserves all pixels.
    x1,x2=round(15*d),round(80*d);y1,y2=round(145*d),round(375*d)
    q=np.asarray(pixels)[y1:y2,x1:x2,:3].astype(np.int16)
    r,g,bl=q[...,0],q[...,1],q[...,2]
    mask=((g-r>30)&(g-bl>20)&(g>75)).astype(np.uint8)
    cnt,labels,stats,c=cv2.connectedComponentsWithStats(mask)
    if cnt<2:return None
    idx=1+int(np.argmax(stats[1:,cv2.CC_STAT_AREA]))
    x,y,w,h,area=map(int,stats[idx])
    if area<60*d*d or w/d<10 or h/d<5:return None
    return {'centerYDp':(float(c[idx,1])+y1+.5)/d,'centerXDp':(float(c[idx,0])+x1+.5)/d,
            'widthDp':w/d,'heightDp':h/d,'areaDp2':area/(d*d)}

def sample_case(stub,auth,version,name,before_state,after_state):
    out=ROOT/name;out.mkdir(parents=True,exist_ok=True)
    xml=wait_state(before_state)
    bnd=b.bounds(xml,'motion accordion');x,y=b.center(bnd)
    native_w,native_h=map(int,re.findall(r'(\d+)x(\d+)',b.adb('shell','wm','size'))[-1])
    d=float(re.findall(r'density:\s*(\d+)',b.adb('shell','wm','density'))[-1])/160
    if (native_w,native_h)!=(1080,2400):raise RuntimeError('Actual emulator profile changed unexpectedly')
    before=out/'before.png';after=out/'after.png'
    b.screen(before);(out/'before.xml').write_text(xml)
    independent_start=follower(np.asarray(Image.open(before).convert('RGB')),d)
    if not independent_start:raise RuntimeError('Actual before follower visible geometry unavailable')
    raw=[];empty=0;first=threading.Event();errors=[]
    req=proto.ImageFormat(format=proto.ImageFormat.RGB888,width=WIDTH,height=HEIGHT,display=0)
    call=stub.streamScreenshot(req,metadata=auth,timeout=8)
    stop=threading.Event()
    def read():
        nonlocal empty
        try:
            for image in call:
                received=time.time_ns()
                if not image.image:empty+=1;continue
                rw,rh=image.format.width or image.width,image.format.height or image.height
                data=bytes(image.image)
                if image.format.format!=proto.ImageFormat.RGB888 or (rw,rh)!=(WIDTH,HEIGHT) or len(data)!=rw*rh*3:
                    errors.append('Actual unexpected RGB raster/byte length');break
                raw.append((int(image.seq),int(image.timestampUs),received,rw,rh,data))
                first.set()
                if len(raw)>=MAX or stop.is_set():break
        except grpc.RpcError as err:
            if not stop.is_set():errors.append('Actual stream error: '+str(err.code()))
        finally:first.set()
    thread=threading.Thread(target=read,daemon=True);thread.start()
    command_start=command_end=None
    try:
        if not first.wait(5) or not raw:raise RuntimeError('Actual initial renderer screenshot unavailable')
        time.sleep(.25)
        command_start=time.time_ns();b.adb('shell','input','tap',x,y);command_end=time.time_ns()
        time.sleep(2)
    finally:
        stop.set();call.cancel();thread.join(5)
        if thread.is_alive():errors.append('Native renderer stream thread did not terminate')
        # Preserve original returned raw raster bytes even for rejected probes.
        with (out/'raw-receipt.csv').open('w') as receipt:
            w=csv.writer(receipt);w.writerow(['index','emulatorSequence','emulatorEstimatedFrameEpochUs','hostReceiptEpochNs','widthPx','heightPx','file','sha256'])
            for i,row in enumerate(raw):
                name_raw=f'frame-{i:04d}.rgb';(out/name_raw).write_bytes(row[-1])
                w.writerow([i,*row[:5],name_raw,digest(row[-1])])
    if not raw:raise RuntimeError('No actual renderer frames')
    final=wait_state(after_state);b.screen(after);(out/'after.xml').write_text(final)
    independent_end=follower(np.asarray(Image.open(after).convert('RGB')),d)
    if not independent_end:raise RuntimeError('Actual after follower geometry unavailable')
    # Official raw image organization can be bottom-up. Determine actual
    # orientation once against independent native initial screenshot only,
    # not by fitting later motion or candidate.
    data=np.frombuffer(raw[0][-1],np.uint8).reshape(HEIGHT,WIDTH,3)
    candidates={k:follower(v,d*.5) for k,v in [('top-down',data),('bottom-up',data[::-1])]}
    valid=[(abs(g['centerYDp']-independent_start['centerYDp']),k) for k,g in candidates.items() if g]
    if not valid or min(valid)[0]>2:raise RuntimeError('Actual raw raster orientation not independently verified')
    _,orientation=min(valid)
    rows=[]
    for i,(seq,ts,recv,w,h,data_bytes) in enumerate(raw):
        pixels=np.frombuffer(data_bytes,np.uint8).reshape(h,w,3)
        if orientation=='bottom-up':pixels=pixels[::-1]
        g=follower(pixels,d*.5)
        rows.append({'index':i,'emulatorSequence':seq,'emulatorEstimatedFrameEpochUs':ts,'hostReceiptEpochNs':recv,
                     'widthPx':w,'heightPx':h,'rawRGBFile':f'frame-{i:04d}.rgb','sha256':digest(data_bytes),
                     'followerCenterYDp':g['centerYDp'] if g else None,'followerCenterXDp':g['centerXDp'] if g else None})
    with(out/'actual-frames.csv').open('w') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
    seq_ok=all(a['emulatorSequence']<c['emulatorSequence'] for a,c in zip(rows,rows[1:]))
    ts_ok=all(a['emulatorEstimatedFrameEpochUs']<c['emulatorEstimatedFrameEpochUs'] for a,c in zip(rows,rows[1:])) and rows[0]['emulatorEstimatedFrameEpochUs']>0
    ys=[v['followerCenterYDp'] for v in rows]
    lo,hi=sorted([independent_start['centerYDp'],independent_end['centerYDp']])
    middle=[v for v in rows if v['followerCenterYDp'] is not None and lo+1<v['followerCenterYDp']<hi-1]
    distinct=len({round(v['followerCenterYDp'],1) for v in middle})
    endpoint_ok=ys[0] is not None and ys[-1] is not None and abs(ys[0]-independent_start['centerYDp'])<=2 and abs(ys[-1]-independent_end['centerYDp'])<=2
    gaps=[(c['emulatorEstimatedFrameEpochUs']-a['emulatorEstimatedFrameEpochUs'])/1000 for a,c in zip(rows,rows[1:])]
    active_gaps=[(c['emulatorEstimatedFrameEpochUs']-a['emulatorEstimatedFrameEpochUs'])/1000 for a,c in zip(middle,middle[1:])]
    # This is only an engineering useful-density gate, not parity.
    dense=(not errors and seq_ok and ts_ok and endpoint_ok and distinct>=8 and bool(active_gaps) and max(active_gaps)<=40)
    meta={'fixture':'motion-reference-v1-cadence','captureProfile':'official-emulator-host-RGB888-540x1200','id':name,
      'sourceCommit':'13a45304e1996711ab0dc15f700d24d2027a5b6a','apkSourceHead':'339318158ce6bb641c7caf1b960da2b686de37cc',
      'sourceRun':os.environ['GITHUB_RUN_ID'],'captureHarnessCommit':os.environ['GITHUB_SHA'],'actualEmulatorVersion':version,
      'bundledProtoSha256':digest(P(os.environ['ANDROID_HOME']+'/emulator/lib/emulator_controller.proto').read_bytes()),
      'assertedBefore':before_state,'assertedAfter':after_state,'gestureBoundsNativePx':bnd,'actualGesture':'adb input tap',
      'hostAdbCommandStartEpochNs':command_start,'hostAdbCommandEndEpochNs':command_end,
      'actualRawFrames':len(rows),'emptyStreamImages':empty,'rawFrameLimit':MAX,'limitReached':len(raw)>=MAX,
      'nativeSequenceStrict':seq_ok,'emulatorEstimatedTimestampsStrict':ts_ok,
      'observedSequenceSkippedLowerBound':sum(max(0,c['emulatorSequence']-a['emulatorSequence']-1) for a,c in zip(rows,rows[1:])),
      'estimatedFrameGapMedianMs':statistics.median(gaps) if gaps else None,'estimatedFrameGapMaxMs':max(gaps) if gaps else None,
      'actualIntermediateFollowerFrames':len(middle),'distinctIntermediateFollowerCoordinates':distinct,
      'estimatedIntermediateGapMaxMs':max(active_gaps) if active_gaps else None,'actualOrientation':orientation,
      'referenceIndependentFullPNGStart':independent_start,'referenceIndependentFullPNGEnd':independent_end,
      'endpointGeometryVerified':endpoint_ok,'beforeSha256':digest(before.read_bytes()),'afterSha256':digest(after.read_bytes()),
      'frameCsvSha256':digest((out/'actual-frames.csv').read_bytes()),'rawReceiptCsvSha256':digest((out/'raw-receipt.csv').read_bytes()),
      'quality':'PROMISING_REAL_RENDERER_PIXEL_CADENCE' if dense else 'SPARSE_OR_UNVERIFIED_RENDERER_STREAM_STOP','errors':errors,
      'limits':'Actual host emulator screenshot pixels; emulator estimated host frame generation time not guest clock or presentation PTS. No invented, resampled or interpolated frames; raw bytes unchanged; input host command bounds only.'}
    (out/'manifest.json').write_text(json.dumps(meta,indent=2));print(json.dumps(meta),flush=True)
    return dense

def main():
    b.adb('shell','input','keyevent','KEYCODE_WAKEUP');b.adb('shell','wm','dismiss-keyguard')
    b.adb('shell','settings','put','global','stay_on_while_plugged_in','7')
    if 'package:com.google.android.apps.nexuslauncher' in b.adb('shell','pm','list','packages','com.google.android.apps.nexuslauncher'):
        b.adb('shell','am','force-stop','com.google.android.apps.nexuslauncher')
    b.adb('shell','cmd','uimode','night','no');b.adb('shell','am','start','-W','-n','dev.span.motionref/.MainActivity')
    ch,stub,auth,version=connect()
    try:
        if not sample_case(stub,auth,version,'accordion-expand','collapsed','expanded'):
            raise RuntimeError('Actual renderer stream sparse/endpoint unresolved; bounded probe stopped')
        if not sample_case(stub,auth,version,'accordion-collapse','expanded','collapsed'):
            raise RuntimeError('Actual renderer stream collapse sparse; bounded probe stopped')
    finally:ch.close()
if __name__=='__main__':main()
