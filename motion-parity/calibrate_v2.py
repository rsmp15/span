"""Choose declared logical ROIs for v2 and beUI native captures.

Actual accessibility bounds and known fixture geometry only. A missing
supporting region is reported, never replaced with guessed motion coordinates.
Visual review remains required: light/white silhouette proxies can be fragile
in compressed footage. These are feature windows, not entire-screen scores.
"""
import argparse,json,pathlib,re
P=pathlib.Path

def dscale(m):
    d=m.get('density')
    if isinstance(d,(int,float)) and d>0:return float(d)
    found=re.findall(r'density:\s*(\d+)',str(d))
    if not found:raise ValueError('Unknown logical device density')
    return float(found[-1])/160

def norm(m,b):
    w,h=m['widthPx'],m['heightPx'];x1,y1,x2,y2=b
    x1,y1,x2,y2=max(0,x1),max(0,y1),min(w,x2),min(h,y2)
    if x2<=x1 or y2<=y1:raise ValueError('Empty logical ROI')
    return [x1/w,y1/h,(x2-x1)/w,(y2-y1)/h]

def union(*bounds):
    valid=[b for b in bounds if b]
    if not valid:return None
    return [min(b[0] for b in valid),min(b[1] for b in valid),
            max(b[2] for b in valid),max(b[3] for b in valid)]

def pad(b,p):return [b[0]-p,b[1]-p,b[2]+p,b[3]+p]

def related(m,label):
    return union(m.get('relatedBoundsBeforePx',{}).get(label),m.get('relatedBoundsAfterPx',{}).get(label))

def regions(m):
    s=dscale(m);b=m['gestureBoundsPx'];cid=m['componentId'];out={}
    if cid=='button':
        out['button']=norm(m,pad(b,s*2))
    elif cid=='switch':
        root=related(m,'motion switch') or b
        out['switchTrack']=norm(m,pad(root,s*2))
        # Central strip avoids the white page immediately outside the capsule.
        x1,y1,x2,y2=root
        cx,cy=(x1+x2)/2,(y1+y2)/2
        # Actual pinned root is 48x24dp; accessibility hitbox can be taller.
        # Restrict white-knob probe to the central visual band, not surrounding
        # white page in an enlarged touch target. Accent ROI remains generous
        # to detect actual off-spec visual dimensions.
        out['switchThumb']=norm(m,[cx-20*s,cy-6*s,cx+20*s,cy+6*s])
    elif cid=='slider':
        track=m.get('sliderVisualTrackBoundsPx')
        if track is None:
            # The accessible track can include extra hit slop; sibling Button
            # is the same actual full-width layout in the matched fixture.
            button=related(m,'motion button')
            knob=related(m,'motion slider thumb') or b
            if button:
                cy=(knob[1]+knob[3])/2
                track=[button[0],cy-10*s,button[2],cy+10*s]
        thumb=related(m,'motion slider thumb') or b
        if track is None:
            # Both fixtures define an explicit full-width row with 20dp
            # horizontal padding and 20dp track height. This is disclosed
            # layout inference, not an observed accessibility track box.
            cy=(thumb[1]+thumb[3])/2
            track=[20*s,cy-10*s,m['widthPx']-20*s,cy+10*s]
        out['sliderFill']=norm(m,pad(track,s*2))
        x1,y1,x2,y2=track
        out['sliderThumb']=norm(m,[x1+s*2,y1+s*4,x2-s*2,y2-s*4])
    elif cid=='tabs':
        tabs=union(related(m,'motion tab short'),related(m,'motion tab long'))
        if tabs:
            x1,y1,x2,y2=tabs
            out['tabsIndicator']=norm(m,[x1,y1+s*2,x2,y2-s*2])
    elif cid=='select':
        trigger=related(m,'motion select')
        if m['transition']=='open':trigger=trigger or b
        if trigger:
            x1,y1,x2,y2=trigger
            out['selectChevron']=norm(m,[max(x1,x2-(y2-y1)*.85),y1,x2,y2])
        options=union(related(m,'motion option one'),related(m,'motion option two'))
        if options:out['selectPopover']=norm(m,pad(options,s*12))
    elif cid=='motion-checkbox':
        # The accessible row contains the checkbox and label. Pinned source
        # box is the logical leading 20dp square, not the entire text row.
        x1,y1,x2,y2=b;cy=(y1+y2)/2
        out['checkbox']=norm(m,[x1-2*s,cy-12*s,min(x2, x1+22*s),cy+12*s])
    elif cid=='motion-bouncy-accordion':
        first=related(m,'Motion accordion probe') or b
        follower=related(m,'Motion follower')
        region=union(first,follower)
        # The fixture row is full width, but on some native ports the
        # accessible title maps only to an inner text node. Use explicit
        # fixture 20dp edges and observed vertical neighbor motion.
        left,right=20*s,m['widthPx']-20*s
        if region:out['content']=norm(m,[left,region[1]-12*s,right,region[3]+12*s])
        cy=(first[1]+first[3])/2
        out['chevron']=norm(m,[right-40*s,cy-27*s,right,cy+27*s])
    elif cid=='motion-add-to-cart':
        # Union measured add and all step-button rectangles from before and
        # after native state. The 32dp count sits between both buttons.
        region=union(b,*(related(m,x) for x in ('Add to cart','Add one','Remove one','Remove from cart')))
        if region:
            # Whole blue pill starts at known fixture leading edge. A
            # native semantic label can be only text, not the drawn surface.
            left=20*s
            out['cartPill']=norm(m,[max(0,left-4*s),region[1]-10*s,
                max(region[2]+12*s,left+180*s),region[3]+10*s])
    return out

def main():
    p=argparse.ArgumentParser();p.add_argument('--reference',required=True);p.add_argument('--candidate',required=True);p.add_argument('--out',required=True)
    a=p.parse_args();rm=json.loads(P(a.reference).read_text());cm=json.loads(P(a.candidate).read_text())
    rr,cr=regions(rm),regions(cm);features={}
    for k in sorted(set(rr)&set(cr)):
        f={'reference':rr[k],'candidate':cr[k]}
        if k in ('button','switchTrack','sliderFill','checkbox','cartPill'):
            f.update(target=[2,133,247],background=[255,255,255],colorClass='blue')
        if k in ('switchThumb','sliderThumb'):
            f.update(target=[255,255,255],background=[235,235,236],colorClass='white')
        if k=='tabsIndicator':f.update(target=[255,255,255],background=[244,244,244],colorClass='white')
        if k in ('chevron','selectChevron'):f.update(rotationTemplate=True)
        if k=='content':f.update(target=[214,0,166],background=[245,245,245],colorClass='magenta')
        features[k]=f
    if not features:raise ValueError('No matched logical feature regions')
    P(a.out).write_text(json.dumps({'features':features,'referenceOnlyRegions':sorted(set(rr)-set(cr)),
        'candidateOnlyRegions':sorted(set(cr)-set(rr)),
        'calibrationNotes':'Accessibility-derived feature windows. Slider track may be inferred only from explicit 20dp fixture layout when hidden by platform semantics; projected colors and white masks are approximate. Review actual decoded frames before interpretation.'},indent=2))
if __name__=='__main__':main()
