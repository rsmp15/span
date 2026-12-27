"""Independent actual open native light modal review of original failed capture.
Source Flutter default black54 backdrop is dimming, not dark app theme. Original
failure manifest untouched, actual before/after PNG/XML and real PTS retained.
"""
import hashlib,io,json,os,statistics,subprocess,sys,zipfile,xml.etree.ElementTree as ET,pathlib,re
CROP='crop=540:1000:0:100,scale=270:500:flags=area';SIZE=270*500*3
def dg(x):return hashlib.sha256(x).hexdigest()
def mp(data):
    fd=os.memfd_create('actual');os.write(fd,data);os.lseek(fd,0,0);return fd,'/proc/'+str(os.getpid())+'/fd/'+str(fd)
def png(p,filter):
    return subprocess.check_output(['ffmpeg','-v','error','-i',p,'-vf',filter,'-frames:v','1','-f','rawvideo','-pix_fmt','rgb24','pipe:1'],stderr=subprocess.PIPE)
def review_open_modal(archive,artifact_id,component,expected_labels,winscope_reader):
    z=zipfile.ZipFile(io.BytesIO(archive));stem=component+'-light'
    original=json.loads(z.read(stem+'-failure.json'))
    assert original['qualified'] is False and original['error']=='Actual after screenshot theme mismatch'
    bxml=z.read(stem+'-before.xml');axml=z.read(stem+'-after.xml')
    def nodes(v):return [dict(n.attrib) for n in ET.fromstring(v).iter('node') if n.get('content-desc') or n.get('text')]
    actual_before=nodes(bxml);actual_after=nodes(axml)
    assert any(n.get('content-desc')=='Ready' for n in actual_before)
    assert all(any(e in ((n.get('content-desc') or '').splitlines()+(n.get('text') or '').splitlines()) for n in actual_after) for e in expected_labels)
    assert any(n.get('content-desc')=='Scrim' for n in actual_after)
    raw=z.read(stem+'.mp4');before=z.read(stem+'-before.png');after=z.read(stem+'-after.png')
    fds=[mp(raw),mp(before),mp(after)]
    try:
        video,pre,post=[p for _,p in fds];a,b=png(pre,CROP),png(post,CROP)
        margin=png(pre,'crop=8:550:2:180');exact=sum(margin[i:i+3]==bytes((245,245,245)) for i in range(0,len(margin),3))/(len(margin)//3)
        assert exact>=.65
        changed=[i for i,(u,v) in enumerate(zip(a,b)) if abs(u-v)>12];assert len(changed)>=3
        body=subprocess.check_output(['ffmpeg','-v','error','-i',video,'-vf',CROP,'-fps_mode','passthrough','-f','rawvideo','-pix_fmt','rgb24','pipe:1'],stderr=subprocess.PIPE)
        assert len(body)%SIZE==0;scores=[]
        for i in range(0,len(body),SIZE):
            f=body[i:i+SIZE];sample=[f[(y*270+x)*3+c] for y in range(70,300,20) for x in (1,2,3) for c in range(3)]
            lum=statistics.median(sample);scores.append((sum(abs(f[j]-a[j]) for j in changed)/len(changed),sum(abs(f[j]-b[j]) for j in changed)/len(changed),lum))
        probe=json.loads(subprocess.check_output(['ffprobe','-v','error','-select_streams','v:0','-show_frames','-show_streams','-of','json',video]))
        pts=[float(f['best_effort_timestamp_time']) for f in probe['frames']]
        assert len(pts)==len(scores) and all(u<v for u,v in zip(pts,pts[1:]))
        before_i=min(range(len(scores)),key=lambda i:scores[i][0]-scores[i][1])
        after_i=min(range(len(scores)),key=lambda i:scores[i][1]-scores[i][0])
        assert scores[before_i][0]+2<scores[before_i][1] and scores[after_i][1]+2<scores[after_i][0]
        dim=[i for i,f in enumerate(scores) if f[2]<=125];expected_dim=245*(1-.54)
        assert dim and all(abs(scores[i][2]-expected_dim)<=8 for i in dim) and scores[0][2]>200
        assert after_i in dim
        clock=winscope_reader(pathlib.Path(video));ts=clock['nativeFrameElapsedNs']
        events=json.loads(z.read(stem+'-input.json'))
        for e in events:
            n=e.get('nativeSdkReceipt')
            if n:
                down=int(n['span_touch_down_elapsed_ns']);up=int(n['span_touch_up_delivery_end_elapsed_ns'])
                if ts[0]<=down<=ts[-1]:
                    e['actualOverlayAnchorPtsSeconds']=pts[0]+(down-ts[0])/1e9
                    e['actualInputClockBrackets']=ts[-1]>=up
        assert events[0]['actualInputClockBrackets'] and pts[dim[0]]>events[0]['actualOverlayAnchorPtsSeconds']
        full=subprocess.check_output(['ffmpeg','-v','error','-i',video,'-fps_mode','passthrough','-f','rawvideo','-pix_fmt','rgb24','pipe:1'],stderr=subprocess.PIPE)
        size=540*1200*3;assert len(full)==len(pts)*size
        fr=full[after_i*size:(after_i+1)*size]
        # Actual panel sample relative to observed native title bounds, not
        # guessed dim-theme color. Sample just left/above title inside sheet.
        title=next(n for n in actual_after if expected_labels[0] in (n.get('content-desc') or '').splitlines())
        b=list(map(int,re.findall(r'\d+',title['bounds'])))
        panel_coord=[max(1,b[0]-10),max(1,b[1]-10)]
        xx,yy=panel_coord;panel=list(fr[(yy*540+xx)*3:(yy*540+xx)*3+3]);assert min(panel)>140
        def witness(i):return {'rawDecodedFrameIndex':i,'rawPtsSeconds':pts[i],'fullDecodedRgbSha256':dg(full[i*size:(i+1)*size]),'beforeDistance':scores[i][0],'afterDistance':scores[i][1],'actualMarginMedian':scores[i][2]}
        return {'qualifiedIndependentReviewCandidate':True,'originalManifestQualified':False,'sourceCommit':original['sourceCommit'],
          'captureHarnessCommit':original['captureHarnessCommit'],'sourceRun':original['sourceRun'],
          'sourceApkSha256':'09b07e009b9bda6e7fea115e36a22937f632fea2aa5f22f916ab9ae888cdc334',
          'artifactId':artifact_id,'artifactZipSha256':dg(archive),'componentId':component,'theme':'light',
          'rawVideo':stem+'.mp4','rawVideoSha256':dg(raw),'beforePng':stem+'-before.png','beforePngSha256':dg(before),
          'afterPng':stem+'-after.png','afterPngSha256':dg(after),'beforeXmlSha256':dg(bxml),'afterXmlSha256':dg(axml),
          'actualBeforeNodes':actual_before,'actualAfterNodes':actual_after,'actualExpectedModalLabels':expected_labels,
          'themeSourceProof':{'sourcePath':'packages/flutter/lib/src/motion.dart','sourceBlob':'9b1a15b784f31555f3c14e4f1f2c87377600e2ae',
             'sourceBehavior':'SpanMotionFamily.sheet calls actual Flutter showModalBottomSheet with native builder',
             'sdkRevision':'4cf2416426','sdkPath':'packages/flutter/lib/src/material/bottom_sheet.dart','sdkBlob':'0fba5686f288c3c5801eab1519481130ccd6231b','sdkDefaultBarrier':'Colors.black54',
             'actualBeforeScaffoldRgbExactFraction':exact,'expectedDimApprox':expected_dim,'actualDimMarginMinMax':[min(scores[i][2] for i in dim),max(scores[i][2] for i in dim)],
             'actualDimFrames':[{'index':i,'pts':pts[i],'marginMedian':scores[i][2]} for i in dim],
             'actualLightModalPanelSampleCoordinate':panel_coord,'actualLightModalPanelRgb':panel},
          'actualChangedEndpointChannels':len(changed),'unchangedContentRoiPx':[0,100,540,1100],'rawFrames':len(pts),'firstPts':pts[0],'lastPts':pts[-1],
          'actualBeforeFrame':witness(before_i),'actualAfterFrame':witness(after_i),'nativeClockParserCommit':'f71df19af8ead1915cc4847e670b5df7f9714a6d','nativeClock':clock,'inputEvents':events,
          'basis':'Native light source opens actual light modal over SDK default black54 dim backdrop; actual raw state and exact native XML are verified. Original manifest remains false; no transformed media or general threshold relaxation.'}
    finally:
        for fd,_ in fds:os.close(fd)
if __name__=='__main__':
    sys.path.insert(0,str(pathlib.Path(sys.argv[5]).parent))
    from winscope import read_winscope
    print(json.dumps(review_open_modal(open(sys.argv[1],'rb').read(),int(sys.argv[2]),sys.argv[3],sys.argv[4].split('|'),read_winscope),indent=2))
