"""Actual iOS Simulator raw H.264 frames using XCUI token handshake."""
import argparse,hashlib,json,os,pathlib,plistlib,signal,subprocess,time
P=pathlib.Path
def run(*args):return subprocess.check_output([str(x) for x in args],text=True).strip()
def write(path,data):
    temp=path.with_suffix('.tmp');temp.write_text(json.dumps(data));os.replace(temp,path)
def marker(path,token=None,timeout=90):
    end=time.monotonic()+timeout
    while time.monotonic()<end:
        try:
            d=json.loads(path.read_text())
            if token is None or d.get('token')==token:return d
        except (OSError,json.JSONDecodeError):pass
        time.sleep(.08)
    raise RuntimeError('Missing marker '+str(path))
p=argparse.ArgumentParser()
p.add_argument('--device',required=True);p.add_argument('--derived',required=True);p.add_argument('--out',required=True)
a=p.parse_args();out=P(a.out).resolve();out.mkdir(parents=True,exist_ok=True)
products=P(a.derived)/'Build'/'Products'
xctestrun=list(products.rglob('*.xctestrun'))
if len(xctestrun)!=1:raise RuntimeError(f'Expected one xctestrun: {xctestrun}')
runner=list(products.rglob('MotionReferenceUITests-Runner.app'))
if len(runner)!=1:raise RuntimeError('No UI test runner app')
with (runner[0]/'Info.plist').open('rb') as f:bundle=plistlib.load(f)['CFBundleIdentifier']
apps=[x for x in products.glob('Release-iphonesimulator/*.app') if not x.name.endswith('-Runner.app')]
if len(apps)!=1:raise RuntimeError(f'Expected one reference app: {apps}')
run('xcrun','simctl','install',a.device,apps[0])
run('xcrun','simctl','status_bar',a.device,'override','--time','9:41')
run('xcrun','simctl','ui',a.device,'appearance','light')
expected=['button-press','switch-select','switch-deselect','tabs-long','tabs-short','select-open','select-choose','slider-increase','slider-decrease']
videos=[]
with (out/'test.log').open('w') as log:
    tester=subprocess.Popen(['xcodebuild','test-without-building','-xctestrun',str(xctestrun[0]),'-destination','platform=iOS Simulator,id='+a.device,'-parallel-testing-enabled','NO','-only-testing:MotionReferenceUITests/MotionReferenceUITests/testMotionCaptures','CODE_SIGNING_ALLOWED=NO'],stdout=log,stderr=subprocess.STDOUT)
    try:
        end=time.monotonic()+120;docs=None
        while time.monotonic()<end:
            try:
                docs=P(run('xcrun','simctl','get_app_container',a.device,bundle,'data'))/'Documents'
                if (docs/'motion-ready.json').exists():break
            except subprocess.CalledProcessError:pass
            if tester.poll() is not None:raise RuntimeError('XCTest exited early')
            time.sleep(.2)
        else:raise RuntimeError('No XCUI ready marker')
        for name in expected:
            deadline=time.monotonic()+90
            while time.monotonic()<deadline:
                ready=marker(docs/'motion-ready.json',timeout=10)
                if ready['id']==name:break
                time.sleep(.15)
            else:raise RuntimeError('Wrong ready marker')
            token=ready['token'];clip=out/(name+'.mov')
            run('xcrun','simctl','io',a.device,'screenshot',out/(name+'-before.png'))
            recordlog=out/(name+'-record.log')
            with recordlog.open('w') as stream:
                recorder=subprocess.Popen(['xcrun','simctl','io',a.device,'recordVideo','--codec=h264','--force',str(clip)],stdout=stream,stderr=subprocess.STDOUT)
                complete=False
                try:
                    start=time.monotonic()
                    while time.monotonic()-start<30:
                        if 'Recording started' in recordlog.read_text(errors='replace'):break
                        if recorder.poll() is not None:raise RuntimeError('Simulator recorder exited')
                        time.sleep(.08)
                    else:raise RuntimeError('Recorder did not acknowledge start')
                    time.sleep(1.2)
                    dispatch=time.monotonic()-start
                    write(docs/'motion-command.json',{'token':token,'phase':'perform'})
                    done=marker(docs/'motion-done.json',token,timeout=45)
                    time.sleep(.6);complete=True
                finally:
                    if recorder.poll() is None:recorder.send_signal(signal.SIGINT)
                    recorder.wait(timeout=30)
                    wrote='Wrote video to:' in recordlog.read_text(errors='replace')
                    if complete and wrote:
                        run('xcrun','simctl','io',a.device,'screenshot',out/(name+'-after.png'))
                    write(docs/'motion-command.json',{'token':token,'phase':'finished' if complete and wrote else 'failed'})
                if not complete or not wrote:raise RuntimeError(f'Incomplete capture {name}')
            info=json.loads(run('ffprobe','-v','error','-show_streams','-of','json',clip))['streams'][0]
            width,height=info['width'],info['height'];scale=width/ready['screenPoints'][0]
            bounds=[round(x*scale) for x in ready['boundsPoints']]
            component,transition=name.split('-',1)
            variant={'button':'primary','switch':'default','slider':'horizontal','tabs':'primary','select':'popover'}[component]
            def pixels(coords):return [round(x*scale) for x in coords]
            meta={'clip':clip.name,'sha256':hashlib.sha256(clip.read_bytes()).hexdigest(),'componentId':component,
                  'variant':variant,'theme':'light','reducedMotion':False,'gesture':ready['gestureKind'],
                  'transition':transition,'gestureDurationMs':ready['desiredDurationMs'],'gestureInitialPressMs':ready['gestureInitialPressMs'],'gestureFinalHoldMs':ready.get('gestureFinalHoldMs',0),
                  'gestureBoundsPx':bounds,'gestureStartPx':pixels(ready['gestureStartPoints']),'gestureEndPx':pixels(ready['gestureEndPoints']),
                  'geometryBasis':ready['assumedVisualTrackGeometry'],'relatedBoundsBeforePx':{k:pixels(v) for k,v in ready['relatedBoundsBeforePoints'].items()},
                  'relatedBoundsAfterPx':{k:pixels(v) for k,v in done['relatedBoundsAfterPoints'].items()},
                  'assertedBefore':ready['assertedBefore'],'assertedAfter':done['assertedAfter'],'actualStateEndpointsPassed':done.get('statePassed',bool(done['assertedAfter'])),
                  'actualVisibleNativeLabelsOnFailure':done.get('actualVisibleNativeLabels',[]),
                  'before':name+'-before.png','after':name+'-after.png',
                  'beforeSha256':hashlib.sha256((out/(name+'-before.png')).read_bytes()).hexdigest(),
                  'afterSha256':hashlib.sha256((out/(name+'-after.png')).read_bytes()).hexdigest(),
                  'gestureInvokedEpoch':done['gestureInvokedEpoch'],'gestureReturnedEpoch':done['gestureReturnedEpoch'],'widthPx':width,'heightPx':height,
                  'avgFrameRate':info['avg_frame_rate'],'rFrameRate':info['r_frame_rate'],'sourceCommit':'13a45304e1996711ab0dc15f700d24d2027a5b6a',
                  'sourceRun':os.getenv('GITHUB_RUN_ID'),'fixture':'motion-reference-v2','platform':'ios-simulator','density':scale,
                  'deviceUdid':a.device,'gestureDispatchSecondsAfterHostRecordStart':dispatch}
            (out/(name+'.json')).write_text(json.dumps(meta,indent=2))
            videos.append(meta)
            write(out/'manifest.json',{'fixture':'motion-reference-v2','videos':videos,'missing':[x for x in expected if x not in {m['componentId']+'-'+m['transition'] for m in videos if m.get('actualStateEndpointsPassed')}],'xctestExitCode':None})
            if not meta['actualStateEndpointsPassed']:
                code=tester.wait(timeout=60)
                write(out/'manifest.json',{'fixture':'motion-reference-v2','videos':videos,'missing':[x for x in expected if x not in {m['componentId']+'-'+m['transition'] for m in videos if m.get('actualStateEndpointsPassed')}],'xctestExitCode':code})
                raise RuntimeError('Actual native endpoint failed after preserving original recording and screenshot '+name)
        code=tester.wait(timeout=180)
        (out/'manifest.json').write_text(json.dumps({'fixture':'motion-reference-v2','videos':videos,'missing':sorted(set(expected)-{m['componentId']+'-'+m['transition'] for m in videos}),'xctestExitCode':code},indent=2))
        if code:raise RuntimeError('XCTest failed; inspect test.log')
    finally:
        if tester.poll() is None:tester.terminate()
