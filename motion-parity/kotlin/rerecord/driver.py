#!/usr/bin/env python3
"""Capture actual Kotlin gallery in independent native light and dark routes."""
import argparse,json,pathlib,time,os
import native_capture as native
import core_plans as core

GLASS=[k for k in native.PLAY if k.startswith('glass-')]
BATCH1=GLASS+core.IDS

def qualify(cid,theme,output):
    native.THEME=theme
    native.shell('cmd','uimode','night','yes' if theme=='dark' else 'no')
    output=output/theme;output.mkdir(exist_ok=True);(output/'kotlin').mkdir(exist_ok=True)
    last=None
    for attempt in range(2):
        try:
            kwargs={} if cid in native.PLAY else dict(prepare_action=core.prepare,reader=core.state,validator=core.valid)
            e=native.capture(cid,output,sampled=attempt>0,**kwargs)
            e['file']=theme+'/'+e['file']
            e['beforeFile']=theme+'/diagnostics/'+cid+'-before.png';e['afterFile']=theme+'/diagnostics/'+cid+'-after.png'
            e['lastFrameFile']=theme+'/diagnostics/'+cid+'-last.png'
            for key in ('file','frameReceipt','actualFramebufferArchive'):
                if e['rawEvidence'][key]:e['rawEvidence'][key]=theme+'/'+e['rawEvidence'][key]
            return e,None
        except Exception as exc:
            (output/'kotlin'/(cid+'.mp4')).unlink(missing_ok=True)
            last=repr(exc);print(theme,cid,'attempt',attempt+1,'REJECTED',last,flush=True)
    return None,last

def main():
    p=argparse.ArgumentParser();p.add_argument('--output',type=pathlib.Path,required=True)
    p.add_argument('--shard',type=int,default=0);p.add_argument('--shards',type=int,default=4)
    p.add_argument('--ids',nargs='+');p.add_argument('--themes',nargs='+',choices=['light','dark'],default=['light','dark'])
    a=p.parse_args();a.output.mkdir(parents=True,exist_ok=True)
    native.shell('wm','size','720x1280');native.shell('wm','density','200');native.awake()
    for key in ('window_animation_scale','transition_animation_scale','animator_duration_scale'):native.shell('settings','put','global',key,'1')
    native.shell('settings','put','system','show_touches','0');native.shell('settings','put','system','pointer_location','0')
    assert native.shell('settings','get','system','show_touches')=='0' and native.shell('settings','get','system','pointer_location')=='0'
    ids=a.ids or [cid for i,cid in enumerate(BATCH1) if i%a.shards==a.shard]
    entries=[];errors={}
    for cid in ids:
        for theme in a.themes:
            e,err=qualify(cid,theme,a.output)
            if e:entries.append(e);print('ACCEPTED',theme,cid,e['durationMs'],e['recording']['originalPresentationFrameCount'],flush=True)
            else:errors[theme+'/'+cid]=err
            (a.output/'manifest.json').write_text(json.dumps({'schemaVersion':2,'productSourceCommit':native.PRODUCT_SOURCE,
                'captureHarnessCommit':os.environ['GITHUB_SHA'],'themes':a.themes,'videos':entries,'errors':errors,'planned':[t+'/'+c for c in ids for t in a.themes]},indent=2)+'\n')
    assert len(entries)==len(ids)*len(a.themes),errors
if __name__=='__main__':main()
