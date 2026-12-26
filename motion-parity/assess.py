"""Assess real native recordings without retiming or hiding sparse samples.

This assessment is evidence, not a whole-component parity certification.
Compare independently recorded responses using the earliest observable change
as a shared timeline origin. Keep every source frame's original PTS. Pair only
distinct real frames sufficiently close in time; never synthesize missing frames.
"""
import argparse
import csv
import hashlib
import json
import pathlib
import re

import numpy as np
import cv2
from compare import FIELDS, load_clip, onset, process, sample_stats, settle_proxy

P=pathlib.Path
MAX_PAIR_GAP_MS=25.0
MAX_ACTIVE_GAP_MS=40.0
MIN_ACTIVE_PAIRS=8
MIN_COVERAGE=.75
GEOMETRY_TOLERANCE=4.0

def write_csv(path, rows):
    if not rows:return
    with path.open("w") as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)

def density(m):
    d=m.get("density")
    if isinstance(d,(int,float)) and d>0:return float(d)
    match=re.search(r"(?:Physical|Override) density:\s*(\d+)",str(d))
    if not match:return None
    # Physical-density metadata remains native; scale only when the real
    # Android encoder produced a declared smaller raster.
    return float(match.group(1))/160*float(m.get("encodedDensityScale",1))

def geometry(m):
    d=density(m)
    if d is None:return None
    x1,y1,x2,y2=m["gestureBoundsPx"]
    return {"left":x1/d,"top":y1/d,"width":(x2-x1)/d,"height":(y2-y1)/d,
            "screenWidth":m["widthPx"]/d,"screenHeight":m["heightPx"]/d}

def gesture_travel(m):
    """Observed native input displacement only, not inferred from final state."""
    a,b=m.get("gestureStartPx"),m.get("gestureEndPx")
    d=density(m)
    if a is None or b is None:
        a,b=m.get("gestureStartNativePx"),m.get("gestureEndNativePx")
        d=m.get("nativeDensity")
        if not isinstance(d,(float,int)):
            parsed=re.search(r"(?:Physical|Override) density:\s*(\d+)",str(m.get("nativeDensityInfo",m.get("density",""))))
            d=float(parsed.group(1))/160 if parsed else None
    if not isinstance(d,(int,float)) or d<=0 or not a or not b or len(a)!=2 or len(b)!=2:return None
    return {"startXDp":a[0]/d,"startYDp":a[1]/d,"endXDp":b[0]/d,"endYDp":b[1]/d,
            "deltaXDp":(b[0]-a[0])/d,"deltaYDp":(b[1]-a[1])/d}

def logical_markers(rows,meta,roi):
    d=density(meta)
    if not d:return
    x,y,w,h=roi
    sx=meta["widthPx"]/d;sy=meta["heightPx"]/d
    for row in rows:
        if "trackedCenterX" in row:
            row["logicalTrackedCenterX"]=None if row["trackedCenterX"] is None else (x+row["trackedCenterX"]*w)*sx
            row["logicalTrackedCenterY"]=None if row["trackedCenterY"] is None else (y+row["trackedCenterY"]*h)*sy
        if "markerMass" not in row:continue
        row["logicalPaintedMarkerArea"]=row["markerMass"]*w*h*sx*sy
        for key,value in (("logicalMarkerWidth",None if row["width"] is None else row["width"]*w*sx),
                          ("logicalMarkerHeight",None if row["height"] is None else row["height"]*h*sy),
                          ("logicalMarkerCenterX",None if row["centerX"] is None else (x+row["centerX"]*w)*sx),
                          ("logicalMarkerCenterY",None if row["centerY"] is None else (y+row["centerY"]*h)*sy)):
            row[key]=value

def cadence_evidence(meta,pts,frames,regions,side):
    b=meta.get("cadenceWitnessBoundsPx") or meta.get("cadenceMarkerBoundsPx") or meta.get("cadenceWitnessNominalBoundsPx")
    if not meta.get("captureCadenceMarker") and not b:return None
    if not b or len(b)!=4:return {"status":"WITNESS_BOUNDS_UNAVAILABLE"}
    x1,y1,x2,y2=map(int,b)
    h,w=frames[0].shape[:2]
    if not (0<=x1<x2<=w and 0<=y1<y2<=h):return {"status":"WITNESS_BOUNDS_INVALID"}
    for name,cfg in regions.items():
        x,y,rw,rh=cfg[side]
        if x1<(x+rw)*w and x2>x*w and y1<(y+rh)*h and y2>y*h:
            raise ValueError(f"Cadence witness overlaps measured ROI {name}")
    rows=[]
    for i,(t,frame) in enumerate(zip(pts,frames)):
        q=frame[y1:y2,x1:x2]
        hh,ww=q.shape[:2]
        values=[]
        for yy,xx in ((0,0),(0,1),(1,0),(1,1)):
            cell=q[round((yy*.5+.12)*hh):round((yy*.5+.38)*hh),round((xx*.5+.12)*ww):round((xx*.5+.38)*ww)]
            values.append(float(cell.mean()/255) if cell.size else .5)
        confident=all(v<.25 or v>.75 for v in values)
        phase=sum((1<<bit) for bit,v in enumerate(values) if v<.25) if confident else None
        rows.append({"frame":i,"tMs":float(t*1000),"phase":phase,"cellLuminance":values})
    valid=[x for x in rows if x["phase"] is not None]
    steps=[(b["phase"]-a["phase"])%16 for a,b in zip(valid,valid[1:])]
    return {"status":"OBSERVED_WITNESS_PHASES" if len(set(x["phase"] for x in valid))>1 else "WITNESS_NOT_RELIABLY_OBSERVED",
            "rows":rows,"validSamples":len(valid),"distinctPhases":len(set(x["phase"] for x in valid)),
            "singleTickTransitions":steps.count(1),"repeatPhaseTransitions":steps.count(0),
            "multiTickModuloTransitions":sum(x>1 for x in steps),
            "note":"Modulo16 witness can expose skipped cycles only as lower bounds; repeating phase does not prove identical refresh. External capture load may affect cadence. Excluded from every component feature."}

def timeline(features):
    starts={k:onset(rows) for k,rows in features.items()}
    seen=[s for s in starts.values() if s is not None]
    if not seen:return None
    t0=min(seen)
    ends={k:(starts[k]+settle_proxy(rows,starts[k])
             if starts[k] is not None and settle_proxy(rows,starts[k]) is not None else None)
          for k,rows in features.items()}
    valid=[v for v in ends.values() if v is not None]
    return {"globalOnsetMs":t0,"globalSettledMs":max(valid) if valid else None,
            "featureOnsetsMs":starts,"featureSettledMs":ends,
            "unsettled": [k for k in starts if starts[k] is not None and ends[k] is None]}

def state_evidence(rows, feature, transition):
    # Visual endpoint evidence derived from actual marker pixels, not a
    # fabricated state bit. Compression/projection can affect this proxy.
    if feature not in ("content","checkbox","cardSelectionOutline"):return None
    f=rows[0].get("markerMass");l=rows[-1].get("markerMass")
    if f is None or l is None:return None
    positive=transition in ("expand","select")
    delta=l-f
    return {"markerMassStart":f,"markerMassEnd":l,"markerMassDelta":delta,
            "logicalMarkerAreaStart":rows[0].get("logicalPaintedMarkerArea"),
            "logicalMarkerAreaEnd":rows[-1].get("logicalPaintedMarkerArea"),
            "expectedDirection":"increase" if positive else "decrease",
            "observedExpectedDirection":(delta>.001 if positive else delta<-.001)}

def active_frame_quality(rows, t0, t_end):
    alltimes=np.array([r["tMs"]-t0 for r in rows],dtype=float)
    active=alltimes[(alltimes>=0)&(alltimes<=t_end)]
    # Include interval boundaries. Long gaps are observable absences of
    # samples, not a claim that the native display itself dropped frames.
    sampled=np.r_[0.,active,t_end]
    gaps=np.diff(sampled)
    return {"count":int(len(active)),"activeWindowMs":float(t_end),
            "maxActiveSampleGapMs":float(np.max(gaps)) if len(gaps) else None,
            "medianActiveSampleGapMs":float(np.median(np.diff(active))) if len(active)>1 else None}

def pair_real_frames(rr,cr,rt0,ct0,t_end):
    R=[(i,r,r["tMs"]-rt0) for i,r in enumerate(rr) if 0<=r["tMs"]-rt0<=t_end]
    C=[(i,r,r["tMs"]-ct0) for i,r in enumerate(cr) if 0<=r["tMs"]-ct0<=t_end]
    # Time-ordered monotonic matching: candidate must be unique and preserve
    # presentation order. No interpolation, no time stretching.
    pairs=[]
    j=0
    for ri,r,t in R:
        while j<len(C) and C[j][2]<t-MAX_PAIR_GAP_MS:j+=1
        choices=[]
        k=j
        while k<len(C) and C[k][2]<=t+MAX_PAIR_GAP_MS:
            choices.append((abs(C[k][2]-t),k));k+=1
        if not choices:continue
        _,k=min(choices)
        ci,c,u=C[k]
        j=k+1
        pairs.append((ri,r,t,ci,c,u))
    return R,C,pairs

def errors(rr,cr,pairs):
    metrics=[k for k in rr[0] if k!="tMs"]
    table=[];acc={k:[] for k in metrics}
    for ri,r,t,ci,c,u in pairs:
        row={"referenceFrame":ri,"candidateFrame":ci,
             "referencePTSRelativeMs":t,"candidatePTSRelativeMs":u,
             "gapMs":abs(t-u)}
        for k in metrics:
            d=None if r.get(k) is None or c.get(k) is None else abs(r[k]-c[k])
            if d is not None and k=="rotationDegreesCCW":d=min(d,360-d)
            row[k+"AbsError"]=d
            if d is not None:acc[k].append(d)
        table.append(row)
    result={}
    for key,vals in acc.items():
        if not vals:continue
        # Engineering target only; no aggregate pixel-equivalence claim.
        tol=10.0 if key=="rotationDegreesCCW" else .1 if key=="opacityProxy" else .05
        if key.startswith("logicalMarker") or key.startswith("logicalTracked"):tol=2.0
        if key=="logicalPaintedMarkerArea":
            tol=max(4.,.1*max(r.get(key,0) or 0 for r in rr))
        result[key]={"n":len(vals),"mae":float(np.mean(vals)),"max":float(max(vals)),
                     "tolerance":tol,"withinTolerance":float(np.mean(vals))<=tol}
    return table,result

def clock_context(meta,rows):
    clock=meta.get("nativeFrameClock") or {}
    if clock.get("status")!="VERIFIED_NATIVE_ABSOLUTE_FRAME_CLOCK":return {"status":"NO_VERIFIED_NATIVE_FRAME_CLOCK"}
    keys=("gestureDownElapsedNs","gestureDownDeliveryEndElapsedNs","gestureUpElapsedNs","gestureUpDeliveryEndElapsedNs")
    if any(k not in meta for k in keys):return {"status":"NO_ACTUAL_SDK_GESTURE_CLOCK","frameCount":clock.get("nativeFrameCount")}
    down,de,up,ue=(int(meta[k]) for k in keys)
    ns=clock.get("uniqueFrameElapsedNs",[])
    if len(ns)!=len(rows) or any(b<=a for a,b in zip(ns,ns[1:])) or not (down<=de<=up<=ue):
        return {"status":"INVALID_NATIVE_CLOCK_OR_INPUT_INTERVAL"}
    intervals=[[(n-de)/1e6,(n-down)/1e6] for n in ns]
    return {"status":"VERIFIED_NATIVE_FRAME_AND_SDK_INPUT_CLOCK","nativeFrameCount":len(ns),
            "relativePtsAgreementMaxNs":clock.get("relativePtsAgreementMaxNs"),
            "downSdkCallReturnIntervalMs":(de-down)/1e6,"upSdkCallReturnIntervalMs":(ue-up)/1e6,
            "nativeInputClockNote":meta.get("nativeInputClockNote"),"nativeInputDispatchMode":meta.get("nativeInputDispatchMode"),
            "actualGestureInvocationDurationMs":(up-down)/1e6,"absoluteFrameElapsedNs":ns,
            "frameRelativeToDownInvocationMs":[v[1] for v in intervals],
            "relativeToDownDeliveryIntervalMs":intervals,
            "bracketsActualInput":bool(ns[0]<down and ns[-1]>ue)}

def direct_clock_compare(rm,cm,rr,cr,out):
    # Distinct actual native clock timeline. Never infer physical input time
    # from host process start or assume frame zero is gesture zero.
    key=next(iter(rr))
    r,c=clock_context(rm,rr[key]),clock_context(cm,cr[key])
    result={"status":"NO_MATCHED_NATIVE_SDK_CLOCK_ALIGNMENT","reference":r,"candidate":c,
       "method":"Original embedded native elapsed frame clocks relative to actual SDK DOWN injection; delivery interval propagated; no host-origin approximation."}
    if r["status"]!="VERIFIED_NATIVE_FRAME_AND_SDK_INPUT_CLOCK" or c["status"]!="VERIFIED_NATIVE_FRAME_AND_SDK_INPUT_CLOCK":return result
    if rm.get("gestureInputMethod")!=cm.get("gestureInputMethod") or rm.get("nativeInputDispatchMode")!=cm.get("nativeInputDispatchMode") or rm.get("nativeDragFinalDwellMs")!=cm.get("nativeDragFinalDwellMs"):
        result["status"]="ACTUAL_GESTURE_INPUT_METHOD_MISMATCH";return result
    if abs(r["actualGestureInvocationDurationMs"]-c["actualGestureInvocationDurationMs"])>35:
        result["status"]="ACTUAL_NATIVE_INPUT_DURATION_MISMATCH";return result
    if not (r["bracketsActualInput"] and c["bracketsActualInput"]):
        result["status"]="REAL_CAPTURE_DOES_NOT_BRACKET_ACTUAL_INPUT";return result
    end=max(r["actualGestureInvocationDurationMs"],c["actualGestureInvocationDurationMs"])+400
    R=[(i,a) for i,a in enumerate(r["relativeToDownDeliveryIntervalMs"]) if a[1]>=0 and a[0]<=end]
    C=[(i,a) for i,a in enumerate(c["relativeToDownDeliveryIntervalMs"]) if a[1]>=0 and a[0]<=end]
    pairs=[];j=0
    for ri,rt in R:
        while j<len(C) and C[j][1][1]<rt[0]-MAX_PAIR_GAP_MS:j+=1
        choices=[]
        for k in range(j,len(C)):
            ci,ct=C[k]
            if ct[0]>rt[1]+MAX_PAIR_GAP_MS:break
            worst=max(abs(rt[0]-ct[1]),abs(rt[1]-ct[0]))
            if worst<=MAX_PAIR_GAP_MS:choices.append((worst,abs(rt[1]-ct[1]),k))
        if not choices:continue
        worst,_,k=min(choices);ci,ct=C[k];j=k+1
        pairs.append((ri,ci,worst))
    coverage=len(pairs)/max(1,len(R),len(C))
    def max_gap(rows):
        times=sorted(max(0,min(end,a[1])) for _,a in rows)
        return float(max(np.diff([0.]+times+[end])))
    gap_r,gap_c=max_gap(R),max_gap(C)
    reliable=len(pairs)>=MIN_ACTIVE_PAIRS and coverage>=MIN_COVERAGE and max(gap_r,gap_c)<=MAX_ACTIVE_GAP_MS
    result.update(status="DIRECT_NATIVE_CLOCK_METRICS_ONLY_NOT_PARITY_CERTIFIED" if reliable else "DIRECT_NATIVE_CLOCK_SPARSE_NO_PARITY_SCORE",
        uniquePairs=len(pairs),referenceActiveFrames=len(R),candidateActiveFrames=len(C),minimumCoverage=coverage,
        referenceMaxActiveGapMs=gap_r,candidateMaxActiveGapMs=gap_c,
        worstAllowedTimeSeparationMs=MAX_PAIR_GAP_MS,features={})
    for k,rows in rr.items():
        candidate=cr[k]
        detail=[(ri,rows[ri],r["frameRelativeToDownInvocationMs"][ri],ci,candidate[ci],c["frameRelativeToDownInvocationMs"][ci]) for ri,ci,_ in pairs]
        table,metrics=errors(rows,candidate,detail)
        for row,(ri,ci,worst) in zip(table,pairs):
            row["referenceFrameRelativeToSdkDownMs"]=row.pop("referencePTSRelativeMs")
            row["candidateFrameRelativeToSdkDownMs"]=row.pop("candidatePTSRelativeMs")
            row["referenceFrameElapsedNs"]=r["absoluteFrameElapsedNs"][ri]
            row["candidateFrameElapsedNs"]=c["absoluteFrameElapsedNs"][ci]
            row["worstTimeSeparationWithDeliveryBoundsMs"]=worst
        if not reliable:
            for metric in metrics.values():metric.pop("withinTolerance",None)
        write_csv(out/f"native-clock-paired-{k}.csv",table)
        result["features"][k]={"metrics":metrics}
    return result

def tracking_before_frame(path,meta):
    if not meta.get("before"):return None
    p=P(path).parent/meta["before"]
    raw=p.read_bytes()
    if hashlib.sha256(raw).hexdigest()!=meta.get("beforeSha256"):raise ValueError("Actual tracker baseline screenshot hash mismatch")
    img=cv2.imdecode(np.frombuffer(raw,np.uint8),cv2.IMREAD_COLOR)
    if img is None or img.shape[:2]!=(meta["heightPx"],meta["widthPx"]):return None
    return cv2.cvtColor(img,cv2.COLOR_BGR2RGB)

def write_actual_pair_sheet(path,feature,config,rf,cf,pairs):
    """Static review sheet of a deterministic subset of real paired frames.

    No synthetic/held/interpolated temporal samples. Each crop comes directly
    from the already-decoded unique original PTS frame arrays. Same display
    scale on both sides preserves visual size differences within feature ROIs.
    """
    if not pairs:return None
    def crop(frame,roi):
        h,w=frame.shape[:2];x,y,rw,rh=roi
        return frame[round(y*h):round((y+rh)*h),round(x*w):round((x+rw)*w)]
    indices=sorted({round(i*(len(pairs)-1)/max(1,min(6,len(pairs))-1)) for i in range(min(6,len(pairs)))})
    examples=[]
    for idx in indices:
        ri,r,t,ci,c,u=pairs[idx]
        examples.append((crop(rf[ri],config['reference']),crop(cf[ci],config['candidate']),ri,r,ci,c,t,u))
    max_h=max(im.shape[0] for row in examples for im in row[:2])
    max_w=max(im.shape[1] for row in examples for im in row[:2])
    factor=min(4.0,480/max(1,max_w),300/max(1,max_h))
    cw=max(320,round(max_w*factor)+12);ch=round(max_h*factor)+44
    canvas=np.full((60+ch*len(examples),2*cw+16,3),247,np.uint8)
    def caption(text,x,y,size=.43,color=(20,20,20)):
        cv2.putText(canvas,text,(x,y),cv2.FONT_HERSHEY_SIMPLEX,size,color,1,cv2.LINE_AA)
    caption("ACTUAL ORIGINAL PTS FRAMES - STATIC REVIEW, NO SYNTHESIZED FRAMES",8,18,.45)
    caption(f"{feature}: showing {len(examples)}/{len(pairs)} unique native pairs; common display scale {factor:.2f}x",8,37,.43)
    caption("Source / candidate actual feature crops; timestamps are raw unique PTS",8,54,.40)
    for i,row in enumerate(examples):
        a,b,ri,r,ci,c,t,u=row;top=60+i*ch
        for side,im,idx,meta,relative,left in (("RN",a,ri,r,t,8),("Port",b,ci,c,u,cw+8)):
            hh,ww=im.shape[:2];new=(max(1,round(ww*factor)),max(1,round(hh*factor)))
            scaled=cv2.resize(im,new,interpolation=cv2.INTER_NEAREST if factor>=1 else cv2.INTER_AREA)
            caption(f"{side} unique {idx}: raw {meta['tMs']:.1f} ms",left,top+16)
            caption(f"response-relative {relative:.1f} ms; pair gap {abs(t-u):.1f} ms",left,top+32,.40)
            y=top+36;x=left+(cw-scaled.shape[1])//2
            canvas[y:y+scaled.shape[0],x:x+scaled.shape[1]]=scaled
    if not cv2.imwrite(str(path),cv2.cvtColor(canvas,cv2.COLOR_RGB2BGR)):raise ValueError("Actual native static pair sheet write failed")
    return {"file":path.name,"sha256":hashlib.sha256(path.read_bytes()).hexdigest(),"displayedUniquePairs":len(examples),"allUniquePairs":len(pairs),
            "method":"Actual decoded original native frame crops, same visualization scale, deterministic sample subset, not an animation or retimed clip."}

def write_actual_endpoint_sheet(path,rm,cm,rpath,cpath,regions):
    """Actual paired native screenshot endpoints, separate from raw movie PTS."""
    images=[];hashes={}
    for side,meta,manifest in (("RN",rm,rpath),("Port",cm,cpath)):
        for state in ("before","after"):
            filename=meta.get(state);expected=meta.get(state+"Sha256")
            if not isinstance(filename,str) or not expected:return {"status":"ACTUAL_NATIVE_SCREENSHOT_PAIR_UNAVAILABLE"}
            data=(P(manifest).parent/filename).read_bytes()
            if hashlib.sha256(data).hexdigest()!=expected:raise ValueError("Actual endpoint screenshot digest mismatch")
            image=cv2.imdecode(np.frombuffer(data,np.uint8),cv2.IMREAD_COLOR)
            if image is None:raise ValueError("Actual endpoint screenshot decode failed")
            images.append(image);hashes[side+state]=expected
    if len({im.shape for im in images})!=1:return {"status":"ACTUAL_NATIVE_ENDPOINT_RASTER_MISMATCH_NO_STATIC_SHEET"}
    h,w=images[0].shape[:2]
    # Same viewport crop across both frameworks and both observed states, so
    # their actual layout offsets remain visible; no per-side registration.
    bounds=[entry[k] for entry in regions.values() for k in ("reference","candidate")]
    x1=max(0,round(min(x[0] for x in bounds)*w));y1=max(0,round(min(x[1] for x in bounds)*h))
    x2=min(w,round(max(x[0]+x[2] for x in bounds)*w));y2=min(h,round(max(x[1]+x[3] for x in bounds)*h))
    if x2<=x1 or y2<=y1:return {"status":"ACTUAL_NATIVE_ENDPOINT_CROP_EMPTY"}
    factor=min(3.,520/(x2-x1),440/(y2-y1));nw=max(1,round((x2-x1)*factor));nh=max(1,round((y2-y1)*factor))
    cw=max(300,nw+14);ch=nh+35;canvas=np.full((55+2*ch,2*cw+16,3),247,np.uint8)
    def caption(text,x,y,size=.44):
        cv2.putText(canvas,text,(x,y),cv2.FONT_HERSHEY_SIMPLEX,size,(24,24,24),1,cv2.LINE_AA)
    caption("ACTUAL NATIVE SCREENSHOTS - STATIC ENDPOINTS, NO MOVIE PTS",8,18,.46)
    caption(f"Same viewport crop [{x1},{y1},{x2},{y2}], common display scale {factor:.2f}x",8,38,.42)
    for index,img in enumerate(images):
        side=index//2;state=index%2;left=8+side*cw;top=55+state*ch
        name=("RN source" if side==0 else "Native port")+(" actual before" if state==0 else " actual after")
        caption(name,left,top+17)
        crop=cv2.resize(img[y1:y2,x1:x2],(nw,nh),interpolation=cv2.INTER_NEAREST if factor>=1 else cv2.INTER_AREA)
        xx=left+(cw-nw)//2;yy=top+24;canvas[yy:yy+nh,xx:xx+nw]=crop
    if not cv2.imwrite(str(path),canvas):raise ValueError("Actual endpoint static review write failed")
    return {"status":"ACTUAL_NATIVE_ENDPOINTS_VISUAL_REVIEW","file":path.name,"sha256":hashlib.sha256(path.read_bytes()).hexdigest(),"imageHashes":hashes,
            "viewportCropPx":[x1,y1,x2,y2],"commonDisplayScale":factor,
            "method":"Original paired native screenshot crops (same viewport and scale), no movie PTS, no generated or inferred state."}

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--reference",required=True);p.add_argument("--candidate",required=True)
    p.add_argument("--regions",required=True);p.add_argument("--out",required=True)
    a=p.parse_args();out=P(a.out);out.mkdir(parents=True,exist_ok=True)
    config=json.loads(P(a.regions).read_text())
    rm,rt,rf=load_clip(a.reference)
    cm,ct,cf=load_clip(a.candidate)
    report={"status":"UNMATCHED_NOT_SCORED","referenceMetadata":rm,"candidateMetadata":cm,
            "referenceSampleStats":sample_stats(rt),"candidateSampleStats":sample_stats(ct),
            "metadataMismatch":[k for k in FIELDS if k not in rm or k not in cm or rm[k]!=cm[k]]+
                (["encodedRasterProfile"] if (rm["widthPx"],rm["heightPx"])!=(cm["widthPx"],cm["heightPx"]) else []),
            "method":"One motion-response timeline per clip; unique native PTS pairs no more than 25 ms apart. Visual marker/opacity metrics are proxies.",
            "limits":"A coded stream cannot establish every display refresh or exact gesture latency. No time rescaling or interpolated frames.",
            "features":{}, "calibrationNotes":config.get("calibrationNotes"),
            "referenceOnlyRegions":config.get("referenceOnlyRegions",[]),"candidateOnlyRegions":config.get("candidateOnlyRegions",[])}
    if rm.get("fixture")=="motion-reference-v1-cadence" and not (rm.get("captureCadenceMarker") and cm.get("captureCadenceMarker")):
        report["metadataMismatch"].append("captureCadenceMarker")
    if rm.get("fixture") in ("motion-reference-v2","beui-motion-reference-v1","motion-popup-source-v1","beui-gesture-reference-v1","beui-action-source-v1","motion-toast-source-v1","beui-control-source-v1"):
        for key in ("assertedBefore","assertedAfter"):
            if key not in rm or key not in cm or rm[key]!=cm[key]:
                report["metadataMismatch"].append(key)
    if rm.get("fixture")=="motion-reference-v2":
        for key in ("gestureInitialPressMs","gestureFinalHoldMs"):
            if int(rm.get(key) or 0)!=int(cm.get(key) or 0):report["metadataMismatch"].append(key)
    if rm.get("fixture") in ("beui-action-source-v1","motion-toast-source-v1","beui-control-source-v1"):
        if str(rm.get("sdk"))!=str(cm.get("sdk")) or not rm.get("sdk") or not cm.get("sdk"):report["metadataMismatch"].append("sdk")
    if rm.get("fixture")=="motion-toast-source-v1":
        for key in ("gestureTravelLogicalDp","placement","toastDurationMode","actualFrontBefore","actualFrontAfter"):
            if rm.get(key)!=cm.get(key):report["metadataMismatch"].append(key)
        if rm.get("transition")=="auto-dismiss" and not (rm.get("timedVisibleNativeLabelObserved") is True and cm.get("timedVisibleNativeLabelObserved") is True):
            report["metadataMismatch"].append("timedVisibleNativeLabelObserved")
    if rm.get("gesture") in ("drag","vertical-drag","right","left","down") and rm.get("fixture") in ("beui-gesture-reference-v1","beui-control-source-v1","motion-reference-v2","motion-popup-source-v1","motion-toast-source-v1"):
        rg,cg=gesture_travel(rm),gesture_travel(cm)
        report["gestureTravelLogical"]={"reference":rg,"candidate":cg,"toleranceDp":4.0}
        if rg is None or cg is None:report["metadataMismatch"].append("actualGestureTravelUnavailable")
        else:
            delta={k:abs(rg[k]-cg[k]) for k in ("deltaXDp","deltaYDp")}
            report["gestureTravelLogical"]["absoluteDeltaDifferenceDp"]=delta
            if any(x>4 for x in delta.values()):report["metadataMismatch"].append("actualGestureDisplacement")
    if rm.get("fixture")=="beui-gesture-reference-v1" and rm.get("componentId")=="motion-sortable-stack":
        ro=rm.get("actualFinalRowOrder");co=cm.get("actualFinalRowOrder") or cm.get("actualAfterOrder")
        if not ro or ro!=co:report["metadataMismatch"].append("actualFinalNativeRowOrder")
    report["actualEndpointReviewSheet"]=write_actual_endpoint_sheet(out/"actual-native-endpoints.png",rm,cm,a.reference,a.candidate,config["features"])
    if report["metadataMismatch"] and (rm["widthPx"],rm["heightPx"])==(cm["widthPx"],cm["heightPx"]):
        # Explicitly unmatched profile: record observed semantic endpoint
        # geometry only, never compute temporal pair/score.
        rg,cg=geometry(rm),geometry(cm)
        if rg and cg:report["unmatchedGestureGeometryLogical"]={"reference":rg,"candidate":cg}
    if not report["metadataMismatch"]:
        rg,cg=geometry(rm),geometry(cm)
        report["gestureGeometryLogical"]={"reference":rg,"candidate":cg}
        if rg and cg:
            ge={k:abs(rg[k]-cg[k]) for k in rg}
            report["gestureGeometryLogical"]["absDifference"]=ge
            report["gestureGeometryLogical"]["within4PointSizeTolerance"]=all(ge[k]<=GEOMETRY_TOLERANCE for k in ("width","height"))
        report["referenceCadenceWitness"]=cadence_evidence(rm,rt,rf,config["features"],"reference")
        report["candidateCadenceWitness"]=cadence_evidence(cm,ct,cf,config["features"],"candidate")
        has_tracker=any(f.get("trackingTemplate") for f in config["features"].values())
        rtrack=tracking_before_frame(a.reference,rm) if has_tracker else None
        ctrack=tracking_before_frame(a.candidate,cm) if has_tracker else None
        rr=process(rt,rf,config["features"],"reference",rtrack);cr=process(ct,cf,config["features"],"candidate",ctrack)
        # Retain already decoded frames only for bounded actual-pair still review sheets.
        for k,config_feature in config["features"].items():
            logical_markers(rr[k],rm,config_feature["reference"])
            logical_markers(cr[k],cm,config_feature["candidate"])
        report['nativeClockAlignment']=direct_clock_compare(rm,cm,rr,cr,out)
        rtime,ctime=timeline(rr),timeline(cr)
        report.update(referenceTimeline=rtime,candidateTimeline=ctime)
        for k in rr:
            write_csv(out/f"reference-{k}.csv",rr[k])
            write_csv(out/f"candidate-{k}.csv",cr[k])
            re=state_evidence(rr[k],k,rm["transition"]);ce=state_evidence(cr[k],k,rm["transition"])
            report["features"][k]={"referenceStateEvidence":re,"candidateStateEvidence":ce,
                "referenceMarkerGeometryLogical":{"start":{x:y for x,y in rr[k][0].items() if x.startswith("logical")},"end":{x:y for x,y in rr[k][-1].items() if x.startswith("logical")}},
                "candidateMarkerGeometryLogical":{"start":{x:y for x,y in cr[k][0].items() if x.startswith("logical")},"end":{x:y for x,y in cr[k][-1].items() if x.startswith("logical")}}}
        if rtime and ctime and rtime["globalSettledMs"] is not None and ctime["globalSettledMs"] is not None:
            rt0,ct0=rtime["globalOnsetMs"],ctime["globalOnsetMs"]
            rend=rtime["globalSettledMs"]-rt0;cend=ctime["globalSettledMs"]-ct0
            active=max(rend,cend)
            report["globalSettleDifferenceMs"]=abs(rend-cend)
            report["captureOnsetDifferenceMs"]=ct0-rt0
            report["status"]="MEASURED_PARTIAL_EVIDENCE_NOT_PARITY_CERTIFIED"
            for k in rr:
                row=report["features"][k]
                ro,co=rtime["featureOnsetsMs"][k],ctime["featureOnsetsMs"][k]
                row["onsetDelayAfterGlobalResponseMs"]={"reference":None if ro is None else ro-rt0,"candidate":None if co is None else co-ct0}
                rs,cs=rtime["featureSettledMs"][k],ctime["featureSettledMs"][k]
                row["settledDelayAfterGlobalResponseMs"]={"reference":None if rs is None else rs-rt0,"candidate":None if cs is None else cs-ct0}
                q1,q2=active_frame_quality(rr[k],rt0,active),active_frame_quality(cr[k],ct0,active)
                rows1,rows2,pairs=pair_real_frames(rr[k],cr[k],rt0,ct0,active)
                coverage=min(len(pairs)/max(1,len(rows1)),len(pairs)/max(1,len(rows2)))
                row.update(referenceActiveQuality=q1,candidateActiveQuality=q2,uniquePairedFrames=len(pairs),
                           minimumActiveCoverage=coverage)
                reliable=(len(pairs)>=MIN_ACTIVE_PAIRS and coverage>=MIN_COVERAGE and
                          all(q["maxActiveSampleGapMs"] is not None and q["maxActiveSampleGapMs"]<=MAX_ACTIVE_GAP_MS for q in (q1,q2)))
                state_ok=all(x is None or x["observedExpectedDirection"] for x in (row["referenceStateEvidence"],row["candidateStateEvidence"]))
                row["status"]="FEATURE_METRICS_AVAILABLE" if reliable and state_ok else "SPARSE_OR_UNVERIFIED_STATE_NO_PARITY_SCORE"
                table,measurement=errors(rr[k],cr[k],pairs)
                write_csv(out/f"native-paired-{k}.csv",table)
                row["actualPairReviewSheet"]=write_actual_pair_sheet(out/f"actual-pair-review-{k}.png",k,config["features"][k],rf,cf,pairs)
                # Retain measured differences even for sparse evidence but
                # suppress pass-like tolerances in that case.
                if not reliable or not state_ok:
                    for metric in measurement.values():metric.pop("withinTolerance",None)
                row["pairedSampleMetrics"]=measurement
        else:
            report["status"]="NO_RELIABLE_SUSTAINED_RESPONSE_OR_SETTLE"
        del rf,cf
    (out/"assessment.json").write_text(json.dumps(report,indent=2))
    print(json.dumps({"status":report["status"],"features":{k:{x:y for x,y in v.items() if x in ("status","uniquePairedFrames","minimumActiveCoverage")} for k,v in report["features"].items()}},indent=2))
if __name__=="__main__":main()
