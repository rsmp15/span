"""Actual native MIT beUI action component ROIs.
No synthetic icons or timing. Color masks are only source-backed visible
largest-component proxies; all other regions report baseline pixel change.
"""
import argparse,json,pathlib,re,xml.etree.ElementTree as ET
P=pathlib.Path
def density(m):
    d=m['density']
    return float(d) if isinstance(d,(int,float)) else float(re.findall(r'density:\s*(\d+)',str(d))[-1])/160*float(m.get('encodedDensityScale',1))
def union(*bs):
    v=[b for b in bs if b]
    return [min(b[0] for b in v),min(b[1] for b in v),max(b[2] for b in v),max(b[3] for b in v)] if v else None
def norm(m,b):
    w,h=m['widthPx'],m['heightPx'];x1,y1,x2,y2=b
    x1,y1,x2,y2=max(0,x1),max(0,y1),min(w,x2),min(h,y2)
    if x2<=x1 or y2<=y1:raise ValueError('Empty actual action ROI')
    return [x1/w,y1/h,(x2-x1)/w,(y2-y1)/h]
def exact_xml_bounds(path,m,labels):
    result=[]
    for side in ('before','after'):
        f=P(path).parent/(P(m[side]).stem+'.xml')
        if not f.is_file():continue
        for n in ET.fromstring(f.read_text()).iter('node'):
            if n.get('text','') not in labels and n.get('content-desc','') not in labels:continue
            b=list(map(int,re.findall(r'\d+',n.get('bounds',''))))
            if len(b)==4 and b[2]>b[0] and b[3]>b[1]:result.append(b)
    return union(*result)
LABELS={
'motion-button':('Save changes','Saved'),
'motion-bookmark-button':('Save','Saved'),
'motion-like-button':('128, Like','129, Like','128, Like, 128','129, Like, 129','Like'),
'motion-follow-button':('Follow','Following'),
'motion-lock-toggle':('Lock','Locked','Unlocked'),
'motion-mute-toggle':('Mute','Unmute'),
'motion-notification-bell':('2 unread notifications','3 unread notifications','Notifications, 2 unread','Notifications, 3 unread','Notifications'),
'motion-copy-button':('Copy','Copied'),
'motion-upvote-button':('412, Upvote','413, Upvote','412, Upvote, 412','413, Upvote, 413','Upvote')}
def features(path,m):
    cid=m['componentId'];s=density(m);gesture=m['gestureBoundsPx']
    observed=exact_xml_bounds(path,m,LABELS[cid])
    if cid=='motion-notification-bell':
        # New notification is an external trigger; measure actual bell from
        # native XML, never substitute the trigger itself.
        if not observed:raise ValueError('Actual independent notification bell bounds unavailable')
        b=observed
    else:b=union(gesture,observed)
    pad=12*s if cid in ('motion-like-button','motion-notification-bell') else 6*s
    roi=norm(m,[b[0]-pad,b[1]-pad,b[2]+pad,b[3]+pad])
    out={'actionSurfaceAndIcon':roi}
    if cid in ('motion-button','motion-bookmark-button','motion-lock-toggle','motion-follow-button','motion-upvote-button'):out['primaryPaint']=roi
    if cid=='motion-like-button':out['likeRosePaint']=roi
    if cid=='motion-copy-button':out['copyConfirmationPaint']=roi
    if cid=='motion-notification-bell':out['notificationBadgePaint']=roi
    return out,{'actualSemanticUnionPx':b,'actualXMLBoundsPx':observed,'touchBoundsPx':gesture}
def main():
    p=argparse.ArgumentParser();p.add_argument('--reference',required=True);p.add_argument('--candidate',required=True);p.add_argument('--out',required=True);a=p.parse_args()
    rm=json.loads(P(a.reference).read_text());cm=json.loads(P(a.candidate).read_text())
    rr,rn=features(a.reference,rm);cr,cn=features(a.candidate,cm);regions={}
    for k in sorted(set(rr)&set(cr)):
        f={'reference':rr[k],'candidate':cr[k]}
        if k=='primaryPaint':f.update(target=[2,133,247],background=[255,255,255],colorClass='blue')
        if k=='likeRosePaint':f.update(target=[244,63,94],background=[255,255,255],colorClass='red')
        if k=='copyConfirmationPaint':f.update(target=[5,150,105],background=[255,255,255],colorClass='green')
        if k=='notificationBadgePaint':f.update(target=[220,38,38],background=[255,255,255],colorClass='red')
        regions[k]=f
    P(a.out).write_text(json.dumps({'features':regions,'referenceOnlyRegions':sorted(set(rr)-set(cr)),'candidateOnlyRegions':sorted(set(cr)-set(rr)),
        'calibrationNotes':{'reference':rn,'candidate':cn,'limitations':'Actual semantic union (may exceed visible painted button). Native real largest connected color patch proxy, not full icon geometry. Copy transient confirmation may return to idle by final screenshot. Source and candidate real PTS unchanged.'}},indent=2))
if __name__=='__main__':main()
