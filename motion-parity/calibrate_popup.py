"""Calibrate actual native popup feature windows from observed accessibility and screenshots.

No hand-drawn modal geometry, no guessed time. Accessible labels locate real
trigger/content regions; a dialog bright-panel connected component can establish
a visual endpoint when the backdrop separates it. Popover/Menu white-on-white
edges may be ambiguous, so their content/shadow ROI remains a pixel-change proxy.
"""
import argparse,json,pathlib,re,xml.etree.ElementTree as ET
import cv2,numpy as np
P=pathlib.Path
def density(m):
    d=m['density']
    if isinstance(d,(int,float)):return float(d)
    return float(re.findall(r'density:\s*(\d+)',str(d))[-1])/160*float(m.get('encodedDensityScale',1))
def union(*bs):
    v=[b for b in bs if b]
    return [min(b[0] for b in v),min(b[1] for b in v),max(b[2] for b in v),max(b[3] for b in v)] if v else None
def pad(b,p):
    return [b[0]-p,b[1]-p,b[2]+p,b[3]+p]
def norm(m,b):
    w,h=m['widthPx'],m['heightPx'];x1,y1,x2,y2=b
    x1,y1,x2,y2=max(0,x1),max(0,y1),min(w,x2),min(h,y2)
    if x2<=x1 or y2<=y1:raise ValueError('Empty actual popup feature ROI')
    return [x1/w,y1/h,(x2-x1)/w,(y2-y1)/h]
def xml_bounds(meta_path,m,side,label):
    # Preserve observed native accessibility bounds; original files are XML
    # paired with the exact native screenshots, not manually specified ROIs.
    screenshot=m.get(side)
    if not screenshot:return None
    xml=P(meta_path).parent/(P(screenshot).stem+'.xml')
    if not xml.is_file():return None
    nodes=list(ET.fromstring(xml.read_text()).iter('node'))
    for n in nodes:
        values=(n.get('text',''),n.get('content-desc',''))
        if label in values or (label in ('radio a','radio b','First option','Second option') and any(x.startswith(label+',') for x in values)):
            b=list(map(int,re.findall(r'\d+',n.get('bounds',''))))
            if len(b)==4 and b[2]>b[0] and b[3]>b[1]:return b
    return None
def related(meta_path,m,label):
    return union(xml_bounds(meta_path,m,'before',label),xml_bounds(meta_path,m,'after',label),
       m.get('relatedBoundsBeforePx',{}).get(label),m.get('relatedBoundsAfterPx',{}).get(label))
def actual_dialog_rect(meta_path,m,side,anchor):
    image=P(meta_path).parent/m[side]
    pixels=cv2.imread(str(image))
    if pixels is None:return None
    h,w=pixels.shape[:2]
    if (w,h)!=(m['widthPx'],m['heightPx']):return None
    # Light fixture actual modal panel is bright; backdrop substantially
    # darkens the surrounding app. Do not assert a panel when inseparable.
    x1,y1,x2,y2=round(.02*w),round(.10*h),round(.98*w),round(.90*h)
    crop=pixels[y1:y2,x1:x2]
    mask=(crop.min(axis=2)>238).astype(np.uint8)
    count,labels,stats,_=cv2.connectedComponentsWithStats(mask,connectivity=8)
    ax1,ay1,ax2,ay2=anchor
    options=[]
    for l in range(1,count):
        x,y,cw,ch,area=stats[l]
        b=[int(x+x1),int(y+y1),int(x+x1+cw),int(y+y1+ch)]
        if cw<.30*w or ch<.06*h or area<.03*w*h:continue
        # Native rounded panel edge and accessible wrapper can differ by
        # 1–2 raster pixels; allow only that independent segmentation margin.
        if b[0]>ax1+2 or b[1]>ay1+2 or b[2]<ax2-2 or b[3]<ay2-2:continue
        if cw>=crop.shape[1]*.98 and ch>=crop.shape[0]*.98:continue
        options.append((area,b))
    return max(options)[1] if options else None
def regions(path,m):
    s=density(m); cid=m['componentId'];b=m['gestureBoundsPx'];out={};notes={}
    if cid=='radio':
        for label,key in [('radio a','radioA'),('radio b','radioB')]:
            r=related(path,m,label)
            if r:out[key]=norm(m,pad(r,4*s))
    elif cid=='popover':
        panel=union(related(path,m,'Popover content'),related(path,m,'Close popover'))
        if panel:
            cx=(panel[0]+panel[2])/2
            out['popoverContentAndShadow']=norm(m,[cx-128*s,panel[1]-20*s,cx+128*s,panel[3]+20*s])
            notes['popoverContentAndShadow']='Actual content/close bounds; explicit 240dp source fixture width + 8dp shadow margin. White panel on white page may have ambiguous edge.'
        anchor=related(path,m,'Open popover')
        if anchor:out['popoverTrigger']=norm(m,pad(anchor,2*s))
    elif cid=='menu':
        items=union(related(path,m,'First option'),related(path,m,'Second option'))
        if items:out['menuContentAndShadow']=norm(m,pad(items,16*s))
        anchor=related(path,m,'Open menu')
        if anchor:out['menuTrigger']=norm(m,pad(anchor,2*s))
        notes['menuContentAndShadow']='Actual menu item bounds plus logical outer padding/shadow, not asserted card outline.'
    elif cid=='dialog':
        content=union(related(path,m,'Dialog surface'),related(path,m,'Close dialog'))
        opened='after' if m['transition']=='open' else 'before'
        panel=actual_dialog_rect(path,m,opened,content) if content else None
        if panel:
            notes['dialogPanelEndpointObservedPx']=panel
            # Include downward drag travel plus shadow. Geometry is a bright
            # surface silhouette proxy, not text/pixel-perfect card matching.
            out['dialogPanel']=norm(m,[panel[0]-10*s,panel[1]-10*s,panel[2]+10*s,panel[3]+140*s])
        elif content:
            notes['dialogPanelEndpointObservedPx']=None
            out['dialogContentAndShadow']=norm(m,[max(0,20*s),content[1]-60*s,min(m['widthPx'],m['widthPx']-20*s),content[3]+150*s])
        anchor=related(path,m,'Open dialog')
        if anchor:out['dialogTrigger']=norm(m,pad(anchor,2*s))
        # Fixed safe lower-left blank fixture region, outside dialog content
        # and system nav. This measures actual backdrop darkening only.
        h=m['heightPx'];out['dialogBackdrop']=norm(m,[24*s,h-150*s,48*s,h-126*s])
    return out,notes
def closed_backdrop_rgb(path,m,roi):
    # Same exact fixture's actual modal-closed PNG, not assumed pure white.
    # Flutter Scaffold may have #f5f5f5 while RN fixture root is white.
    f=P(path).parent/"dialog-open-before.png"
    if not f.is_file():return None
    img=cv2.imread(str(f))
    if img is None or img.shape[:2]!=(m['heightPx'],m['widthPx']):return None
    x,y,rw,rh=roi;w,h=m['widthPx'],m['heightPx']
    patch=img[round(y*h):round((y+rh)*h),round(x*w):round((x+rw)*w)]
    if not patch.size:return None
    color=np.median(patch.reshape(-1,3),axis=0)[::-1]
    if np.max(color)-np.min(color)>20:return None
    return [float(v) for v in color]
def main():
    p=argparse.ArgumentParser();p.add_argument('--reference',required=True);p.add_argument('--candidate',required=True);p.add_argument('--out',required=True)
    a=p.parse_args();rm=json.loads(P(a.reference).read_text());cm=json.loads(P(a.candidate).read_text())
    rr,rn=regions(a.reference,rm);cr,cn=regions(a.candidate,cm);features={}
    for k in sorted(set(rr)&set(cr)):
        f={'reference':rr[k],'candidate':cr[k]}
        if k in ('radioA','radioB','popoverTrigger','menuTrigger','dialogTrigger'):
            f.update(target=[4,133,247],background=[255,255,255],colorClass='blue')
        if k=='dialogPanel':
            rb=closed_backdrop_rgb(a.reference,rm,rr['dialogBackdrop']) if 'dialogBackdrop' in rr else None
            cb=closed_backdrop_rgb(a.candidate,cm,cr['dialogBackdrop']) if 'dialogBackdrop' in cr else None
            if rb is not None and cb is not None:
                f.update(target=[255,255,255],background=[80,80,80],colorClass='white',
                  referenceBackdropGate={'roi':rr['dialogBackdrop'],'closedRGB':rb,'minimumDarkening':.04},
                  candidateBackdropGate={'roi':cr['dialogBackdrop'],'closedRGB':cb,'minimumDarkening':.04})
                rn['dialogPanelGate']='Actual independent blank backdrop must darken at least 4% of its own closed screenshot luminance; otherwise bright panel is not separable from the page. No geometry inferred (null), zero measured marker coverage.'
                cn['dialogPanelGate']=rn['dialogPanelGate']
            else:rn['dialogPanelGate']='Missing independent closed baseline; panel ROI is change-only, not measured bright geometry.'
        if k=='dialogBackdrop':
            rb=closed_backdrop_rgb(a.reference,rm,rr[k]);cb=closed_backdrop_rgb(a.candidate,cm,cr[k])
            rn['actualClosedBackdropBackgroundRGB']=rb;cn['actualClosedBackdropBackgroundRGB']=cb
            if rb is not None and cb is not None:f.update(target=[0,0,0],referenceBackground=rb,candidateBackground=cb)
            else:rn['backdropNote']='No verified per-side actual closed background; mean pixel delta only.'
        features[k]=f
    if not features:raise ValueError('No matched actual popup feature windows')
    P(a.out).write_text(json.dumps({'features':features,'referenceOnlyRegions':sorted(set(rr)-set(cr)),
        'candidateOnlyRegions':sorted(set(cr)-set(rr)),
        'calibrationNotes':{'reference':rn,'candidate':cn,'limitations':'Fixture close-button child design differs; content/shadow ROI is change proxy. Actual modal panel geometry only when independently visible from original native endpoint screenshot.'}},indent=2))
if __name__=='__main__':main()
