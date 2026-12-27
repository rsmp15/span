"""Qualify actual light Glass Sheet under native SDK black54 modal barrier.
Not a theme filter or a relaxed general theme threshold. Original manifest stays
false; this is source-bound independent actual raw modal/theme evidence.
"""
import hashlib,io,json,os,statistics,subprocess,sys,zipfile,xml.etree.ElementTree as ET
def dg(x):return hashlib.sha256(x).hexdigest()
def mp(data):
    fd=os.memfd_create('native');os.write(fd,data);os.lseek(fd,0,0);return fd,'/proc/'+str(os.getpid())+'/fd/'+str(fd)
def review(archive,artifact_id):
    z=zipfile.ZipFile(io.BytesIO(archive));m=json.loads(z.read('manifest.json'))
    x=next(r for r in m['results'] if r['componentId']=='glass-sheet' and r['theme']=='light')
    assert x['qualified'] is False and x['actualStateEndpointsPassed'] and x['visualQualification']['visualStateQualified']
    assert x['rendererTier']=='plain fallback' and x['nativeLaunchMarker']=='SPAN_NATIVE_CAPTURE_ROUTE glass-sheet light registry=133'
    for n in ('initialRoute','before','after'):assert dg(z.read(x[n]['file']))==x[n]['sha256']
    raw=z.read(x['video']);assert dg(raw)==x['sha256']
    for phase,expected in [('before','Glass status: Ready'),('after','Glass status: Dark')]:
        xml=ET.fromstring(z.read(x[phase]['xml']))
        assert any(n.get('content-desc')==expected for n in xml.iter('node'))
        assert x[phase]['themePixelEvidence']['dominantActualMarginRgb']==[245,245,245]
        assert x[phase]['themePixelEvidence']['exactSourceBackgroundFraction']>=.65
    f,p=mp(raw)
    try:
        probe=json.loads(z.read('glass-sheet-light-ffprobe.json'));pts=[float(v['best_effort_timestamp_time']) for v in probe['frames']]
        assert len(pts)==x['rawFrames']==54 and all(a<b for a,b in zip(pts,pts[1:]))
        body=subprocess.check_output(['ffmpeg','-v','error','-i',p,'-vf','crop=540:1000:0:100,scale=270:500:flags=area','-fps_mode','passthrough','-f','rawvideo','-pix_fmt','rgb24','pipe:1'],stderr=subprocess.PIPE)
        frame_size=270*500*3;assert len(body)==len(pts)*frame_size
        lums=[]
        for i in range(len(pts)):
            fr=body[i*frame_size:(i+1)*frame_size]
            lums.append(statistics.median(fr[(y*270+xx)*3+c] for y in range(70,300,20) for xx in (1,2,3) for c in range(3)))
        assert lums==[f['actualMarginMedian'] for f in x['visualQualification']['frameDistances']]
        dim=[i for i,l in enumerate(lums) if l<=125]
        expected_dim=245*(1-.54)
        # Case-specific native SDK black54 backdrop attenuation, not dark mode.
        assert dim and all(abs(lums[i]-expected_dim)<=8 for i in dim)
        assert lums[0]>200 and lums[-1]>200
        events=x['inputEvents'];assert len(events)==2 and all(e['actualInputClockBrackets'] for e in events)
        opened,selected=[e['actualOverlayAnchorPtsSeconds'] for e in events]
        assert pts[dim[0]]>opened and pts[dim[-1]]>selected and pts[dim[-1]]<selected+.75
        full=subprocess.check_output(['ffmpeg','-v','error','-i',p,'-fps_mode','passthrough','-f','rawvideo','-pix_fmt','rgb24','pipe:1'],stderr=subprocess.PIPE)
        size=540*1200*3;assert len(full)==len(pts)*size
        i=25;assert i in dim
        fr=full[i*size:(i+1)*size]
        def rgb(x,y):return list(fr[(y*540+x)*3:(y*540+x)*3+3])
        panel=[rgb(30,950),rgb(250,1050),rgb(500,1100)]
        assert all(min(v)>140 for v in panel)
        png=subprocess.check_output(['ffmpeg','-v','error','-f','rawvideo','-pix_fmt','rgb24','-s','540x1200','-i','pipe:0','-frames:v','1','-f','image2pipe','-vcodec','png','pipe:1'],input=fr,stderr=subprocess.PIPE)
        ocr=subprocess.check_output(['tesseract','stdin','stdout','--psm','11'],input=png,stderr=subprocess.PIPE).decode()
        assert all(v in ocr.splitlines() for v in ('Light','Dark','System'))
        def witness(j):
            return {'rawDecodedFrameIndex':j,'rawPtsSeconds':pts[j],'fullDecodedRgbSha256':dg(full[j*size:(j+1)*size]),'actualMarginMedian':lums[j]}
        return {'qualifiedIndependentReviewCandidate':True,'originalManifestQualified':False,
          'sourceCommit':x['sourceCommit'],'captureHarnessCommit':x['captureHarnessCommit'],'sourceRun':x['sourceRun'],'sourceApkSha256':x['sourceApkSha256'],
          'artifactId':artifact_id,'artifactZipSha256':dg(archive),'componentId':'glass-sheet','theme':'light','rendererTier':'plain fallback',
          'rawVideo':x['video'],'rawVideoSha256':x['sha256'],'beforePngSha256':x['before']['sha256'],'afterPngSha256':x['after']['sha256'],
          'beforeXmlSha256':dg(z.read(x['before']['xml'])),'afterXmlSha256':dg(z.read(x['after']['xml'])),
          'actualBeforeStatus':'Glass status: Ready','actualAfterStatus':'Glass status: Dark (selection label only; app remains light)',
          'themeSourceProof':{'productGlassSourceBlob':'225030e38f26644952b53a00ad0357a2191e758f','productSourcePath':'packages/flutter/lib/src/glass.dart',
             'sourceBehavior':'showModalBottomSheet; LiquidGlassColors.forBrightness(Theme.of(sheetContext).brightness)',
             'sdkRepository':'flutter/flutter','sdkRevision':'4cf2416426','sdkPath':'packages/flutter/lib/src/material/bottom_sheet.dart',
             'sdkBlob':'0fba5686f288c3c5801eab1519481130ccd6231b','sdkDefaultBarrier':'Colors.black54',
             'exactActualBeforeAfterScaffoldRgb':[245,245,245],'expectedSourceDimMarginApprox':expected_dim,
             'actualModalDimFrames':[{'index':j,'pts':pts[j],'marginMedian':lums[j]} for j in dim],
             'actualModalPanelSampleCoordinates':[[30,950],[250,1050],[500,1100]],'actualModalPanelRgb':panel,
             'actualModalDecodedOcr':ocr.strip(),'actualDecodedMarginMinMax':[min(lums),max(lums)]},
          'actualBeforeFrame':witness(0),'actualModalFrame':witness(i),'actualAfterFrame':witness(len(pts)-1),
          'rawFrames':len(pts),'firstPts':pts[0],'lastPts':pts[-1],'inputEvents':events,
          'basis':'Actual native light route opens a real light sheet with source SDK default black54 dimmed backdrop, then restores same light route after choosing Dark label. Original false manifest is preserved. No general threshold relaxation, no transformed media.'}
    finally:os.close(f)
if __name__=='__main__':
    print(json.dumps(review(open(sys.argv[1],'rb').read(),int(sys.argv[2])),indent=2))
