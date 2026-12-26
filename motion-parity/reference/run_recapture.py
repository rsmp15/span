"""Run state-asserted native recapture on the already assembled verified APK."""
import json,os,pathlib,shutil,subprocess,sys
P=pathlib.Path
spec=json.loads(P('motion-parity/reference/recapture-input.json').read_text())
script={'heroui-v2':'capture_v2.py','heroui-clocked':'capture_clocked.py','heroui-v2-sampling':'capture_v2_sampling.py','beui-v1':'capture_beui.py'}[spec['fixtureKind']]
out=P('motion-parity/evidence-recapture');out.mkdir(parents=True,exist_ok=True)
shutil.copy('recapture-apk/provenance.json',out/'apk-provenance.json')
subprocess.run(['adb','install','-r','recapture-apk/reference.apk'],check=True)
env=dict(os.environ,SPAN_REFERENCE_OUT=str(out),SPAN_APK_SOURCE_RUN=str(spec['runId']),SPAN_APK_SOURCE_HEAD=spec['workflowHead'])
if spec.get('sdkHelper'):
    subprocess.run(['bash','motion-parity/reference/android-helper/install.sh'],check=True)
    env.update(SPAN_NATIVE_SDK_DUMP='1',SPAN_NATIVE_SDK_TOUCH='1')
if spec.get('fixtureKind')=='heroui-clocked':
    env.update(SPAN_CLOCKED_MODE=spec['clockedMode'],SPAN_CLOCKED_PROFILE=spec.get('captureProfile','540x1200'),SPAN_CLOCKED_CODEC=spec.get('codec','default'),SPAN_CLOCKED_GESTURE_MODE=spec.get('gestureMode','sync'))
subprocess.run([sys.executable,'motion-parity/reference/'+script],env=env,check=True)
