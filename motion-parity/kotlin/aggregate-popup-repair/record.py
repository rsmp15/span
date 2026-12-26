#!/usr/bin/env python3
"""Actual popup/radio/button/toast showcase clips from the consolidated native API."""
import argparse,json,os,pathlib,re,sys,time
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parents[3]/'packages/kotlin/tools/expanded-video'))
from record import capture,find,field,nodes,pt,touch,shell,xml,launch
PLAY={
 'popover':('Show details','toggle-sequence','Popover: Open'),
 'toast':('Show toast','toggle-sequence','Toasts: 3'),
}
def exact(data,label):return any(label in (field(n,'text'),field(n,'content-desc')) for n in nodes(data))
def prefix(data,p):
    for n in nodes(data):
        for k in ('text','content-desc','state-desc'):
            v=field(n,k)
            if v.startswith(p):return v
    raise RuntimeError('Actual state missing '+p)
def state(data,cid):
    if cid=='button':return prefix(data,'Clicks:')
    if cid=='radio':return prefix(data,'Radio:')
    if cid=='radio-group':return prefix(data,'Radio group:')
    if cid=='popover':return 'Popover: Open' if exact(data,'Anchored details') else 'Popover: Closed'
    if cid=='menu':return prefix(data,'Selected:')
    if cid=='dialog':return prefix(data,'Dialog:')
    if cid=='select':return 'Express selected' if exact(data,'Express') and not exact(data,'Select an option') and not exact(data,'Done') else 'No selection'
    if cid=='toast':
        status=prefix(data,'Toasts:')
        if status=='Toasts: 3' and not exact(data,'Changes saved 3'):raise RuntimeError('Actual front toast missing')
        return status
    raise RuntimeError(cid)
sequence_bounds={}
def await_state(cid,expected):
    end=time.monotonic()+15
    while time.monotonic()<end:
        data=xml()
        try:
            if state(data,cid)==expected:return data
        except RuntimeError:pass
        time.sleep(.2)
    raise RuntimeError("Actual preflight state not observed "+expected)
def prepare(cid,data):
    label,kind,expected=PLAY[cid];b=find(data,label);second=None
    if cid=='popover':
        touch(b);data=await_state(cid,'Popover: Open');second=find(data,'Close')
        touch(second);data=await_state(cid,'Popover: Closed')
        third=find(data,label)
    elif cid=='toast':
        touch(b);data=await_state(cid,'Toasts: 1');second=find(data,label)
        touch(second);data=await_state(cid,'Toasts: 2');third=find(data,label)
        touch(third);await_state(cid,'Toasts: 3')
    else:raise RuntimeError(cid)
    # Bounds were measured from the actual three successive states above, not guessed.
    # Restart exactly the same source gallery, then record the genuine native sequence.
    data=launch(cid);b=find(data,label);sequence_bounds[cid]=[b,second,third]
    def action():
        touch(b);time.sleep(.9);touch(second);time.sleep(.9);touch(third)
    return data,b,second,action,expected,cid,kind
def main():
    p=argparse.ArgumentParser();p.add_argument('--output',type=pathlib.Path,required=True);p.add_argument('--shard',type=int,default=0);p.add_argument('--shards',type=int,default=1)
    a=p.parse_args();a.output.mkdir(parents=True,exist_ok=True);(a.output/'kotlin').mkdir(exist_ok=True)
    shell('wm','size','720x1280');shell('wm','density','200')
    for key in ('window_animation_scale','transition_animation_scale','animator_duration_scale'):shell('settings','put','global',key,'1')
    shell('settings','put','system','show_touches','1');entries=[];errors={}
    ids=[cid for i,cid in enumerate(PLAY) if i%a.shards==a.shard]
    for cid in ids:
        for attempt in range(3):
            try:
                item=capture(cid,a.output,sampled=attempt>0,prepare_action=prepare,reader=state,validator=lambda actual,expected:actual==expected)
                item['captureHarnessCommit']=os.environ['GITHUB_SHA'];item['sourceCommit']='8c3c959956e8b8a796fde0ad63f8390ed0e619d7';item['apkSourceRun']='52018564320';item['apkSha256']='ae2aae0a6769a9d378d970f91896524a13018bb7fb9dc9e9e87aea74e83fcb45';item['gestureSequenceBoundsPx']=sequence_bounds[cid];entries.append(item);print(cid,item['interaction'],item['durationMs'],flush=True);break
            except Exception as exc:
                (a.output/'kotlin'/(cid+'.mp4')).unlink(missing_ok=True);print(cid,'rejected',repr(exc),flush=True)
                if attempt==2:errors[cid]=repr(exc)
        (a.output/'manifest.json').write_text(json.dumps({'schemaVersion':1,'videos':entries},indent=2)+'\n')
    (a.output/'errors.json').write_text(json.dumps(errors,indent=2));assert len(entries)==len(ids),errors
if __name__=='__main__':main()
