"""Flutter core candidate using the exact same verified SDK/Winscope helper.
Actual software AVC, native clocks and strict quality gates remain unchanged.
The product fixture is the previously verified normalized cadence source.
"""
import hashlib,json,os,pathlib,subprocess,sys
P=pathlib.Path
helper=P(os.environ['SPAN_REFERENCE_HELPER']).resolve()
sys.path.insert(0,str(helper/'motion-parity/reference'))
os.environ['SPAN_CLOCKED_MODE']='core'
os.environ['SPAN_NATIVE_SDK_DUMP']='1'
os.environ['SPAN_CLOCKED_CODEC']='software'
os.environ['SPAN_CLOCKED_GESTURE_MODE']='prearmed'
os.environ['SPAN_CLOCKED_PROFILE']='540x1200'
os.environ['SPAN_REFERENCE_OUT']=os.environ['SPAN_FLUTTER_CLOCKED_OUT']
os.environ['SPAN_APK_SOURCE_HEAD']=os.environ['GITHUB_SHA']
os.environ['SPAN_APK_SOURCE_RUN']=os.environ['GITHUB_RUN_ID']
import capture_clocked as c
ROOT=c.ROOT
original_adb=c.base.adb
def adb(*args):
    return original_adb(*['com.example.span_example/.MainActivity' if v=='dev.span.motionref/.MainActivity' else v for v in args])
c.base.adb=adb
original_capture=c.capture
def measure_witness(path,w,h):
    # Passthrough decode samples only real VFR frames, no normalized duplicates.
    side=48
    raw=subprocess.check_output(['ffmpeg','-v','error','-i',str(path),'-vf',f'format=gray,crop={side}:{side}:{w-side}:{h-side}',
        '-fps_mode','passthrough','-f','rawvideo','-pix_fmt','gray','-'])
    n=side*side;frames=[raw[i:i+n] for i in range(0,len(raw),n) if len(raw[i:i+n])==n]
    if len(frames)<2:return None
    points=[]
    for i in range(n):
        vals=[f[i] for f in frames]
        if min(vals)<45 and max(vals)>205:points.append((i%side,i//side))
    if not points:return None
    l=min(p[0] for p in points);r=max(p[0] for p in points)+1;t=min(p[1] for p in points);b=max(p[1] for p in points)+1
    if not (7<=r-l<=14 and 7<=b-t<=14 and len(points)>=(r-l)*(b-t)*.55):return None
    return [w-side+l,h-side+t,w-side+r,h-side+b]
def capture(*args):
    m=original_capture(*args)
    if 'clip' not in m:return m
    m['sourceCommit']=os.environ['GITHUB_SHA']
    m['referenceSourceCommit']='13a45304e1996711ab0dc15f700d24d2027a5b6a'
    m['actualStateHierarchyMethod']='Exact shared SDK UiAutomation active native hierarchy and MotionEvent elapsed clock'
    m['captureHarnessReferenceCommit']='3e4a41b632bcfe758d91c24faacd5b2b95488fb3'
    native=m.get('cadenceWitnessBoundsPx')
    m['cadenceWitnessNominalBoundsPx']=native
    actual=measure_witness(ROOT/m['clip'],m['widthPx'],m['heightPx'])
    if actual:
        m['cadenceWitnessBoundsPx']=actual;m['cadenceWitnessActualBoundsPx']=actual
        m['cadenceWitnessMeasurement']='Actual changing native encoded pixels, passthrough PTS'
    else:
        m.pop('cadenceWitnessBoundsPx',None)
        m['cadenceWitnessMeasurement']='Actual dynamic marker mask unavailable; nominal bounds not presented as measured'
    m['fixtureTextLineHeightDp']={'heading':24.84,'title':21.712}
    (ROOT/(P(m['clip']).stem+'.json')).write_text(json.dumps(m,indent=2))
    return m
c.capture=capture
def clear_observed_ci_launcher_anr():
    # The actual verified failed APK capture showed Android system dialog:
    # Pixel Launcher isn't responding (not the Flutter product).
    # Disposable emulator only; force-stop that observed infrastructure
    # package, then relaunch target. Never suppress a product-app ANR.
    known='com.google.android.apps.nexuslauncher'
    if 'package:'+known in adb('shell','pm','list','packages',known).splitlines():
        adb('shell','am','force-stop',known)
    adb('shell','input','keyevent','KEYCODE_WAKEUP')
    adb('shell','wm','dismiss-keyguard')
    adb('shell','am','force-stop','com.example.span_example')
if __name__=='__main__':
    clear_observed_ci_launcher_anr()
    c.main()
