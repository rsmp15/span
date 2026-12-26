"""Every decoded frame, with PTS; compares matching capture metadata only.

Calibration JSON holds named regions: {feature:{reference:[x,y,w,h],
candidate:[x,y,w,h],target:[R,G,B],background:[R,G,B]}}. ROI coordinates
are fractional screen dimensions, each source calibrated to the same logical
content. target/background optional; without them report baseline pixel
change, not inferred opacity.
"""
import argparse, csv, hashlib, json, pathlib, subprocess
import cv2
import numpy as np

FIELDS=('componentId','variant','fixture','gesture','transition','gestureDurationMs','theme','reducedMotion','platform')
def load_clip(meta_path):
    meta=json.loads(pathlib.Path(meta_path).read_text())
    clip=pathlib.Path(meta_path).parent/meta['clip']
    if hashlib.sha256(clip.read_bytes()).hexdigest()!=meta['sha256']:
        raise ValueError(f'{clip}: checksum mismatch')
    parts=json.loads(subprocess.check_output(['ffprobe','-v','error','-select_streams','v:0',
      '-show_frames','-show_entries','frame=best_effort_timestamp_time','-of','json',clip]))['frames']
    pts=np.array([float(p['best_effort_timestamp_time']) for p in parts])
    if not len(pts) or np.any(np.diff(pts)<0): raise ValueError(f'{clip}: missing/backward native PTS')
    cap=cv2.VideoCapture(str(clip))
    frames=[]
    while True:
        ok,im=cap.read()
        if not ok: break
        frames.append(cv2.cvtColor(im,cv2.COLOR_BGR2RGB))
    cap.release()
    if len(frames)!=len(pts): raise ValueError(f'{clip}: decoded frames != PTS')
    # Some actual simctl VFR captures code more than one frame at an identical
    # original PTS. Keep the raw recording untouched; for time-aligned scoring,
    # use only its first frame per timestamp and disclose omitted duplicates.
    # This avoids treating two same-time samples as distinct temporal evidence.
    keep=np.r_[True,np.diff(pts)>0]
    duplicate_details=[]
    for i in np.flatnonzero(~keep):
        previous=i-1
        duplicate_details.append({'originalFrameIndex':int(i),'originalPtsSeconds':float(pts[i]),
           'meanAbsRGBDeltaFromPrevious':float(np.mean(np.abs(frames[i].astype(np.int16)-frames[previous].astype(np.int16))))})
    meta['nativePtsDiagnostics']={'originalDecodedFrames':len(frames),'uniqueTimes':int(keep.sum()),
        'duplicatePtsFrames':len(duplicate_details),'duplicateDetails':duplicate_details,
        'method':'Original raw clip untouched; chronological first actual frame at each PTS only for comparison.'}
    if meta.get('platform')=='android-emulator':
        try:
            from winscope import read_winscope
            clock=read_winscope(clip)
            clock['uniqueFrameElapsedNs']=[n for n,k in zip(clock['nativeFrameElapsedNs'],keep) if k]
            meta['nativeFrameClock']=clock
        except (ValueError,KeyError,IndexError,subprocess.SubprocessError) as err:
            meta['nativeFrameClock']={'status':'UNAVAILABLE_OR_UNVERIFIED','reason':str(err)[:300]}
    unique=pts[keep]
    return meta,unique-unique[0],[f for f,k in zip(frames,keep) if k]

def process(pts,frames,regions,side,tracking_frame=None):
    h,w=frames[0].shape[:2]
    result={}
    for name,config in regions.items():
        x,y,rw,rh=config[side]
        if min(x,y,rw,rh)<0 or x+rw>1.000001 or y+rh>1.000001: raise ValueError('invalid normalized ROI')
        xa,ya,xb,yb=round(x*w),round(y*h),round((x+rw)*w),round((y+rh)*h)
        if xb<=xa or yb<=ya: raise ValueError('empty ROI')
        baseline=frames[0][ya:yb,xa:xb].astype(np.float32)
        targets=config.get(side+'Target',config.get('target')); bg=config.get(side+'Background',config.get('background'))
        tracker=None
        if config.get('trackingTemplate') and tracking_frame is not None:
            tx,ty,tw,th=config[side+'Template']
            ah,aw=tracking_frame.shape[:2]
            template=tracking_frame[round(ty*ah):round((ty+th)*ah),round(tx*aw):round((tx+tw)*aw)]
            if template.size:
                gray=cv2.cvtColor(template,cv2.COLOR_RGB2GRAY)
                if gray.shape[0]<=yb-ya and gray.shape[1]<=xb-xa and gray.std()>3:
                    tracker=gray
        templates=[]
        if config.get('rotationTemplate'):
            ink=np.clip((255-baseline.mean(axis=2))/255,0,1).astype(np.float32)
            ys,xs=np.nonzero(ink>.35)
            if len(xs)>5:
                pivot=(float((xs.min()+xs.max())/2),float((ys.min()+ys.max())/2))
                for angle in range(-180,181,5):
                    matrix=cv2.getRotationMatrix2D(pivot,angle,1)
                    templates.append((angle,cv2.warpAffine(ink,matrix,(ink.shape[1],ink.shape[0]))))
        rows=[]
        for t,frame in zip(pts,frames):
            region=frame[ya:yb,xa:xb].astype(np.float32)
            diff=np.sqrt(np.mean((region-baseline)**2,axis=2))/255
            row={'tMs':float(t*1000),'meanDelta':float(diff.mean()),'changedArea':float((diff>.07).mean())}
            if targets is not None and bg is not None:
                target=np.asarray(targets,np.float32); background=np.asarray(bg,np.float32)
                vec=target-background
                alpha=np.sum((region-background)*vec,axis=2)/np.dot(vec,vec)
                residual=np.sqrt(np.mean((region-(background+alpha[...,None]*vec))**2,axis=2))
                alpha=np.where((residual<25)&(alpha>.06),np.clip(alpha,0,1),0)
                color_class=config.get('colorClass')
                if color_class:
                    # Reject near-gray text and compression noise that project
                    # onto a color vector but are not the controlled marker.
                    red,green,blue=region[...,0],region[...,1],region[...,2]
                    if color_class=='magenta':hue=(red-green>12)&(blue-green>12)
                    elif color_class=='green':hue=(green-red>12)&(green-blue>12)
                    elif color_class=='blue':hue=(blue-red>18)&(blue-green>8)
                    elif color_class=='white':hue=(red>247)&(green>247)&(blue>247)
                    elif color_class=='red':hue=(red-green>24)&(red-blue>24)
                    elif color_class=='dark':hue=(red<100)&(green<100)&(blue<100)
                    else:raise ValueError(f'Unknown marker color class {color_class}')
                    alpha=np.where(hue,alpha,0)
                    count,labels,stats,_=cv2.connectedComponentsWithStats((alpha>.12).astype(np.uint8),connectivity=8)
                    if count>1:
                        maximum=config.get(side+'ComponentMaxPx')
                        minimum=config.get(side+'ComponentMinPx',1)
                        eligible=[i for i in range(1,count) if minimum<=stats[i,cv2.CC_STAT_WIDTH] and minimum<=stats[i,cv2.CC_STAT_HEIGHT]
                            and (maximum is None or max(stats[i,cv2.CC_STAT_WIDTH],stats[i,cv2.CC_STAT_HEIGHT])<=maximum)]
                        if eligible:
                            largest=max(eligible,key=lambda i:stats[i,cv2.CC_STAT_AREA])
                            alpha=np.where(labels==largest,alpha,0)
                        else:alpha=np.zeros_like(alpha)
                    else:alpha=np.zeros_like(alpha)
                # Bright modal surface is distinguishable only while the actual
                # independent blank backdrop has darkened. Otherwise the
                # white page itself would be misidentified as the panel.
                gate=config.get(side+"BackdropGate")
                if gate:
                    gx,gy,gw,gh=gate["roi"]
                    patch=frame[round(gy*h):round((gy+gh)*h),round(gx*w):round((gx+gw)*w)]
                    closed=np.asarray(gate["closedRGB"],np.float32)
                    if not patch.size:raise ValueError("Empty actual modal backdrop gate ROI")
                    visible=float(np.median(patch))/max(1.,float(np.median(closed)))
                    drop=1.-visible
                    row["independentBackdropDarkening"]=drop
                    if drop<gate["minimumDarkening"]:
                        alpha=np.zeros_like(alpha)
                ys,xs=np.nonzero(alpha>.12)
                row.update(markerCoverage=float((alpha>.12).mean()),markerMass=float(alpha.mean()),
                           opacityProxy=float(np.quantile(alpha[alpha>.12],.9)) if len(xs) else None,
                           centerX=float(xs.mean()/region.shape[1]) if len(xs) else None,
                           centerY=float(ys.mean()/region.shape[0]) if len(xs) else None,
                           width=float((xs.max()-xs.min()+1)/region.shape[1]) if len(xs) else None,
                           height=float((ys.max()-ys.min()+1)/region.shape[0]) if len(xs) else None)
            if config.get('trackingTemplate'):
                tx=ty=confidence=None
                if tracker is not None:
                    region_gray=cv2.cvtColor(region.astype(np.uint8),cv2.COLOR_RGB2GRAY)
                    response=cv2.matchTemplate(region_gray,tracker,cv2.TM_CCOEFF_NORMED)
                    _,confidence,_,loc=cv2.minMaxLoc(response)
                    # The template is actual native before-screenshot glyph
                    # ink; uncertain/occluded matches are explicitly unknown.
                    if confidence>=.75:
                        tx=(loc[0]+tracker.shape[1]/2)/region.shape[1]
                        ty=(loc[1]+tracker.shape[0]/2)/region.shape[0]
                row.update(trackedCenterX=tx,trackedCenterY=ty,trackerConfidence=confidence)
            if config.get('rotationTemplate'):
                angle=confidence=None
                if templates:
                    ink=np.clip((255-region.mean(axis=2))/255,0,1)
                    errs=[float(np.mean((ink-template)**2)) for _,template in templates]
                    idx=int(np.argmin(errs))
                    confidence=errs[idx]
                    # Report unknown if shape moved/clipped or font contamination
                    # dominates the fit; degrees are image CCW, 5-degree grid.
                    if confidence<.02: angle=templates[idx][0]
                row.update(rotationDegreesCCW=angle,rotationTemplateMse=confidence)
            rows.append(row)
        result[name]=rows
    return result

def onset(rows):
    # Fixed threshold and sustained 2-frame change, never optimizing timing
    # for lowest error. No fabricated onset if capture did not change.
    for i in range(1,len(rows)-1):
        if all(r['meanDelta']>.003 and r['changedArea']>.002 for r in rows[i:i+2]):
            return rows[i]['tMs']
    return None

def settle_proxy(rows, start):
    if start is None or len(rows)<4:return None
    final=float(np.median([r['meanDelta'] for r in rows[-3:]]))
    peak=max(r['meanDelta'] for r in rows)
    tol=max(.003,peak*.05)
    # First time after onset whose remaining baseline-change signal stays
    # within 5% of peak from settled final signal. Scalar proxy only.
    for i,row in enumerate(rows):
        if row['tMs'] >= start and all(abs(v['meanDelta']-final)<=tol for v in rows[i:]):
            return row['tMs']-start
    return None

def sample_stats(pts):
    gap=np.diff(pts)*1000
    return {'decodedFrames':len(pts),'durationMs':float(pts[-1]*1000),
            'medianInterFrameMs':float(np.median(gap)) if len(gap) else None,
            'maxGapMs':float(np.max(gap)) if len(gap) else None,
            'frameGapsOver1_5xMedian':int((gap>np.median(gap)*1.5).sum()) if len(gap) else 0}

def main():
    p=argparse.ArgumentParser()
    p.add_argument('--reference',required=True)
    p.add_argument('--candidate')
    p.add_argument('--regions',required=True)
    p.add_argument('--out',required=True)
    a=p.parse_args(); out=pathlib.Path(a.out); out.mkdir(parents=True,exist_ok=True)
    config=json.loads(pathlib.Path(a.regions).read_text())
    rm,rt,rf=load_clip(a.reference); rr=process(rt,rf,config['features'],'reference')
    report={'status':'REFERENCE_ONLY','reference':sample_stats(rt),'referenceMetadata':rm,'features':{}}
    for name,rows in rr.items():
        report['features'][name]={'referenceOnsetMs':onset(rows),'referenceSettleProxyMs':settle_proxy(rows,onset(rows))}
        with (out/f'reference-{name}.csv').open('w') as f:
            writer=csv.DictWriter(f,fieldnames=rows[0]); writer.writeheader(); writer.writerows(rows)
    if a.candidate:
        cm,ct,cf=load_clip(a.candidate)
        mismatch=[k for k in FIELDS if rm.get(k)!=cm.get(k) or k not in rm or k not in cm]
        report.update(candidate=sample_stats(ct),candidateMetadata=cm,metadataMismatch=mismatch)
        if mismatch:
            report['status']='UNMATCHED_NOT_SCORED'
        else:
            cr=process(ct,cf,config['features'],'candidate')
            report['status']='FRAME_COMPARISON_COMPLETE_NOT_PARITY_CERTIFIED'
            # Every decoded frame is retained; comparisons use timestamps
            # with nearest frame, not a time stretched or retimed animation.
            for name,rrows in rr.items():
                crows=cr[name]; ro=onset(rrows); co=onset(crows)
                d=report['features'][name];d['candidateOnsetMs']=co
                with (out/f'candidate-{name}.csv').open('w') as f:
                    writer=csv.DictWriter(f,fieldnames=crows[0]);writer.writeheader();writer.writerows(crows)
                if ro is None or co is None:
                    d['comparison']='NO_MEASURABLE_ONSET';continue
                d['captureOnsetOffsetMs']=co-ro
                d['candidateSettleProxyMs']=settle_proxy(crows,co)
                rs,cs=d['referenceSettleProxyMs'],d['candidateSettleProxyMs']
                d['settleProxyDifferenceMs']=abs(rs-cs) if rs is not None and cs is not None else None
                d['settleProxyToleranceMs']=50
                d['settleProxyWithinTolerance']=d['settleProxyDifferenceMs']<=50 if d['settleProxyDifferenceMs'] is not None else None
                metrics=[k for k in rrows[0] if k!='tMs']
                err={k:[] for k in metrics}; table=[]
                ctimes=np.asarray([r['tMs']-co for r in crows])
                for r in rrows:
                    tm=r['tMs']-ro
                    if tm<ctimes[0] or tm>ctimes[-1]:continue
                    i=int(np.abs(ctimes-tm).argmin());c=crows[i]
                    row={'referenceRelativeMs':tm,'candidateRelativeMs':float(ctimes[i]),
                         'timeGapMs':abs(float(ctimes[i])-tm)}
                    for k in metrics:
                        v=None if r.get(k) is None or c.get(k) is None else abs(r[k]-c[k])
                        if v is not None and k=='rotationDegreesCCW': v=min(v,360-v)
                        row[k+'AbsError']=v
                        if v is not None:err[k].append(v)
                    table.append(row)
                if table:
                    with (out/f'comparison-{name}.csv').open('w') as f:
                        writer=csv.DictWriter(f,fieldnames=table[0]);writer.writeheader();writer.writerows(table)
                d['pairedReferenceFrames']=len(table)
                d['errors']={k:{'mae':float(np.mean(v)),'max':float(max(v)),'n':len(v)} for k,v in err.items() if v}
                # Engineering targets, not pixels or a whole-component score.
                for k,e in d['errors'].items():
                    tolerance=10 if k=='rotationDegreesCCW' else .10 if k=='opacityProxy' else .05
                    e['maeTolerance']=tolerance
                    e['withinMaeTolerance']=e['mae']<=tolerance
                d['endpoints']={k:{'referenceStart':rrows[0].get(k),'candidateStart':crows[0].get(k),
                                   'referenceEnd':rrows[-1].get(k),'candidateEnd':crows[-1].get(k)} for k in metrics}
    (out/'report.json').write_text(json.dumps(report,indent=2))
    print(json.dumps(report,indent=2))
if __name__=='__main__':main()
