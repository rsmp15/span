#!/usr/bin/env python3
"""Actual native action-control recordings; no manufactured frames."""
import argparse,json,pathlib,sys,time
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parents[1]/'expanded-video'))
from record import capture,find,field,nodes,touch,shell
PLAY={
 'motion-bookmark-button':('Save','toggle-sequence','Saved: Yes','Saved:'),
 'motion-like-button':('Like','toggle-sequence','Likes: 129','Likes:'),
 'motion-lock-toggle':('Lock','toggle-sequence','Lock: Unlocked','Lock:'),
 'motion-mute-toggle':('Mute','toggle-sequence','Audio: Muted','Audio:'),
 'motion-upvote-button':('Upvote','toggle-sequence','Votes: 413','Votes:'),
 'motion-follow-button':('Follow','follow','Subscription: Following','Subscription:'),
 'motion-copy-button':('Copy','tap','Copies: 1','Copies:'),
 'motion-notification-bell':('New notification','tap','Unread: 1','Unread:'),
}
def state(data,cid):
    p=PLAY[cid][3]
    for n in nodes(data):
        for k in ('text','content-desc','state-desc'):
            if field(n,k).startswith(p):return field(n,k)
    raise RuntimeError('Actual state missing '+p)
def valid(actual,expected):return actual==expected
def prepare(cid,data):
    label,kind,expected,_=PLAY[cid];b=find(data,label)
    def action():
        for i in range(3 if kind=='toggle-sequence' else 1):
            touch(b)
            if i<2 and kind=='toggle-sequence':time.sleep(1.0)
    return data,b,None,action,expected,cid,kind
def main():
    p=argparse.ArgumentParser();p.add_argument('--output',type=pathlib.Path,required=True);p.add_argument('--shard',type=int,default=0);p.add_argument('--shards',type=int,default=2);p.add_argument('--ids',nargs='+',default=[])
    a=p.parse_args();a.output.mkdir(parents=True,exist_ok=True);(a.output/'kotlin').mkdir(exist_ok=True)
    shell('wm','size','720x1280');shell('wm','density','200')
    for key in ('window_animation_scale','transition_animation_scale','animator_duration_scale'):shell('settings','put','global',key,'1')
    shell('settings','put','system','show_touches','1')
    ids=a.ids or [cid for i,cid in enumerate(PLAY) if i%a.shards==a.shard];entries=[];errors={}
    for cid in ids:
        for attempt in range(3):
            try:
                item=capture(cid,a.output,sampled=attempt>0,prepare_action=prepare,reader=state,validator=valid)
                entries.append(item);print(cid,item['interaction'],item['durationMs'],flush=True);break
            except Exception as exc:
                (a.output/'kotlin'/(cid+'.mp4')).unlink(missing_ok=True);print(cid,'rejected',repr(exc),flush=True)
                if attempt==2:errors[cid]=repr(exc)
        (a.output/'manifest.json').write_text(json.dumps({'schemaVersion':1,'videos':entries},indent=2)+'\n')
    (a.output/'errors.json').write_text(json.dumps(errors,indent=2))
    assert len(entries)==len(ids),f'Only {len(entries)}/{len(ids)} actual accepted {errors}'
if __name__=='__main__':main()
