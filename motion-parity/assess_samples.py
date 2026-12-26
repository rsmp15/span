"""Compare independently captured Android SDK screenshots, NOT recorded video.

Each PNG is an actual screenshot, with acquisition interval around the system
API. Preserve both endpoints. Pair only unique actual samples whose worst-case
time separation is <=25ms relative to the observed native DOWN timestamp.
No generated video, no synthetic PTS, no temporal interpolation or rescaling.
"""
import argparse,hashlib,json,pathlib
import cv2,numpy as np
from compare import FIELDS,process,onset,settle_proxy
from assess import logical_markers,geometry,write_csv,errors
P=pathlib.Path
MAX_WORST_GAP_MS=25.0
def load(path):
    p=P(path);m=json.loads(p.read_text());root=p.parent.resolve()
    if 'Actual UiAutomation.takeScreenshot PNG' not in m.get('captureMethod',''):
        raise ValueError('Not a declared native screenshot evidence sequence')
    down=int(m['gestureDownElapsedNs']);up=int(m['gestureUpElapsedNs'])
    if up<down:raise ValueError('Invalid actual native gesture timestamps')
    images=[];intervals=[];last_end=-1;last_index=-1
    for s in m['samples']:
        f=(root/s['file']).resolve()
        if root not in f.parents:raise ValueError('Screenshot escapes evidence root')
        raw=f.read_bytes()
        if hashlib.sha256(raw).hexdigest()!=s['sha256']:raise ValueError('Actual screenshot checksum mismatch')
        a,b=int(s['startElapsedNs']),int(s['endElapsedNs'])
        if a<last_end or b<a or s['sampleIndex']<=last_index:raise ValueError('Unordered actual screenshot intervals')
        last_end=b;last_index=s['sampleIndex']
        img=cv2.imdecode(np.frombuffer(raw,np.uint8),cv2.IMREAD_COLOR)
        if img is None or img.shape[:2]!=(m['heightPx'],m['widthPx']):
            raise ValueError('Actual screenshot dimensions mismatch')
        images.append(cv2.cvtColor(img,cv2.COLOR_BGR2RGB))
        intervals.append(((a-down)/1e6,(b-down)/1e6))
    if len(images)!=m['nativeSamplesSaved'] or not images:
        raise ValueError('Actual native screenshot count mismatch')
    if m['nativeSamplesAttempted']!=m['nativeSamplesSaved']+m['nativeSamplesDroppedByQueue']:
        raise ValueError('Native screenshot attempted/saved/dropped count mismatch')
    if not any(b<0 for a,b in intervals) or not any(a>(up-down)/1e6 for a,b in intervals):
        raise ValueError('Actual samples fail to bracket actual gesture')
    for side in ('before','after'):
        f=(root/m[side]).resolve()
        if root not in f.parents or hashlib.sha256(f.read_bytes()).hexdigest()!=m[side+'Sha256']:
            raise ValueError('Endpoint screenshot checksum mismatch')
    return m,intervals,images
def midpoint(interval):return (interval[0]+interval[1])/2.0
def stats(intervals):
    gaps=np.diff([midpoint(i) for i in intervals])
    widths=[b-a for a,b in intervals]
    return {'actualScreenshots':len(intervals),'firstIntervalMs':list(intervals[0]),'lastIntervalMs':list(intervals[-1]),
            'acquisitionMedianMs':float(np.median(widths)),'acquisitionMaxMs':max(widths),
            'midpointGapMedianMs':float(np.median(gaps)) if len(gaps) else None,
            'midpointGapMaxMs':float(max(gaps)) if len(gaps) else None}
def pair_intervals(R,C,end):
    # Full acquisition uncertainty, not nearest-neighbor frame fabrication.
    rlist=[(i,t) for i,t in enumerate(R) if t[1]>=0 and t[0]<=end]
    clist=[(i,t) for i,t in enumerate(C) if t[1]>=0 and t[0]<=end]
    pairs=[];j=0
    for ri,r in rlist:
        while j<len(clist) and clist[j][1][1]<r[0]-MAX_WORST_GAP_MS:j+=1
        choices=[]
        for k in range(j,len(clist)):
            ci,c=clist[k]
            if c[0]>r[1]+MAX_WORST_GAP_MS:break
            worst=max(abs(r[0]-c[1]),abs(r[1]-c[0]))
            if worst<=MAX_WORST_GAP_MS:choices.append((worst,abs(midpoint(r)-midpoint(c)),k))
        if not choices:continue
        worst,_,k=min(choices);ci,c=clist[k];j=k+1
        pairs.append((ri,ci,worst))
    return pairs,len(rlist),len(clist)
def feature_rows(m,intervals,images,regions,side):
    pts=np.asarray([midpoint(i)/1000.0 for i in intervals])
    out=process(pts,images,regions,side)
    for name,rows in out.items():
        logical_markers(rows,m,regions[name][side])
    return out
def interval_rows(rows,intervals):
    return [{**r,'sampleStartRelativeToDownMs':i[0],'sampleEndRelativeToDownMs':i[1]} for r,i in zip(rows,intervals)]
def main():
    p=argparse.ArgumentParser();p.add_argument('--reference',required=True);p.add_argument('--candidate')
    p.add_argument('--regions',required=True);p.add_argument('--out',required=True);a=p.parse_args()
    out=P(a.out);out.mkdir(parents=True,exist_ok=True)
    regions=json.loads(P(a.regions).read_text())['features']
    rm,rt,rf=load(a.reference);rr=feature_rows(rm,rt,rf,regions,'reference')
    report={'status':'REFERENCE_NATIVE_SCREENSHOT_SAMPLES_ONLY','referenceMetadata':rm,'referenceStats':stats(rt),
            'method':'Real screenshot acquisition intervals relative to actual native DOWN; strict worst-case <=25ms matching, no video/retiming.',
            'limits':'Acquisition intervals bound screenshot API call, not display refresh. Dropped writer samples are explicit. Not motion parity certification.',
            'referenceGestureGeometry':geometry(rm),'features':{}}
    for name,rows in rr.items():
        write_csv(out/('reference-'+name+'.csv'),interval_rows(rows,rt))
        t0=onset(rows);report['features'][name]={'referenceOnsetMidpointProxyMs':t0,'referenceSettleProxyMs':settle_proxy(rows,t0),
              'referenceFirst':rows[0],'referenceLast':rows[-1]}
    if a.candidate:
        cm,ct,cf=load(a.candidate)
        dif=[k for k in FIELDS if k not in rm or k not in cm or rm[k]!=cm[k]]
        if (rm['widthPx'],rm['heightPx'])!=(cm['widthPx'],cm['heightPx']):dif+=['actualScreenRaster']
        if abs(rm['gestureActualElapsedMs']-cm['gestureActualElapsedMs'])>35:dif+=['nativeGestureActualElapsedMs']
        report.update(candidateMetadata=cm,candidateStats=stats(ct),candidateGestureGeometry=geometry(cm),metadataMismatch=dif,
                      status='UNMATCHED_SCREENSHOT_SEQUENCE_NOT_SCORED' if dif else 'NATIVE_SCREENSHOT_PARTIAL_EVIDENCE_NOT_PARITY_CERTIFIED')
        if not dif:
            cr=feature_rows(cm,ct,cf,regions,'candidate')
            # Preserve DOWN-relative timing (including press/hold), compare
            # through the desired release + 400ms motion response period.
            end=max(rm['gestureActualElapsedMs'],cm['gestureActualElapsedMs'])+400
            pairs,nr,nc=pair_intervals(rt,ct,end)
            report.update(actualUniquePairs=len(pairs),referenceActiveSamples=nr,candidateActiveSamples=nc,
                          minimumCoverage=len(pairs)/max(1,nr,nc),worstAllowedSeparationMs=MAX_WORST_GAP_MS)
            for name,rrows in rr.items():
                crows=cr[name];write_csv(out/('candidate-'+name+'.csv'),interval_rows(crows,ct))
                c0=onset(crows);feature=report['features'][name]
                feature.update(candidateOnsetMidpointProxyMs=c0,candidateSettleProxyMs=settle_proxy(crows,c0),candidateFirst=crows[0],candidateLast=crows[-1])
                detail=[(ri,rrows[ri],midpoint(rt[ri]),ci,crows[ci],midpoint(ct[ci])) for ri,ci,_ in pairs]
                table,metrics=errors(rrows,crows,detail)
                for row,(ri,ci,worst) in zip(table,pairs):
                    # These are native screen read intervals, never video PTS.
                    row['referenceSampleMidpointMs']=row.pop('referencePTSRelativeMs')
                    row['candidateSampleMidpointMs']=row.pop('candidatePTSRelativeMs')
                    row['referenceAcquisitionStartMs'],row['referenceAcquisitionEndMs']=rt[ri]
                    row['candidateAcquisitionStartMs'],row['candidateAcquisitionEndMs']=ct[ci]
                    row['worstCaseSeparationMs']=worst
                write_csv(out/('actual-native-paired-'+name+'.csv'),table)
                feature.update(status='SPARSE_OR_WIDE_ACQUISITION_INTERVALS_NO_PARITY_SCORE' if len(pairs)<8 or len(pairs)/max(1,nr,nc)<.75
                               else 'NATIVE_SCREENSHOT_METRICS_ONLY_NOT_PARITY_CERTIFIED',metrics=metrics)
    (out/'assessment.json').write_text(json.dumps(report,indent=2))
if __name__=='__main__':main()
