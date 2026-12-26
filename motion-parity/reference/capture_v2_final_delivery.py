"""Real native Android MP4 capture with verified Winscope device-clock timestamps.

No component mutation; all input injected through SDK MotionEvent at actual
observed control bounds. Each attempt publishes original bytes, gesture receipt
and verified embedded elapsed clock. No resampling or fake PTS.
"""
import hashlib,json,os,pathlib,re,select,subprocess,sys,time,xml.etree.ElementTree as ET
import capture_v2 as base
P=pathlib.Path;ROOT=base.ROOT
sys.path.insert(0,str(P(__file__).resolve().parents[1]))
from winscope import read_winscope
MODE=os.getenv('SPAN_CLOCKED_MODE','v2')
PROFILE=os.getenv('SPAN_CLOCKED_PROFILE','540x1200')
CODEC_REQUEST=os.getenv('SPAN_CLOCKED_CODEC','default')
GESTURE_MODE=os.getenv('SPAN_CLOCKED_GESTURE_MODE','sync')
def sdk(action,**extras):
    args=['adb','shell','am','instrument','-w','-r','-e','action',action]
    for k,v in extras.items():args+=['-e',k,str(v)]
    output=subprocess.check_output(args+['dev.span.nativecapture/.CaptureInstrumentation'],text=True,timeout=45)
    result={}
    for line in output.splitlines():
        if line.startswith('INSTRUMENTATION_RESULT: '):
            k,sep,v=line[len('INSTRUMENTATION_RESULT: '):].partition('=')
            if sep and k.startswith('span_'):result[k]=v
    if 'span_capture_error' in result or 'INSTRUMENTATION_CODE: -1' not in output:
        raise RuntimeError('Actual SDK '+action+' failed: '+str(result)+' '+output[-900:])
    return result
def prearm(name,gesture,duration,x,y,x2,y2):
    args=['adb','shell','am','instrument','-w','-r','-e','action','scheduled','-e','gate',name,'-e','gesture',gesture]
    extras={'x':x,'y':y,'x2':x2,'y2':y2,'duration':duration,'async':'false' if gesture=='drag' else 'true','finalDwell':300 if gesture=='drag' else 8,'moveStepMs':50 if gesture=='drag' else 16,'minimumFinalHoldMs':200 if gesture=='drag' else 0}
    for k,v in extras.items():args+=['-e',k,str(v)]
    proc=subprocess.Popen(args+['dev.span.nativecapture/.CaptureInstrumentation'],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,bufsize=0)
    buf=b'';needle=('INSTRUMENTATION_STATUS: span_ready='+name).encode();until=time.monotonic()+45
    try:
        while needle not in buf:
            left=until-time.monotonic()
            if left<=0:raise RuntimeError('Actual SDK prearm readiness timeout')
            available,_,_=select.select([proc.stdout],[],[],left)
            if not available:raise RuntimeError('Actual SDK prearm readiness timeout')
            data=os.read(proc.stdout.fileno(),4096)
            if not data:raise RuntimeError('Actual SDK prearm exited before readiness: '+buf.decode(errors='replace')[-1000:])
            buf+=data
        return proc,buf
    except Exception:
        if proc.poll() is None:proc.terminate()
        raise
def finish_armed(name,armed):
    proc,initial=armed
    # Signal only the exact prearmed fixture action in helper-private storage.
    base.adb('shell','run-as','dev.span.nativecapture','touch','files/native-gates/'+name)
    rest,_=proc.communicate(timeout=45)
    output=(initial+rest).decode(errors='replace')
    result={}
    for line in output.splitlines():
        if line.startswith('INSTRUMENTATION_RESULT: '):
            k,sep,v=line[len('INSTRUMENTATION_RESULT: '):].partition('=')
            if sep and k.startswith('span_'):result[k]=v
    if 'span_capture_error' in result or 'INSTRUMENTATION_CODE: -1' not in output:
        raise RuntimeError('Actual prearmed native gesture failed '+str(result)+' '+output[-1000:])
    return result

def digest(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def target_node(xml,label):
    found=base.find_node(xml,label)
    if found is not None:return found
    if label=='motion checkbox':
        return next((n for n in base.get_nodes(xml) if (n.get('content-desc') or '').startswith(label+',')),None)
    return None
def bounds(xml,label):
    node=target_node(xml,label)
    if node is None:raise RuntimeError('Actual target missing '+label)
    b=list(map(int,re.findall(r'\d+',node.get('bounds',''))))
    if len(b)!=4 or b[2]<=b[0] or b[3]<=b[1]:raise RuntimeError('Invalid actual target bounds '+label)
    return b
def observed_state(name,xml,expected=None):
    if MODE=='core':
        if name.startswith('accordion'):
            if target_node(xml,'motion accordion') is None:return None
            return 'expanded' if target_node(xml,'motion content visible') is not None else 'collapsed'
        n=target_node(xml,'motion checkbox')
        if n is None or n.get('checkable')!='true' or n.get('checked') not in ('true','false'):return None
        return 'selected' if n.get('checked')=='true' else 'unselected'
    if expected:
        exact=base.match_state(xml,expected)
        if exact:return exact
    component=name.split('-')[0]
    prefix={'button':'Button state: ','switch':'Switch state: ','slider':'Slider state: ','tabs':'Tabs state: ','select':'Select state: '}.get(component,'')
    for n in base.get_nodes(xml):
        if (n.get('content-desc') or '').startswith(prefix) and prefix:return n.get('content-desc')
    return None
def wait_state(name,expected,seconds=15):
    limit=time.monotonic()+seconds;xml='';actual=None
    while time.monotonic()<limit:
        try:
            xml=base.snapshot();actual=observed_state(name,xml,expected)
            if actual in expected:return xml,actual,True
        except (RuntimeError,ET.ParseError,subprocess.SubprocessError):pass
        time.sleep(.35)
    return xml,actual,False
def capture(case,codec,codec_list):
    name,label,gesture,duration,before_states,after_states,variant,direction=case
    before_xml,before_state,ok=wait_state(name,before_states)
    if not ok:
        (ROOT/(name+'-missing-before.xml')).write_text(before_xml);base.screen(ROOT/(name+'-missing-before.png'))
        return {'id':name,'status':'MISSING_ACTUAL_BEFORE_STATE','observedBefore':before_state,'expectedBefore':before_states}
    b=bounds(before_xml,label);x,y=base.center(b);x2,y2=x,y
    density_info=base.adb('shell','wm','density');native_density=float(re.findall(r'density:\s*(\d+)',density_info)[-1])/160
    native_w,native_h=map(int,re.findall(r'(\d+)x(\d+)',base.adb('shell','wm','size'))[-1])
    if PROFILE=='native-full':w,h=native_w,native_h;bitrate='18000000'
    elif PROFILE=='540x1200':w,h=540,1200;bitrate='4500000'
    else:raise RuntimeError('Unknown actual native recording profile')
    sx,sy=w/native_w,h/native_h
    if abs(sx-sy)>1e-9:raise RuntimeError('Unexpected display aspect')
    def scale_rect(v):return [round(v[0]*sx),round(v[1]*sy),round(v[2]*sx),round(v[3]*sy)]
    track=visual=None
    if gesture=='drag':
        track=bounds(before_xml,'motion slider track')
        button=bounds(before_xml,'motion button');left,right=button[0],button[2]
        visual=[left,round(y-10*native_density),right,round(y+10*native_density)]
        effective=right-left-28*native_density
        current=float(before_state.rsplit(' ',1)[-1]);dest=75 if direction=='right' else 25
        if b[2]-b[0]>56*native_density:x=round(left+14*native_density+current/100*effective)
        x2=round(left+14*native_density+dest/100*effective)
    before=ROOT/(name+'-before.png');after=ROOT/(name+'-after.png')
    base.screen(before);(ROOT/(name+'-before.xml')).write_text(before_xml)
    remote='/sdcard/'+name+'.mp4';local=ROOT/(name+'.mp4')
    base.adb('shell','rm','-f',remote)
    args=['adb','shell','screenrecord','--verbose','--size',str(w)+'x'+str(h),'--bit-rate',bitrate,'--time-limit','15' if gesture=='drag' else '8']
    if codec!='default':args+=['--codec-name',codec]
    receipt=None;armed=prearm(name,gesture,duration,x,y,x2,y2) if GESTURE_MODE=='prearmed' else None
    started=time.monotonic()
    with (ROOT/(name+'-screenrecord.log')).open('w') as log:
        rec=subprocess.Popen(args+[remote],stdout=log,stderr=subprocess.STDOUT,text=True)
        try:
            time.sleep(.25 if armed else .6)
            if armed:
                # Wait briefly for actual encoder output bytes, not a fake
                # timer-based frame. Native Winscope checks final bracketing.
                until=time.monotonic()+1.5
                while rec.poll() is None and time.monotonic()<until:
                    try:
                        size=int(base.adb('shell','stat','-c','%s',remote))
                        if size>4096:break
                    except (subprocess.SubprocessError,ValueError):pass
                    time.sleep(.1)
            if rec.poll() is not None:raise RuntimeError('Actual screen recorder exited before SDK input')
            dispatch=time.monotonic()-started
            receipt=finish_armed(name,armed) if armed else sdk(gesture,x=x,y=y,x2=x2,y2=y2,duration=duration,**{'async':'true' if GESTURE_MODE=='async' else 'false','finalDwell':50 if GESTURE_MODE=='async' and gesture=='drag' else 8})
            (ROOT/(name+'-sdk-touch.json')).write_text(json.dumps(receipt,indent=2))
            rec.wait(timeout=35)
        finally:
            if rec.poll() is None:rec.terminate();rec.wait(timeout=5)
            if armed and armed[0].poll() is None:armed[0].terminate();armed[0].wait(timeout=5)
    if rec.returncode:raise RuntimeError('Actual screen recorder failed; see log')
    base.adb('pull',remote,local)
    after_xml,after_state,state_ok=wait_state(name,after_states,10)
    (ROOT/(name+'-after.xml')).write_text(after_xml);base.screen(after)
    info=json.loads(subprocess.check_output(['ffprobe','-v','error','-select_streams','v:0','-show_streams','-show_frames','-of','json',local]))
    (ROOT/(name+'-ffprobe.json')).write_text(json.dumps(info,indent=2))
    stream=info['streams'][0];pts=[float(f['best_effort_timestamp_time']) for f in info['frames']]
    if (stream['width'],stream['height'])!=(w,h):raise RuntimeError('Unexpected native encoder raster')
    try:
        clock=read_winscope(local)
    except (ValueError,subprocess.SubprocessError) as err:
        clock={'status':'UNAVAILABLE_OR_UNVERIFIED','reason':str(err)}
    (ROOT/(name+'-winscope.json')).write_text(json.dumps(clock,indent=2))
    down=int(receipt['span_touch_down_elapsed_ns']);down_end=int(receipt['span_touch_down_delivery_end_elapsed_ns'])
    up=int(receipt['span_touch_up_elapsed_ns']);up_end=int(receipt['span_touch_up_delivery_end_elapsed_ns'])
    ts=clock.get('nativeFrameElapsedNs',[])
    bracket=bool(ts and ts[0]<down and ts[-1]>up_end)
    quality=bool(len(pts)>=15 and pts[-1]-pts[0]>=2 and all(a<b for a,b in zip(pts,pts[1:])) and bracket)
    meta={'clip':local.name,'sha256':digest(local),'componentId':name.split('-')[0],'variant':variant,
          'theme':'light','reducedMotion':False,'gesture':gesture,'transition':name.split('-',1)[1],
          'gestureDurationMs':duration,'gestureActualElapsedMs':int(receipt['span_touch_elapsed_ms']),
          'gestureInputMethod':('Actual Android SDK prearmed synchronous MotionEvent DOWN/MOVE/UP processing-return bounds, explicit delivered final hold' if gesture=='drag' else 'Actual Android SDK prearmed asynchronous MotionEvent DOWN/MOVE/UP with elapsedRealtime acceptance bounds') if GESTURE_MODE=='prearmed' else ('Actual Android SDK MotionEvent DOWN/MOVE/UP with elapsedRealtime acceptance bounds' if GESTURE_MODE=='async' else 'Actual Android SDK MotionEvent DOWN/MOVE/UP with elapsedRealtime delivery bounds'),
          'nativeInputDispatchMode':receipt['span_input_dispatch_mode'],'nativeDragFinalDwellMs':int(receipt['span_drag_final_dwell_ms']),
          'nativeMoveStepMs':int(receipt['span_native_move_step_ms']),'gestureActualFinalHoldMs':int(receipt['span_actual_final_hold_ms']),
          'gestureProfile':'prearmed-sync-delivered-final200ms' if gesture=='drag' else 'prearmed-async-original',
          'nativePrearmReadyElapsedNs':int(receipt['span_gate_ready_elapsed_ns']) if 'span_gate_ready_elapsed_ns' in receipt else None,
          'nativePrearmObservedGateElapsedNs':int(receipt['span_gate_observed_elapsed_ns']) if 'span_gate_observed_elapsed_ns' in receipt else None,
          'gestureDownElapsedNs':down,'gestureDownDeliveryEndElapsedNs':down_end,'gestureUpElapsedNs':up,'gestureUpDeliveryEndElapsedNs':up_end,
          'gestureNativeMoveCount':int(receipt['span_touch_move_count']),'gestureDispatchSecondsAfterHostRecordStart':dispatch,
          'sourceRun':os.environ['GITHUB_RUN_ID'],'sourceCommit':'13a45304e1996711ab0dc15f700d24d2027a5b6a',
          'captureHarnessCommit':os.environ['GITHUB_SHA'],'apkSourceWorkflowHead':os.environ.get('SPAN_APK_SOURCE_HEAD'),'apkSourceRun':os.environ.get('SPAN_APK_SOURCE_RUN'),
          'fixture':'motion-reference-v2' if MODE=='v2' else 'motion-reference-v1-cadence',
          'platform':'android-emulator','sdk':base.adb('shell','getprop','ro.build.version.sdk'),'density':native_density*sx,'nativeDensity':native_density,
          'nativeDensityInfo':density_info,'nativeWidthPx':native_w,'nativeHeightPx':native_h,'encodedScale':sx,
          'widthPx':w,'heightPx':h,'captureProfile':PROFILE,'recordingCodecRequest':codec,'actualAvailableAvcEncoders':codec_list,
          'gestureBoundsPx':scale_rect(b),'nativeGestureBoundsPx':b,'gestureStartNativePx':[x,y],'gestureEndNativePx':[x2,y2],
          'sliderTrackBoundsPx':scale_rect(track) if track else None,'sliderVisualTrackBoundsPx':scale_rect(visual) if visual else None,
          'relatedBoundsBeforePx':{k:scale_rect(v) for k,v in base.support_bounds(before_xml).items()},
          'relatedBoundsAfterPx':{k:scale_rect(v) for k,v in base.support_bounds(after_xml).items()} if after_xml else {},
          'before':before.name,'after':after.name,'beforeSha256':digest(before),'afterSha256':digest(after),
          'assertedBefore':before_state,'assertedAfter':after_state if state_ok else None,'observedAfter':after_state,'expectedAfter':after_states,
          'actualStateEndpointsPassed':state_ok,'rawFrames':len(pts),'nativeFirstPts':pts[0] if pts else None,'nativeLastPts':pts[-1] if pts else None,
          'avgFrameRate':stream['avg_frame_rate'],'rFrameRate':stream['r_frame_rate'],'nativeFrameClockStatus':clock['status'],
          'actualFrameClockBracketsInput':bracket,'rawSampleQualityGate':quality,
          'nativeInputClockNote':'Asynchronous injection acceptance interval, not observed application processing completion' if receipt['span_input_dispatch_mode']=='async-queue-acceptance' else 'Synchronous SDK input invocation through processing return interval',
          'captureMethod':'Actual native Android screenrecord MP4 VFR with original Winscope metadata track. No held, interpolated or retimed frames.'}
    if MODE=='core':
        marker=[round(native_w-16*native_density),round(native_h-16*native_density),round(native_w-8*native_density),round(native_h-8*native_density)]
        meta.update(captureCadenceMarker=True,cadenceWitnessBoundsPx=scale_rect(marker),cadenceWitnessNativeBoundsPx=marker)
    (ROOT/(name+'.json')).write_text(json.dumps(meta,indent=2))
    print(name,'observed state',before_state,'->',after_state,'passed',state_ok,'actual PTS',len(pts),'clock bracket',bracket,'raw quality',quality,
          'native first/last relative to DOWN ms',[(ts[0]-down)/1e6,(ts[-1]-down)/1e6] if ts else None,flush=True)
    return meta
def main():
    base.adb('shell','input','keyevent','KEYCODE_WAKEUP')
    base.adb('shell','wm','dismiss-keyguard')
    base.adb('shell','settings','put','global','stay_on_while_plugged_in','7')
    if 'package:com.google.android.apps.nexuslauncher' in base.adb('shell','pm','list','packages','com.google.android.apps.nexuslauncher'):
        base.adb('shell','am','force-stop','com.google.android.apps.nexuslauncher')
    base.adb('shell','cmd','uimode','night','no')
    # Prior actual emulator screenshot showed this specific launcher ANR.
    # Stop infrastructure before actual app launch, not the source app's ANR.
    if 'package:com.google.android.apps.nexuslauncher' in base.adb('shell','pm','list','packages','com.google.android.apps.nexuslauncher'):
        base.adb('shell','am','force-stop','com.google.android.apps.nexuslauncher')
    print('Native launch:',base.adb('shell','am','start','-W','-n','dev.span.motionref/.MainActivity'),flush=True)
    codec_list=sdk('codecs')['span_avc_encoders'].split(';')
    codec='default'
    if CODEC_REQUEST=='software':
        software=[x.split('|')[0] for x in codec_list if x.split('|')[1:]==['true','false']]
        if not software:raise RuntimeError('No actual software AVC encoder advertised')
        codec='c2.android.avc.encoder' if 'c2.android.avc.encoder' in software else software[0]
    print('Actual AVC encoders',codec_list,'selected',codec,flush=True)
    if MODE=='core':
        plan=[('accordion-expand','motion accordion','tap',0,['collapsed'],['expanded'],'default',None),
              ('accordion-collapse','motion accordion','tap',0,['expanded'],['collapsed'],'default',None),
              ('checkbox-select','motion checkbox','hold',350,['unselected'],['selected'],'primary',None),
              ('checkbox-deselect','motion checkbox','hold',350,['selected'],['unselected'],'primary',None)]
    else:
        plan=[('button-press','motion button','hold',350,['Button state: Count 0'],['Button state: Count 1'],'primary',None),
              ('switch-select','motion switch','hold',350,['Switch state: Off'],['Switch state: On'],'default',None),
              ('switch-deselect','motion switch','hold',350,['Switch state: On'],['Switch state: Off'],'default',None),
              ('tabs-long','motion tab long','tap',0,['Tabs state: Short'],['Tabs state: Longer label'],'primary',None),
              ('tabs-short','motion tab short','tap',0,['Tabs state: Longer label'],['Tabs state: Short'],'primary',None),
              ('select-open','motion select','tap',0,['Select state: Closed One'],['motion option two'],'popover',None),
              ('select-choose','motion option two','tap',0,['motion option two'],['Select state: Closed Two'],'popover',None),
              ('slider-increase','motion slider thumb','drag',800,['Slider state: 25'],['Slider state: 74','Slider state: 75','Slider state: 76'],'horizontal','right'),
              ('slider-decrease','motion slider thumb','drag',800,['Slider state: 74','Slider state: 75','Slider state: 76'],['Slider state: 24','Slider state: 25','Slider state: 26'],'horizontal','left')]
    records=[];missing=[]
    for case in plan:
        try:
            meta=capture(case,codec,codec_list)
            if 'clip' in meta:records.append(meta)
            if not meta.get('actualStateEndpointsPassed') or not meta.get('rawSampleQualityGate'):
                missing.append({'id':case[0],'state':meta.get('assertedAfter'),'observedAfter':meta.get('observedAfter'),'rawQuality':meta.get('rawSampleQualityGate'),'status':meta.get('status')})
        except (RuntimeError,subprocess.SubprocessError,ET.ParseError,ValueError) as error:
            missing.append({'id':case[0],'error':str(error)[:250]})
            print('Actual capture failed',case[0],str(error)[:250],flush=True)
    (ROOT/'manifest.json').write_text(json.dumps({'fixture':'motion-reference-v2' if MODE=='v2' else 'motion-reference-v1-cadence','videos':records,'missing':missing,'recordingCodec':codec,'actualAvailableAvcEncoders':codec_list,'captureProfile':PROFILE},indent=2))
    if missing:raise RuntimeError('Actual native case/state/clock/sample quality gate failed: '+str(missing))
if __name__=='__main__':main()
