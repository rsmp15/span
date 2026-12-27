"""Independent actual light image viewer raw under native SDK dialog backdrop.
Original manifest remains false; no source change, no retime, no inferred Back clock.
"""
import hashlib,io,json,os,statistics,subprocess,sys,zipfile,xml.etree.ElementTree as ET
def dg(v):return hashlib.sha256(v).hexdigest()
def review(archive,artifact_id):
    z=zipfile.ZipFile(io.BytesIO(archive));x=next(r for r in json.loads(z.read('manifest.json'))['results'] if r['componentId']=='motion-image-viewer' and r['theme']=='light')
    assert x['qualified'] is False and x['actualStateEndpointsPassed'] and x['visualQualification']['visualStateQualified']
    assert x['nativeLaunchMarker']=='SPAN_NATIVE_CAPTURE_ROUTE motion-image-viewer light registry=133'
    for n in ('initialRoute','before','after'):assert dg(z.read(x[n]['file']))==x[n]['sha256']
    raw=z.read(x['video']);assert dg(raw)==x['sha256']
    for p,expected in [('before','Ready'),('after','Closed')]:
        assert any(n.get('content-desc')==expected for n in ET.fromstring(z.read(x[p]['xml'])).iter('node'))
        assert x[p]['themePixelEvidence']['dominantActualMarginRgb']==[245,245,245]
    fd=os.memfd_create('raw');os.write(fd,raw);p='/proc/'+str(os.getpid())+'/fd/'+str(fd)
    try:
        probe=json.loads(z.read('motion-image-viewer-light-ffprobe.json'));pts=[float(f['best_effort_timestamp_time']) for f in probe['frames']]
        assert len(pts)==x['rawFrames']==47 and all(a<b for a,b in zip(pts,pts[1:]))
        body=subprocess.check_output(['ffmpeg','-v','error','-i',p,'-vf','crop=540:1000:0:100,scale=270:500:flags=area','-fps_mode','passthrough','-f','rawvideo','-pix_fmt','rgb24','pipe:1'],stderr=subprocess.PIPE)
        size=270*500*3;assert len(body)==len(pts)*size;lums=[]
        for j in range(len(pts)):
            f=body[j*size:(j+1)*size]
            lums.append(statistics.median(f[(y*270+xx)*3+c] for y in range(70,300,20) for xx in (1,2,3) for c in range(3)))
        assert lums==[f['actualMarginMedian'] for f in x['visualQualification']['frameDistances']]
        dim=[i for i,l in enumerate(lums) if l<=125];expected_dim=245*(1-.54)
        assert dim and all(abs(lums[i]-expected_dim)<=8 for i in dim) and lums[0]>200 and lums[-1]>200
        events=x['inputEvents'];assert events[0]['actualInputClockBrackets'] and pts[dim[0]]>events[0]['actualOverlayAnchorPtsSeconds']
        assert events[-1]['gesture']=='back' and 'actualOverlayAnchorPtsSeconds' not in events[-1]
        full=subprocess.check_output(['ffmpeg','-v','error','-i',p,'-fps_mode','passthrough','-f','rawvideo','-pix_fmt','rgb24','pipe:1'],stderr=subprocess.PIPE)
        size=540*1200*3;assert len(full)==len(pts)*size
        i=18;assert i in dim;fr=full[i*size:(i+1)*size]
        px=[100,550];rgb=list(fr[(px[1]*540+px[0])*3:(px[1]*540+px[0])*3+3])
        assert all(abs(a-b)<=12 for a,b in zip(rgb,[4,133,247]))
        def witness(j):return {'rawDecodedFrameIndex':j,'rawPtsSeconds':pts[j],'fullDecodedRgbSha256':dg(full[j*size:(j+1)*size]),'actualMarginMedian':lums[j]}
        return {'qualifiedIndependentReviewCandidate':True,'originalManifestQualified':False,'sourceCommit':x['sourceCommit'],
          'captureHarnessCommit':x['captureHarnessCommit'],'sourceRun':x['sourceRun'],'sourceApkSha256':x['sourceApkSha256'],
          'artifactId':artifact_id,'artifactZipSha256':dg(archive),'componentId':x['componentId'],'theme':'light',
          'rawVideo':x['video'],'rawVideoSha256':x['sha256'],'beforePngSha256':x['before']['sha256'],'afterPngSha256':x['after']['sha256'],
          'beforeXmlSha256':dg(z.read(x['before']['xml'])),'afterXmlSha256':dg(z.read(x['after']['xml'])),
          'actualBeforeStatus':'Ready','actualAfterStatus':'Closed','themeSourceProof':{'productSourcePath':'packages/flutter/lib/src/motion.dart',
            'productSourceBlob':'9b1a15b784f31555f3c14e4f1f2c87377600e2ae','sourceBehavior':'showDialog with InteractiveViewer and source accent-colored image surface',
            'sdkRevision':'4cf2416426','sdkPath':'packages/flutter/lib/src/material/dialog.dart','sdkBlob':'49519f221507e54a94b0dd181327989d42562ac1','sdkDefaultBarrier':'Colors.black54',
            'exactActualBeforeAfterScaffoldRgb':[245,245,245],'expectedSourceDimMarginApprox':expected_dim,
            'actualDimFrames':[{'index':j,'pts':pts[j],'actualMarginMedian':lums[j]} for j in dim],
            'actualModalAccentSampleCoordinate':px,'actualModalAccentRgb':rgb,'sourceAccentRgb':[4,133,247]},
          'actualBeforeFrame':witness(0),'actualModalFrame':witness(i),'actualAfterFrame':witness(len(pts)-1),
          'rawFrames':len(pts),'firstPts':pts[0],'lastPts':pts[-1],'inputEvents':events,
          'basis':'Actual light source before/after and genuine native image dialog under SDK black54 dim backdrop, actual image panel uses source accent. Original false manifest remains unchanged. Back is actual ADB input with no verified native clock, no inferred anchor.'}
    finally:os.close(fd)
if __name__=='__main__':print(json.dumps(review(open(sys.argv[1],'rb').read(),int(sys.argv[2])),indent=2))
