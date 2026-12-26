"""Actual beUI gesture feature windows, calibrated from native source/candidate data.
Use observed control bounds and endpoint screenshot text ink. Original color
patches and label template tracking are geometry proxies, not whole-screen scores.
"""
import argparse,json,pathlib,re
import cv2,numpy as np
P=pathlib.Path
def dscale(m):
    d=m['density']
    if isinstance(d,(int,float)):return float(d)
    return float(re.findall(r'density:\s*(\d+)',str(d))[-1])/160*float(m.get('encodedDensityScale',1))
def norm(m,b):
    w,h=m['widthPx'],m['heightPx'];x1,y1,x2,y2=b
    x1,y1,x2,y2=max(0,x1),max(0,y1),min(w,x2),min(h,y2)
    if x2<=x1 or y2<=y1:raise ValueError('Empty actual gesture feature ROI')
    return [x1/w,y1/h,(x2-x1)/w,(y2-y1)/h]
def related(m,label,side):
    return m.get('relatedBounds'+side+'Px',{}).get(label)
def union(*bs):
    v=[b for b in bs if b]
    return [min(b[0] for b in v),min(b[1] for b in v),max(b[2] for b in v),max(b[3] for b in v)] if v else None
def pad(b,p):return [b[0]-p,b[1]-p,b[2]+p,b[3]+p]
def first_label_template(path,m,b):
    # Native source-leading grip is 44dp plus 4dp padding/gap; start after
    # the actual grip. Crop the real initial dark glyphs, not a synthetic
    # font or component render. Template size/position fixed before scoring.
    img=cv2.imread(str(P(path).parent/m['before']))
    if img is None or img.shape[:2]!=(m['heightPx'],m['widthPx']):return None
    s=dscale(m);x1,y1,x2,y2=b
    x1=max(0,round(x1+52*s));x2=min(m['widthPx'],round(x1+180*s));y1=max(0,round(y1+7*s));y2=min(m['heightPx'],round(y2-7*s))
    if x2<=x1 or y2<=y1:return None
    crop=cv2.cvtColor(img[y1:y2,x1:x2],cv2.COLOR_BGR2GRAY)
    ys,xs=np.nonzero(crop<130)
    if len(xs)<10:return None
    a=[x1+int(xs.min()),y1+int(ys.min()),x1+int(xs.max())+1,y1+int(ys.max())+1]
    return norm(m,pad(a,3*s))
def features(path,m):
    cid=m['componentId'];s=dscale(m);b=m['gestureBoundsPx'];out={};note={}
    if cid=='motion-swipe-deck':
        # Actual card bounds + documented 90dp max vertical rubber band;
        # include whole horizontal screen for real offscreen exit pixels.
        out['deckOriginalColorPatch']=norm(m,[0,b[1]-90*s,m['widthPx'],b[3]+110*s])
        out['deckVisibleStack']=norm(m,[0,b[1]-90*s,m['widthPx'],b[3]+110*s])
        note['deckOriginalColorPatch']='Maya actual gradient blue region is a color/extent proxy; subsequent card dark gradient can overlap; verify pixels.'
    elif cid=='motion-swipeable-list':
        rows=union(b,*(related(m,k,side) for k in ('Inspect data flow','Build component','Verify behavior') for side in ('Before','After')))
        if rows:
            out['listMotion']=norm(m,pad(rows,4*s))
            out['deleteActionPaint']=norm(m,[b[0]-4*s,b[1]-4*s,b[2]+4*s,b[3]+4*s])
        note['deleteActionPaint']='Actual destructive action color mask on first-row native ROI. Source/candidate palette differences not true opacity.'
    elif cid=='motion-sortable-stack':
        rows=union(b,*(related(m,k,side) for k in ('Inspect data flow','Build component','Verify behavior') for side in ('Before','After')))
        if not rows:rows=[b[0],b[1],b[2],b[3]+152*s]
        out['sortableRows']=norm(m,pad(rows,24*s))
        template=first_label_template(path,m,b)
        if template:
            out['liftedLabelTracking']=norm(m,pad(rows,24*s));note['liftedLabelTemplate']=template
        note['sortableRows']='Actual observed row windows; first-label tracking uses actual original endpoint screenshot glyph pixels, never a rendered replacement.'
    elif cid=='motion-card':
        out['cardSelectionOutline']=norm(m,pad(b,4*s));out['cardPressSurface']=norm(m,pad(b,4*s))
    return out,note
def main():
    p=argparse.ArgumentParser();p.add_argument('--reference',required=True);p.add_argument('--candidate',required=True);p.add_argument('--out',required=True);a=p.parse_args()
    rm=json.loads(P(a.reference).read_text());cm=json.loads(P(a.candidate).read_text())
    rr,rn=features(a.reference,rm);cr,cn=features(a.candidate,cm);output={}
    for k in sorted(set(rr)&set(cr)):
        f={'reference':rr[k],'candidate':cr[k]}
        if k=='deckOriginalColorPatch':f.update(target=[49,95,145],background=[29,40,54],colorClass='blue')
        if k=='deleteActionPaint':f.update(target=[220,38,38],background=[255,255,255],colorClass='red')
        if k=='cardSelectionOutline':f.update(target=[4,133,247],background=[255,255,255],colorClass='blue')
        if k=='liftedLabelTracking':
            f.update(trackingTemplate=True,referenceTemplate=rn['liftedLabelTemplate'],candidateTemplate=cn['liftedLabelTemplate'])
        output[k]=f
    if not output:raise ValueError('No actual matched beUI gesture feature windows')
    P(a.out).write_text(json.dumps({'features':output,'referenceOnlyRegions':sorted(set(rr)-set(cr)),'candidateOnlyRegions':sorted(set(cr)-set(rr)),
         'calibrationNotes':{'reference':rn,'candidate':cn,'limitations':'Actual native labels/card colors; differing child icon/text rendering not pixel parity. Original source row/layout geometry is preserved; no timing rescaling.'}},indent=2))
if __name__=='__main__':main()
