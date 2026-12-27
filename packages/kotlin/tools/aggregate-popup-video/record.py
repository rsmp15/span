#!/usr/bin/env python3
"""Actual popup/radio/button/toast showcase clips from the consolidated native API."""
import argparse,json,pathlib,re,sys,time
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parents[1]/'expanded-video'))
from record import capture,find,field,nodes,pt,touch,shell,xml,launch
PLAY={
 'button':('Primary','hold','Clicks: 1'),
 'radio':('Default radio','toggle-sequence','Radio: On'),
 'radio-group':('Express','tap','Radio group: express'),
 'popover':('Show details','tap','Popover: Open'),
 'menu':('Open menu','two-taps','Selected: express'),
 'dialog':('Open dialog','long-drag','Dialog: Dismissed'),
 'select':('Select an option','three-taps','Express selected'),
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
def prepare(cid,data):
    label,kind,expected=PLAY[cid];b=find(data,label);second=None;third=None
    density=float(re.findall(r'density:\s*(\d+)',shell('wm','density'))[-1])/160
    if cid in ('menu','select','dialog'):
        touch(b);time.sleep(.8)
        second=find(xml(),'Confirm deletion' if cid=='dialog' else 'Express',actionable=cid!='dialog')
        if cid=='select':
            touch(second);time.sleep(.6);third=find(xml(),'Done')
        data=launch(cid);b=find(data,label)
    def action():
        if kind=='hold':
            x,y=pt(b);shell('input','swipe',x,y,x,y,350)
        elif kind=='tap':touch(b)
        elif kind=='toggle-sequence':
            for n in range(3):
                touch(b)
                if n<2:time.sleep(.85)
        elif kind=='two-taps':touch(b);time.sleep(.8);touch(second)
        elif kind=='three-taps':touch(b);time.sleep(.8);touch(second);time.sleep(.65);touch(third)
        elif kind=='long-drag':
            touch(b);time.sleep(.9);x,y=pt(second)
            shell('input','swipe',x,y,x,y+round(120*density),350)
    return data,b,second,action,expected,cid,kind
def main():
    p=argparse.ArgumentParser();p.add_argument('--output',type=pathlib.Path,required=True);p.add_argument('--shard',type=int,default=0);p.add_argument('--shards',type=int,default=2);p.add_argument('--ids',nargs='+',choices=tuple(PLAY))
    a=p.parse_args();a.output.mkdir(parents=True,exist_ok=True);(a.output/'kotlin').mkdir(exist_ok=True)
    shell('wm','size','720x1280');shell('wm','density','200')
    for key in ('window_animation_scale','transition_animation_scale','animator_duration_scale'):shell('settings','put','global',key,'1')
    shell('settings','put','system','show_touches','1');entries=[];errors={}
    ids=a.ids or [cid for i,cid in enumerate(PLAY) if i%a.shards==a.shard]
    for cid in ids:
        for attempt in range(3):
            try:
                item=capture(cid,a.output,sampled=attempt>0,prepare_action=prepare,reader=state,validator=lambda actual,expected:actual==expected)
                entries.append(item);print(cid,item['interaction'],item['durationMs'],flush=True);break
            except Exception as exc:
                (a.output/'kotlin'/(cid+'.mp4')).unlink(missing_ok=True);print(cid,'rejected',repr(exc),flush=True)
                if attempt==2:errors[cid]=repr(exc)
        (a.output/'manifest.json').write_text(json.dumps({'schemaVersion':1,'videos':entries},indent=2)+'\n')
    (a.output/'errors.json').write_text(json.dumps(errors,indent=2));assert len(entries)==len(ids),errors
if __name__=='__main__':main()
