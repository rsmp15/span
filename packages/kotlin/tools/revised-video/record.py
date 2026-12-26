#!/usr/bin/env python3
"""Strict native showcase captures for the seven updated HeroUI and seven beUI Kotlin families."""
import argparse,json,pathlib,re,sys,time
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parents[1]/'expanded-video'))
from record import capture,find,field,nodes,bounds,pt,touch,sweep,xml,launch,shell,valid_state
IDS=['accordion','checkbox','button','switch','slider','tabs','select',
     'motion-checkbox','motion-add-to-cart','motion-bouncy-accordion','motion-card','motion-swipe-deck','motion-swipeable-list','motion-sortable-stack']
PLAY={
 'accordion':('How do I place an order?','tap','Expanded'),
 'checkbox':('Marketing communications','tap','Checked'),
 'button':('Primary','hold','Clicks: 1'),
 'switch':('switch','toggle-sequence','Checked'),
 'slider':('slider','slider','Volume '),
 'tabs':('Appearance','tap','Tab: appearance'),
 'select':('Select an option','three-taps','Express selected'),
 'motion-checkbox':('Accept terms','tap','Checked'),
 'motion-add-to-cart':('Add to cart','cart-sequence','Quantity 1'),
 'motion-bouncy-accordion':('What is Span?','tap','Expanded'),
 'motion-card':('Project','toggle-sequence','Selected'),
 'motion-swipe-deck':('revised-deck','deck','First removed'),
 'motion-swipeable-list':('revised-list','swipe-tap','First removed'),
 'motion-sortable-stack':('revised-sort','long-drag','Order: Second,First,Third,Fourth')
}
def contains(data,label):
    return any(label.lower() in field(n,k).lower() for n in nodes(data) for k in ('text','content-desc','state-desc'))
def exact_text(data,prefix):
    for n in nodes(data):
        for k in ('text','content-desc','state-desc'):
            if field(n,k).startswith(prefix):return field(n,k)
    raise RuntimeError('Native state label missing: '+prefix)
def checked_state(data,label):
    b=find(data,label)
    for n in nodes(data):
        if bounds(n)==b and field(n,'enabled')!='false' and field(n,'checkable')=='true':
            return 'Checked' if field(n,'checked')=='true' else 'Unchecked'
    raise RuntimeError('Actual checkable node missing for '+label)
def state(data,cid):
    if cid=='accordion':return 'Expanded' if contains(data,'Add items to your cart, then open checkout')else'Collapsed'
    if cid=='checkbox':return checked_state(data,'Marketing communications')
    if cid=='switch':return checked_state(data,'switch')
    if cid=='motion-checkbox':return checked_state(data,'Accept terms')
    if cid=='button':return exact_text(data,'Clicks:')
    if cid=='slider':return exact_text(data,'Volume ')
    if cid=='tabs':return exact_text(data,'Tab: ')
    if cid=='select':
        return 'Express selected' if contains(data,'Express') and not contains(data,'Select an option') and not contains(data,'Done')else'No selection'
    if cid=='motion-add-to-cart':return 'Quantity 1' if contains(data,'Remove from cart')else'Quantity 0'
    if cid=='motion-bouncy-accordion':return 'Expanded' if contains(data,'A native, reusable component library.')else'Collapsed'
    if cid=='motion-card':return exact_text(data,'Card: ').replace('Card: ','')
    if cid in ('motion-swipe-deck','motion-swipeable-list'):
        return 'First present' if contains(data,'First') else 'First removed'
    if cid=='motion-sortable-stack':
        labels=['First','Second','Third','Fourth']
        return 'Order: '+','.join(sorted(labels,key=lambda label:find(data,label,False)[1]))
    raise RuntimeError(cid)
def valid(actual,expected):
    if expected=='Volume ':
        m=re.fullmatch(r'Volume (\d+)',actual);return bool(m and int(m.group(1))>=65)
    return actual==expected
def prepare(cid,data):
    label,kind,expected=PLAY[cid]
    b=find(data,label);extra=None;third=None
    if kind=='three-taps':
        touch(b);time.sleep(.55);extra=find(xml(),'Express')
        touch(extra);time.sleep(.4);third=find(xml(),'Done')
        data=launch(cid);b=find(data,label)
    elif kind=='cart-sequence':
        touch(b);time.sleep(.7);extra=find(xml(),'Add one')
        touch(extra);time.sleep(.7);third=find(xml(),'Remove one')
        data=launch(cid);b=find(data,label)
    elif kind=='swipe-tap':
        row=find(data,'First',False);y=pt(row)[1]
        first_x=pt(b,.65)[0];last_x=pt(b,.45)[0]
        shell('input','swipe',first_x,y,last_x,y,450);time.sleep(.55)
        extra=find(xml(),'Delete')
        data=launch(cid);b=find(data,label)
    elif kind=='long-drag':
        first=find(data,'First',False);second=find(data,'Second',False)
        y1=pt(first)[1];y2=pt(second)[1];x=pt(b,.38)[0]
        drag_points=[x,y1,x,y2];extra=second
    def action():
        if kind=='tap':touch(b)
        elif kind=='hold':
            x,y=pt(b);shell('input','swipe',x,y,x,y,350)
        elif kind=='toggle-sequence':
            for n in range(3):
                touch(b)
                if n<2:time.sleep(.7)
        elif kind in ('three-taps','cart-sequence'):
            touch(b);time.sleep(.8);touch(extra);time.sleep(.65);touch(third)
        elif kind=='slider':sweep(b,.3,.78,450)
        elif kind=='deck':
            x1,y=pt(b,.28,.28);x2,_=pt(b,.84,.28);shell('input','swipe',x1,y,x2,y,430)
        elif kind=='swipe-tap':
            shell('input','swipe',first_x,y,last_x,y,450);time.sleep(.65);touch(extra)
        elif kind=='long-drag':
            x,y1,_,y2=drag_points
            commands=[f'input motionevent DOWN {x} {y1}','sleep 0.35']
            for step in range(1,9):
                y=round(y1+(y2-y1)*step/8);commands.extend([f'input motionevent MOVE {x} {y}','sleep 0.06'])
            commands.append(f'input motionevent UP {x} {y2}')
            shell('; '.join(commands),timeout=10)
        else:raise RuntimeError(kind)
    return data,b,extra,action,expected,cid,kind

def main():
    p=argparse.ArgumentParser();p.add_argument('--output',type=pathlib.Path,required=True);p.add_argument('--shard',type=int,default=0);p.add_argument('--shards',type=int,default=2)
    args=p.parse_args();args.output.mkdir(parents=True,exist_ok=True);(args.output/'kotlin').mkdir(exist_ok=True)
    shell('wm','size','720x1280');shell('wm','density','200')
    for key in ('window_animation_scale','transition_animation_scale','animator_duration_scale'):shell('settings','put','global',key,'1')
    shell('settings','put','system','show_touches','1')
    ids=[cid for i,cid in enumerate(IDS) if i%args.shards==args.shard];entries=[];errors={}
    for cid in ids:
        for attempt in range(2):
            try:
                item=capture(cid,args.output,sampled=attempt>0,prepare_action=prepare,reader=state,validator=valid)
                entries.append(item);print(cid,item['interaction'],item['durationMs'],flush=True);break
            except Exception as exc:
                (args.output/'kotlin'/(cid+'.mp4')).unlink(missing_ok=True)
                print(cid,'rejected',repr(exc),flush=True)
                if attempt==1:errors[cid]=repr(exc)
        (args.output/'manifest.json').write_text(json.dumps({'schemaVersion':1,'videos':entries},indent=2)+'\n')
    (args.output/'errors.json').write_text(json.dumps(errors,indent=2))
    assert len(entries)==len(ids),f'{len(entries)}/{len(ids)} captured {errors}'
if __name__=='__main__':main()
