"""Run state-asserted native recapture on the already assembled verified APK."""
import json,os,pathlib,shutil,subprocess,sys
P=pathlib.Path
spec=json.loads(P('motion-parity/reference/recapture-input.json').read_text())
script={'heroui-v2':'capture_v2.py','beui-v1':'capture_beui.py'}[spec['fixtureKind']]
out=P('motion-parity/evidence-recapture');out.mkdir(parents=True,exist_ok=True)
shutil.copy('recapture-apk/provenance.json',out/'apk-provenance.json')
subprocess.run(['adb','install','-r','recapture-apk/reference.apk'],check=True)
env=dict(os.environ,SPAN_REFERENCE_OUT=str(out),SPAN_APK_SOURCE_RUN=str(spec['runId']),SPAN_APK_SOURCE_HEAD=spec['workflowHead'])
subprocess.run([sys.executable,'motion-parity/reference/'+script],env=env,check=True)
