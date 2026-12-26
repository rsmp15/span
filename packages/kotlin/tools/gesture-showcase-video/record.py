#!/usr/bin/env python3
"""Genuine native rich gesture gallery recordings with actual endpoint assertions."""
import argparse,json,pathlib,re,sys,time
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parents[1]/'expanded-video'))
from record import capture,find,field,nodes,pt,touch,shell
PLAY={
 'motion-card':('Press to select this surface.','toggle-sequence','Card: Selected','Card:'),
 'motion-swipe-deck':('Maya, card 1 of 5','deck','Deck: Liked Maya','Deck:'),
 'motion-swipeable-list':('Inspect data flow','swipe-full','Action: Delete Inspect data flow','Action:'),
 'motion-sortable-stack':('Reorder Inspect data flow','long-drag','Order: Build component,Verify behavior,Inspect data flow','Order:'),
}
def exact(data,label):
    return any(label in (field(n,'text'),field(n,'content-desc')) for n in nodes(data))
def state(data,cid):
    prefix=PLAY[cid][3]
    actual=next((field(n,k) for n in nodes(data) for k in ('text','content-desc','state-desc') if field(n,k).startswith(prefix)),None)
    if actual is None:raise RuntimeError('Actual feedback missing '+prefix)
    if cid=='motion-swipe-deck' and actual=='Deck: Liked Maya' and not exact(data,'Kai, card 2 of 5'):raise RuntimeError('Actual next card missing')
    if cid=='motion-swipeable-list' and actual.startswith('Action: Delete'):
        if exact(data,'Inspect data flow') or not exact(data,'Rows: 2'):raise RuntimeError('Actual row removal missing')
    if cid=='motion-sortable-stack':
        labels=['Inspect data flow','Build component','Verify behavior']
        geometric='Order: '+','.join(sorted(labels,key=lambda l:find(data,l,False)[1]))
        if geometric!=actual:raise RuntimeError('Actual row order disagrees with callback '+geometric)
    return actual
def prepare(cid,data):
    label,kind,expected,_=PLAY[cid]
    # Actual observed row bounds, source grip center 26dp from leading edge.
    b=find(data,'Inspect data flow',False) if kind=='long-drag' else find(data,label)
    density=float(re.findall(r'density:\s*(\d+)',shell('wm','density'))[-1])/160
    def action():
        if kind=='toggle-sequence':
            for i in range(3):
                touch(b)
                if i<2:time.sleep(.8)
        elif kind in ('deck','swipe-full'):
            x,y=pt(b,.18 if kind=='deck' else .92);x2,_=pt(b,.9 if kind=='deck' else .08)
            shell('input','swipe',x,y,x2,y,500)
        elif kind=='long-drag':
            _,y=pt(b);x=round(b[0]+26*density);y2=y+round(144*density)
            commands=[f'input motionevent DOWN {x} {y}','sleep 0.45']
            for step in range(1,9):commands.extend([f'input motionevent MOVE {x} {round(y+(y2-y)*step/8)}','sleep 0.06'])
            commands.append(f'input motionevent UP {x} {y2}');shell('; '.join(commands),timeout=20)
    return data,b,None,action,expected,cid,kind
def main():
    p=argparse.ArgumentParser();p.add_argument('--output',type=pathlib.Path,required=True);p.add_argument('--ids',nargs='+',default=[]);a=p.parse_args()
    a.output.mkdir(parents=True,exist_ok=True);(a.output/'kotlin').mkdir(exist_ok=True)
    shell('wm','size','720x1280');shell('wm','density','200')
    for key in ('window_animation_scale','transition_animation_scale','animator_duration_scale'):shell('settings','put','global',key,'1')
    shell('settings','put','system','show_touches','1');entries=[];errors={}
    ids=a.ids or list(PLAY)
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
