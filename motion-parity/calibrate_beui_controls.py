"""Actual native MIT motion controls, distinct from HeroUI variants."""
import argparse,json,pathlib,re
from calibrate_beui_actions import density,union,norm
P=pathlib.Path
def related(m,label):
    return union(m.get('relatedBoundsBeforePx',{}).get(label),m.get('relatedBoundsAfterPx',{}).get(label))
def features(m):
    d=density(m);cid=m['componentId'];gesture=m['gestureBoundsPx'];out={};note={}
    if cid=='motion-radio':
        items=union(related(m,'Option A'),related(m,'Option B'))
        if not items:raise ValueError('Actual source radio option rectangles unavailable')
        # Native source20dp leading ring; selected indicator is separate8dp dot.
        out['radioDot']=norm(m,[items[0]-3*d,items[1]-2*d,items[0]+24*d,items[3]+2*d])
        out['radioRingAndDot']=out['radioDot']
        note['radioDot']='Only compact blue components <=13dp in both axes admitted, not the 20dp outer ring. Merge/occlusion can make actual dot unknown; no inferred coordinates.'
    elif cid=='motion-switch':
        root=related(m,'Enable notifications') or gesture
        x1,y1,x2,y2=root;cy=(y1+y2)/2
        out['switchTrack']=norm(m,[x1-2*d,cy-16*d,x1+50*d,cy+16*d])
        out['switchThumbCentralProbe']=norm(m,[x1+4*d,cy-7*d,x1+44*d,cy+7*d])
        note['switchTrack']='Pinned distinct beUI default 48×28dp track with 20dp thumb, not 48×24 HeroUI.'
    elif cid=='motion-range-slider':
        root=related(m,'actual slider track') or gesture
        x1,y1,x2,y2=root;cy=(y1+y2)/2
        out['rangeTrack']=norm(m,[x1-2*d,cy-20*d,x2+2*d,cy+20*d])
        out['rangeThumb']=out['rangeTrack']
        note['rangeThumb']='Dark connected bar within actual track ROI; no synthetic x inferred from displayed value. Source thumb4×24, height changes during actual grab.'
    elif cid=='motion-tabs':
        items=union(related(m,'Short'),related(m,'Longer tab'))
        if not items:raise ValueError('Actual source tab rectangles unavailable')
        x1,y1,x2,y2=items;out['tabsPillIndicator']=norm(m,[x1-2*d,y1-2*d,x2+2*d,y2+2*d])
        note['tabsPillIndicator']='Actual blue pill indicator; source label foreground clips inside indicator, color mask is visible extent proxy not icon/text parity.'
    return out,note
def main():
    p=argparse.ArgumentParser();p.add_argument('--reference',required=True);p.add_argument('--candidate',required=True);p.add_argument('--out',required=True);a=p.parse_args()
    rm=json.loads(P(a.reference).read_text());cm=json.loads(P(a.candidate).read_text());rr,rn=features(rm);cr,cn=features(cm);regions={}
    for k in sorted(set(rr)&set(cr)):
        f={'reference':rr[k],'candidate':cr[k]}
        if k in ('radioDot','radioRingAndDot','switchTrack','tabsPillIndicator'):f.update(target=[2,133,247],background=[252,252,252],colorClass='blue')
        if k=='radioDot':
            f.update(referenceComponentMaxPx=round(13*density(rm)),candidateComponentMaxPx=round(13*density(cm)),
                referenceComponentMinPx=round(3*density(rm)),candidateComponentMinPx=round(3*density(cm)))
        if k=='switchThumbCentralProbe':f.update(target=[255,255,255],background=[220,220,220],colorClass='white')
        if k=='rangeThumb':f.update(target=[25,25,25],background=[245,245,245],colorClass='dark')
        regions[k]=f
    if not regions:raise ValueError('No meaningful actual matched MIT control feature')
    P(a.out).write_text(json.dumps({'features':regions,'referenceOnlyRegions':sorted(set(rr)-set(cr)),'candidateOnlyRegions':sorted(set(cr)-set(rr)),
        'calibrationNotes':{'reference':rn,'candidate':cn,'limitations':'Actual native semantic geometry and actual visible color masks; larger native touch target is not visual layout. Source/candidate real PTS, no inferred intermediate positions.'}},indent=2))
if __name__=='__main__':main()
