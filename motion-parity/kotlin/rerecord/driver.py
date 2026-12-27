#!/usr/bin/env python3
"""Capture actual Kotlin gallery in independent native light and dark routes."""
import argparse,json,pathlib,time,os
import native_capture as native
import core_plans as core
import general_plans as general

GLASS=[k for k in native.PLAY if k.startswith('glass-')]
ADVANCED=[k for k in native.PLAY if k not in GLASS]
BATCHES={1:GLASS+core.IDS,2:general.CORE[:18],3:general.CORE[18:],4:ADVANCED,5:general.MOTION[:16],6:general.MOTION[16:32],7:general.MOTION[32:47],8:general.MOTION[47:]}
assert len(set(k for batch in BATCHES.values() for k in batch))==133 and sum(map(len,BATCHES.values()))==133

def toolbar_sequence(cid,data):
    first=native.find(data,'Copy');second=native.find(data,'Edit');third=native.find(data,'Share')
    def action():
        native.touch(first);time.sleep(.9);native.touch(second);time.sleep(.9);native.touch(third)
    return data,first,second,action,'Share','glass-feedback','toggle-sequence'

def date_dialog_sequence(cid,data):
    b=native.find(data,'date-trigger')
    def action():
        native.touch(b);time.sleep(.7)
        # Resolve the actual live modal's Confirm target in this recording,
        # not a preflight rectangle from a different dialog instance.
        dialog=native.xml();target=native.find(dialog,'date-confirm')
        native.ACTUAL_DYNAMIC_BOUNDS.append({'label':'date-confirm','boundsPx':target})
        native.touch(target)
    return data,b,None,action,'Date selected','advanced-feedback','two-taps'

def agent_activity_sequence(cid,data):
    label='Finish';first=native.find(data,label)
    def observed(xml,c):return general.observed(xml,c)
    native.touch(first)
    opened=native.await_feedback(cid,'present',reader=observed,validator=lambda a,b:a==b)[0]
    second=native.find(opened,label)
    native.touch(second)
    working=native.await_feedback(cid,'absent',reader=observed,validator=lambda a,b:a==b)[0]
    third=native.find(working,label)
    native.touch(third)
    native.await_feedback(cid,'present',reader=observed,validator=lambda a,b:a==b)
    data=native.launch(cid);first=native.find(data,label)
    def action():
        native.ACTUAL_DYNAMIC_BOUNDS.extend([{'label':'Finish after complete','boundsPx':second},{'label':'Finish after working','boundsPx':third}])
        native.touch(first);time.sleep(.9);native.touch(second);time.sleep(.9);native.touch(third)
    return data,first,second,action,'present',cid,'toggle-sequence'

def qualify(cid,theme,output,repair=False,sampled_only=False,attempts=2):
    native.THEME=theme
    output=output/theme;output.mkdir(exist_ok=True);(output/'kotlin').mkdir(exist_ok=True)
    last=None
    for attempt in range(attempts):
        try:
            native.shell('cmd','uimode','night','yes' if theme=='dark' else 'no')
            kwargs={} if cid in native.PLAY else dict(prepare_action=core.prepare,reader=core.state,validator=core.valid) if cid in core.IDS else general.kwargs(cid)
            if repair and cid=='glass-toolbar':kwargs=dict(prepare_action=toolbar_sequence)
            if repair and cid=='date-picker':kwargs=dict(prepare_action=date_dialog_sequence)
            if repair and cid=='motion-agent-activity':kwargs=dict(prepare_action=agent_activity_sequence,reader=general.observed,validator=lambda a,b:a==b)
            e=native.capture(cid,output,sampled=sampled_only or attempt>0 or kwargs.get('presentation',False),**kwargs)
            e['file']=theme+'/'+e['file']
            e['apkSourceRun']=os.environ.get('SPAN_APK_SOURCE_RUN',os.environ['GITHUB_RUN_ID']);e['apkSha256']=os.environ.get('SPAN_APK_SHA256')
            e['nativeTouchSettings']={'show_touches':0,'pointer_location':0}
            e['beforeFile']=theme+'/diagnostics/'+cid+'-before.png';e['afterFile']=theme+'/diagnostics/'+cid+'-after.png'
            e['lastFrameFile']=theme+'/diagnostics/'+cid+'-last.png'
            for key in ('file','frameReceipt','actualFramebufferArchive'):
                if e['rawEvidence'][key]:e['rawEvidence'][key]=theme+'/'+e['rawEvidence'][key]
            return e,None
        except Exception as exc:
            (output/'kotlin'/(cid+'.mp4')).unlink(missing_ok=True)
            last=repr(exc);print(theme,cid,'attempt',attempt+1,'REJECTED',last,flush=True)
            if 'device offline' in last or 'no devices/emulators' in last:
                try:native.adb('wait-for-device',timeout=12)
                except Exception:break
    return None,last

def main():
    p=argparse.ArgumentParser();p.add_argument('--output',type=pathlib.Path,required=True)
    p.add_argument('--batch',type=int,choices=tuple(BATCHES),default=2);p.add_argument('--shard',type=int,default=0);p.add_argument('--shards',type=int,default=4)
    p.add_argument('--ids',nargs='+');p.add_argument('--pairs',nargs='+');p.add_argument('--repair',action='store_true');p.add_argument('--sampled-only',action='store_true');p.add_argument('--attempts',type=int,choices=[1,2],default=2);p.add_argument('--themes',nargs='+',choices=['light','dark'],default=['light','dark'])
    a=p.parse_args();a.output.mkdir(parents=True,exist_ok=True)
    native.shell('wm','size','720x1280');native.shell('wm','density','200');native.awake()
    for key in ('window_animation_scale','transition_animation_scale','animator_duration_scale'):native.shell('settings','put','global',key,'1')
    native.shell('settings','put','system','show_touches','0');native.shell('settings','put','system','pointer_location','0')
    assert native.shell('settings','get','system','show_touches')=='0' and native.shell('settings','get','system','pointer_location')=='0'
    ids=a.ids or [cid for i,cid in enumerate(BATCHES[a.batch]) if i%a.shards==a.shard]
    pairs=[(s.split('/',1)[1],s.split('/',1)[0]) for s in a.pairs] if a.pairs else [(cid,theme) for cid in ids for theme in a.themes]
    assert len(pairs)==len(set(pairs)) and all(t in ('light','dark') and c in set(k for b in BATCHES.values() for k in b) for c,t in pairs)
    entries=[];errors={}
    def save():
        (a.output/'manifest.json').write_text(json.dumps({'schemaVersion':2,'productSourceCommit':native.PRODUCT_SOURCE,
            'captureHarnessCommit':os.environ['GITHUB_SHA'],'batch':a.batch,'themes':sorted(set(t for _,t in pairs)),'videos':entries,'errors':errors,'planned':[t+'/'+c for c,t in pairs]},indent=2)+'\n')
    for index,(cid,theme) in enumerate(pairs):
        e,err=qualify(cid,theme,a.output,a.repair,a.sampled_only,a.attempts)
        if e:entries.append(e);print('ACCEPTED',theme,cid,e['durationMs'],e['recording']['originalPresentationFrameCount'],flush=True)
        else:
            errors[theme+'/'+cid]=err
            if err and ('device offline' in err or 'no devices/emulators' in err):
                for remaining,appearance in pairs[index+1:]:errors[appearance+'/'+remaining]='Not attempted: actual emulator disconnected; requires fresh immutable APK runner'
                save();break
        save()
    assert len(entries)==len(pairs),errors

if __name__=='__main__':main()
