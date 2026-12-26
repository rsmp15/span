"""Actual native top Toast stack ROI calibration.
Source title/description/action native bounds and real timed-visible screenshot
hierarchy determine independent content and stack regions; no guessed card mask.
"""
import argparse,json,pathlib,re,xml.etree.ElementTree as ET
from calibrate_beui_actions import density,union,norm
P=pathlib.Path
LABELS=('First notification','Second notification','Third notification','Timed notification','Saved for later','Dismiss first','Dismiss second','Dismiss third','Dismiss timed')
def visible_xml_bounds(path,m,side):
    if side=='timed':
        screenshot=m.get('timedVisibleScreenshot')
        if not screenshot:return []
        file=P(path).parent/(P(screenshot['file']).stem+'.xml')
    else:file=P(path).parent/(P(m[side]).stem+'.xml')
    if not file.is_file():return []
    out=[]
    for n in ET.fromstring(file.read_text()).iter('node'):
        if n.get('text','') not in LABELS and n.get('content-desc','') not in LABELS:continue
        b=list(map(int,re.findall(r'\d+',n.get('bounds',''))))
        if len(b)==4 and b[2]>b[0] and b[3]>b[1]:out.append(b)
    return out
def features(path,m):
    s=density(m);observed=union(*(b for side in ('before','after','timed') for b in visible_xml_bounds(path,m,side)),
        *(v for side in ('Before','After') for k,v in m.get('relatedBounds'+side+'Px',{}).items() if k in LABELS))
    if not observed:raise ValueError('Actual independent visible Toast bounds unavailable')
    # Top-stack actual observed contents + source16dp outer padding and
    # 2×10dp stack offsets; keep separate from underlying buttons and system
    # status bar when possible. Swipe may exit above this visible ROI.
    x1,y1,x2,y2=observed
    upper=max(0,y1-28*s)
    lower=min(m['heightPx'],y2+36*s)
    return {'toastStackAndShadow':norm(m,[0,upper,m['widthPx'],lower]),
            'toastFrontContent':norm(m,[x1-8*s,upper,x2+8*s,lower])}, {'actualObservedToastContentPx':observed,'visibleStackWindowPx':[0,upper,m['widthPx'],lower]}
def main():
    p=argparse.ArgumentParser();p.add_argument('--reference',required=True);p.add_argument('--candidate',required=True);p.add_argument('--out',required=True);a=p.parse_args()
    rm=json.loads(P(a.reference).read_text());cm=json.loads(P(a.candidate).read_text())
    rr,rn=features(a.reference,rm);cr,cn=features(a.candidate,cm)
    P(a.out).write_text(json.dumps({'features':{k:{'reference':rr[k],'candidate':cr[k]} for k in sorted(set(rr)&set(cr))},'referenceOnlyRegions':sorted(set(rr)-set(cr)),'candidateOnlyRegions':sorted(set(cr)-set(rr)),
        'calibrationNotes':{'reference':rn,'candidate':cn,'limitations':'Actual native visible contents, independent top stack ROI; bright panel on bright page and multiple overlapping cards are not separable without controlled marker. Pixel change proxy, not exact card count or pose. Actual timer callback and timed visible screenshots separately verified.'}},indent=2))
if __name__=='__main__':main()
