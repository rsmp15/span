"""Derive reference ROI from observed native accessibility bounds.

For cross-framework comparison run separately with both reference and candidate
metadata. Regions are selected by logical marker/trigger, never by searching
for the lowest measured error. Review clips to confirm region coverage.
"""
import argparse,json,pathlib
def norm(m,b):
    w,h=m['widthPx'],m['heightPx'];x1,y1,x2,y2=b
    x1,y1,x2,y2=max(0,x1),max(0,y1),min(w,x2),min(h,y2)
    return [x1/w,y1/h,(x2-x1)/w,(y2-y1)/h]
def regions(m):
    x1,y1,x2,y2=m['gestureBoundsPx'];w,h=m['widthPx'],m['heightPx']
    if m['componentId']=='accordion':
        height=y2-y1
        # Entire two-item content area, same relative horizontal root width
        # and bounded to stay above separate checkbox fixture.
        content=norm(m,[x1,y1,x2,min(h*.69,y2+height*5)])
        chevron=norm(m,[max(x1,x2-height*.8),y1,x2,y2])
        return {'content':content,'follower':content,'chevron':chevron}
    pad=(x2-x1)*.2
    return {'checkbox':norm(m,[x1-pad,y1-pad,x2+pad,y2+pad])}
p=argparse.ArgumentParser()
p.add_argument('--reference',required=True);p.add_argument('--candidate')
p.add_argument('--out',required=True)
a=p.parse_args();rm=json.loads(pathlib.Path(a.reference).read_text());cm=json.loads(pathlib.Path(a.candidate).read_text()) if a.candidate else rm
rr,cr=regions(rm),regions(cm)
features={}
for name in rr:
    f={'reference':rr[name],'candidate':cr[name]}
    if name=='content':f.update(target=[214,0,166],background=[255,255,255],colorClass='magenta')
    if name=='follower':f.update(target=[0,160,80],background=[255,255,255],colorClass='green')
    if name=='chevron':f.update(rotationTemplate=True)
    if name=='checkbox':
        # Upstream accent in oklch(0.6204 0.195 253.83) maps approximately
        # to sRGB(4,133,247). White background projection is an estimate
        # affected by field color and video compression, not true opacity.
        f.update(target=[4,133,247],background=[255,255,255],colorClass='blue')
    features[name]=f
pathlib.Path(a.out).write_text(json.dumps({'features':features},indent=2))
