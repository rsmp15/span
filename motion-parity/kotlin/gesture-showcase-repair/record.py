#!/usr/bin/env python3
"""Repair only the missing actual rich list footage on the immutable verified APK."""
import argparse,json,pathlib,re,subprocess,time,os
from native_recorder import capture,find,field,nodes,pt,shell,xml,snap
CID='motion-swipeable-list';SOURCE='a080c93a76116a0b9120057dfd1625bb13c8a697';TARGET='Action: Delete Inspect data flow'
def exact(data,label):return any(label in (field(n,'text'),field(n,'content-desc')) for n in nodes(data))
def state(data,cid):
    actual=next((field(n,k) for n in nodes(data) for k in ('text','content-desc','state-desc') if field(n,k).startswith('Action:')),None)
    if actual is None:raise RuntimeError('Actual list feedback not visible')
    if actual==TARGET and (exact(data,'Inspect data flow') or not exact(data,'Rows: 2')):raise RuntimeError('Actual source row was not removed')
    return actual
def prepare(use_sdk,out):
    def actual(cid,data):
        b=find(data,'Inspect data flow',False);x,y=pt(b,.92);x2,_=pt(b,.08)
        def gesture():
            if use_sdk:
                args=['adb','shell','am','instrument','-w','-r','-e','action','drag','-e','x',str(x),'-e','y',str(y),'-e','x2',str(x2),'-e','y2',str(y),'-e','duration','650','-e','async','false','-e','finalDwell','100','dev.span.nativecapture/.CaptureInstrumentation']
                result=subprocess.check_output(args,text=True,timeout=40);(out/'sdk-actual-input.txt').write_text(result)
                if 'INSTRUMENTATION_CODE: -1' not in result or 'span_capture_error' in result:raise RuntimeError('Actual SDK drag failed')
            else:
                commands=[f'input motionevent DOWN {x} {y}','sleep 0.08']
                for n in range(1,13):commands.extend([f'input motionevent MOVE {round(x+(x2-x)*n/12)} {y}','sleep 0.04'])
                commands.extend(['sleep 0.12',f'input motionevent UP {x2} {y}'])
                shell('; '.join(commands),timeout=30)
        return data,b,None,gesture,TARGET,cid,'sdk-full-swipe' if use_sdk else 'stepwise-full-swipe'
    return actual
def main():
    p=argparse.ArgumentParser();p.add_argument('--output',type=pathlib.Path,required=True);a=p.parse_args();a.output.mkdir(parents=True,exist_ok=True);(a.output/'kotlin').mkdir(exist_ok=True)
    shell('wm','size','720x1280');shell('wm','density','200')
    for key in ('window_animation_scale','transition_animation_scale','animator_duration_scale'):shell('settings','put','global',key,'1')
    shell('settings','put','system','show_touches','1')
    errors=[]
    for attempt in range(4):
        use_sdk=attempt>=2
        try:
            item=capture(CID,a.output,sampled=attempt>0,prepare_action=prepare(use_sdk,a.output),reader=state,validator=lambda actual,expected: actual==expected)
            item['sourceCommit']=SOURCE;item['captureHarnessCommit']=os.environ['GITHUB_SHA'];item['apkSourceRun']='52015912123';item['apkSha256']='0334e52d2f24f8dce9831f7792434268f5cc8ecfc85aec5dbf691c018061bb99'
            (a.output/'manifest.json').write_text(json.dumps({'schemaVersion':1,'videos':[item]},indent=2)+'\n');print(item['interaction'],flush=True);return
        except Exception as exc:
            (a.output/'kotlin'/(CID+'.mp4')).unlink(missing_ok=True);errors.append(repr(exc));print('Actual attempt rejected',attempt,repr(exc),flush=True)
            try:
                (a.output/(f'attempt-{attempt}-actual-after.xml')).write_text(xml());snap(a.output/(f'attempt-{attempt}-actual-after.png'))
            except Exception:pass
    (a.output/'errors.json').write_text(json.dumps(errors,indent=2));raise RuntimeError('Missing genuine list interaction '+str(errors))
if __name__=='__main__':main()
