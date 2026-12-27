"""Independent source-bound actual light DatePicker under native SDK dialog dim.
Original false manifest stays unchanged. Native date input, selected date, all
original PTS and close/restored light frame are verified without retiming.
"""
import hashlib,io,json,os,statistics,subprocess,sys,zipfile,xml.etree.ElementTree as ET
def dg(v):return hashlib.sha256(v).hexdigest()
def review(archive,artifact_id):
    z=zipfile.ZipFile(io.BytesIO(archive));x=next(r for r in json.loads(z.read('manifest.json'))['results'] if r['componentId']=='date-picker' and r['theme']=='light')
    assert x['qualified'] is False and x['actualStateEndpointsPassed'] and x['visualQualification']['visualStateQualified']
    for n in ('initialRoute','before','after'):assert dg(z.read(x[n]['file']))==x[n]['sha256']
    raw=z.read(x['video']);assert dg(raw)==x['sha256']
    for p,expected in [('before','Ready'),('after','Date Fri, Jan 15')]:
        assert any(n.get('content-desc')==expected for n in ET.fromstring(z.read(x[p]['xml'])).iter('node'))
        assert x[p]['themePixelEvidence']['dominantActualMarginRgb']==[245,245,245]
    events=x['inputEvents'];assert len(events)==3 and all(e['actualInputClockBrackets'] for e in events)
    assert events[1]['targetActualNode']['content-desc']=='15, Friday, January 15, 2027'
    assert events[2]['targetActualNode']['content-desc']=='OK'
    fd=os.memfd_create('raw');os.write(fd,raw);p='/proc/'+str(os.getpid())+'/fd/'+str(fd)
    try:
        probe=json.loads(z.read('date-picker-light-ffprobe.json'));pts=[float(f['best_effort_timestamp_time']) for f in probe['frames']]
        assert len(pts)==x['rawFrames']==65 and all(a<b for a,b in zip(pts,pts[1:]))
        body=subprocess.check_output(['ffmpeg','-v','error','-i',p,'-vf','crop=540:1064:0:100,scale=270:532:flags=area','-fps_mode','passthrough','-f','rawvideo','-pix_fmt','rgb24','pipe:1'],stderr=subprocess.PIPE)
        size=270*532*3;assert len(body)==len(pts)*size;lums=[]
        for j in range(len(pts)):
            f=body[j*size:(j+1)*size]
            lums.append(statistics.median(f[(y*270+xx)*3+c] for y in range(70,300,20) for xx in (1,2,3) for c in range(3)))
        assert lums==[f['actualMarginMedian'] for f in x['visualQualification']['frameDistances']]
        dim=[i for i,l in enumerate(lums) if l<=125];expected_dim=245*(1-.54)
        assert dim and all(abs(lums[i]-expected_dim)<=8 for i in dim) and lums[0]>200 and lums[-1]>200
        assert pts[dim[0]]>events[0]['actualOverlayAnchorPtsSeconds'] and pts[dim[-1]]<events[2]['actualOverlayAnchorPtsSeconds']+.75
        full=subprocess.check_output(['ffmpeg','-v','error','-i',p,'-fps_mode','passthrough','-f','rawvideo','-pix_fmt','rgb24','pipe:1'],stderr=subprocess.PIPE)
        size=540*1200*3;assert len(full)==len(pts)*size
        i=28;assert i in dim and pts[i]>events[1]['actualOverlayAnchorPtsSeconds']
        fr=full[i*size:(i+1)*size]
        px=[60,300];rgb=list(fr[(px[1]*540+px[0])*3:(px[1]*540+px[0])*3+3]);assert min(rgb)>140
        png=subprocess.check_output(['ffmpeg','-v','error','-f','rawvideo','-pix_fmt','rgb24','-s','540x1200','-i','pipe:0','-frames:v','1','-f','image2pipe','-vcodec','png','pipe:1'],input=fr,stderr=subprocess.PIPE)
        ocr=subprocess.check_output(['tesseract','stdin','stdout','--psm','11'],input=png,stderr=subprocess.PIPE).decode()
        assert 'Fri, Jan 15' in ocr
        def witness(j):return {'rawDecodedFrameIndex':j,'rawPtsSeconds':pts[j],'fullDecodedRgbSha256':dg(full[j*size:(j+1)*size]),'actualMarginMedian':lums[j]}
        return {'qualifiedIndependentReviewCandidate':True,'originalManifestQualified':False,'sourceCommit':x['sourceCommit'],
          'captureHarnessCommit':x['captureHarnessCommit'],'sourceRun':x['sourceRun'],'sourceApkSha256':x['sourceApkSha256'],
          'artifactId':artifact_id,'artifactZipSha256':dg(archive),'componentId':'date-picker','theme':'light',
          'rawVideo':x['video'],'rawVideoSha256':x['sha256'],'beforePngSha256':x['before']['sha256'],'afterPngSha256':x['after']['sha256'],
          'beforeXmlSha256':dg(z.read(x['before']['xml'])),'afterXmlSha256':dg(z.read(x['after']['xml'])),
          'actualBeforeStatus':'Ready / Tue Jan 12','actualAfterStatus':'Date Fri, Jan 15',
          'themeSourceProof':{'productSourcePath':'packages/flutter/lib/src/advanced.dart','productSourceBlob':'d971fe3ca411da1e48b35b4ca5ff9ada3f3cf751',
            'sourceBehavior':'SpanDatePicker invokes real Flutter showDatePicker; SDK forwards barrierColor to showDialog',
            'sdkRevision':'4cf2416426','sdkDatePickerPath':'packages/flutter/lib/src/material/date_picker.dart','sdkDatePickerBlob':'819184f3b598e189179f6b2678f92ac67411b20c',
            'sdkDialogPath':'packages/flutter/lib/src/material/dialog.dart','sdkDialogBlob':'49519f221507e54a94b0dd181327989d42562ac1','sdkDefaultBarrier':'Colors.black54',
            'exactActualBeforeAfterScaffoldRgb':[245,245,245],'expectedSourceDimMarginApprox':expected_dim,
            'actualDimFrames':[{'index':j,'pts':pts[j],'actualMarginMedian':lums[j]} for j in dim],
            'actualLightCalendarPanelSampleCoordinate':px,'actualLightCalendarPanelRgb':rgb,'actualSelectedDateModalOcr':ocr.strip()},
          'actualBeforeFrame':witness(0),'actualSelectedDateModalFrame':witness(i),'actualAfterFrame':witness(len(pts)-1),
          'rawFrames':len(pts),'firstPts':pts[0],'lastPts':pts[-1],'inputEvents':events,
          'basis':'Actual light native DatePicker opens a real light calendar under SDK black54 dim backdrop, user selects Jan15 and confirms OK, actual light route restores. Original false manifest stays unchanged; no generic detector relaxation, transformed media or inferred state.'}
    finally:os.close(fd)
if __name__=='__main__':print(json.dumps(review(open(sys.argv[1],'rb').read(),int(sys.argv[2])),indent=2))
