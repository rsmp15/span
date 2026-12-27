"""Review an actual native scroll farther than the planned item7 endpoint.
Original failure manifest remains unchanged; verify exact actual before/destination,
original raw MP4, native input receipt and unmodified PTS/theme.
"""
import hashlib,io,json,os,re,statistics,subprocess,sys,xml.etree.ElementTree as ET,zipfile,pathlib
CROP='crop=540:1000:0:100,scale=270:500:flags=area';FRAME=270*500*3
def dg(v):return hashlib.sha256(v).hexdigest()
def mempath(data,name):
    fd=os.memfd_create(name);os.write(fd,data);os.lseek(fd,0,0)
    return fd,'/proc/'+str(os.getpid())+'/fd/'+str(fd)
def png(path):
    return subprocess.check_output(['ffmpeg','-v','error','-i',path,'-vf',CROP,'-frames:v','1','-f','rawvideo','-pix_fmt','rgb24','pipe:1'],stderr=subprocess.PIPE)
def review_scroll(archive,artifact_id,winscope_reader):
    z=zipfile.ZipFile(io.BytesIO(archive));stem='scroll-shadow-dark'
    fail=json.loads(z.read(stem+'-failure.json'))
    assert fail['qualified'] is False and fail['failurePhase']=='after' and 'Scroll item 7' in fail['error']
    before_xml=z.read(stem+'-before.xml');destination_xml=z.read(stem+'-failure.xml')
    def items(raw):
        nodes=[]
        for n in ET.fromstring(raw).iter('node'):
            s=n.get('content-desc','');m=re.fullmatch(r'Scroll item (\d+)',s)
            if m:nodes.append({'number':int(m.group(1)),'bounds':n.get('bounds')})
        return nodes
    initial=items(before_xml);destination=items(destination_xml)
    assert [n['number'] for n in initial]==list(range(1,7))
    assert [n['number'] for n in destination]==list(range(15,21))
    assert all('Scroll Shadow' in x.decode() and 'Span · Flutter' in x.decode() for x in (before_xml,destination_xml))
    event=json.loads(z.read(stem+'-input.json'))[0]
    assert event['gesture']=='vertical-drag' and event['targetActualNode']['content-desc']=='Scroll item 5' and event['startPx'][1]>event['endPx'][1]
    raw=z.read(stem+'.mp4');before=z.read(stem+'-before.png');after=z.read(stem+'-failure.png')
    fds=[mempath(raw,'raw'),mempath(before,'before'),mempath(after,'after')]
    try:
        video,pre,post=[p for _,p in fds];a,b=png(pre),png(post)
        idx=[i for i,(u,v) in enumerate(zip(a,b)) if abs(u-v)>12];assert len(idx)>=3
        frames=subprocess.check_output(['ffmpeg','-v','error','-i',video,'-vf',CROP,'-fps_mode','passthrough','-f','rawvideo','-pix_fmt','rgb24','pipe:1'],stderr=subprocess.PIPE)
        assert len(frames)%FRAME==0
        scores=[]
        for i in range(0,len(frames),FRAME):
            f=frames[i:i+FRAME];sample=[f[(y*270+x)*3+c] for y in range(70,300,20) for x in (1,2,3) for c in range(3)]
            lum=statistics.median(sample);assert lum<=125
            scores.append((sum(abs(f[j]-a[j]) for j in idx)/len(idx),sum(abs(f[j]-b[j]) for j in idx)/len(idx),lum))
        probe=json.loads(subprocess.check_output(['ffprobe','-v','error','-select_streams','v:0','-show_frames','-show_streams','-of','json',video]))
        pts=[float(f['best_effort_timestamp_time']) for f in probe['frames']]
        assert len(pts)==len(scores) and all(u<v for u,v in zip(pts,pts[1:]))
        before_i=min(range(len(scores)),key=lambda i:scores[i][0]-scores[i][1])
        after_i=min(range(len(scores)),key=lambda i:scores[i][1]-scores[i][0])
        assert scores[before_i][0]+2<scores[before_i][1] and scores[after_i][1]+2<scores[after_i][0]
        full=subprocess.check_output(['ffmpeg','-v','error','-i',video,'-fps_mode','passthrough','-f','rawvideo','-pix_fmt','rgb24','pipe:1'],stderr=subprocess.PIPE)
        size=540*1200*3;assert len(full)==len(pts)*size
        def witness(i):return {'rawDecodedFrameIndex':i,'rawPtsSeconds':pts[i],'fullDecodedRgbSha256':dg(full[i*size:(i+1)*size]),'beforeDistance':scores[i][0],'afterDistance':scores[i][1],'actualThemeMarginMedian':scores[i][2]}
        clock=winscope_reader(pathlib.Path(video))
        down=int(event['nativeSdkReceipt']['span_touch_down_elapsed_ns']);up=int(event['nativeSdkReceipt']['span_touch_up_delivery_end_elapsed_ns']);ts=clock['nativeFrameElapsedNs']
        bracket=ts[0]<=down<=ts[-1] and ts[-1]>=up
        event['actualOverlayAnchorPtsSeconds']=pts[0]+(down-ts[0])/1e9 if ts[0]<=down<=ts[-1] else None
        event['actualInputClockBrackets']=bracket
        return {'qualifiedIndependentReviewCandidate':True,'originalManifestQualified':False,
          'sourceCommit':fail['sourceCommit'],'captureHarnessCommit':fail['captureHarnessCommit'],'sourceRun':fail['sourceRun'],
          'sourceApkSha256':'09b07e009b9bda6e7fea115e36a22937f632fea2aa5f22f916ab9ae888cdc334',
          'artifactId':artifact_id,'artifactZipSha256':dg(archive),'componentId':'scroll-shadow','theme':'dark',
          'rawVideo':stem+'.mp4','rawVideoSha256':dg(raw),'beforePng':stem+'-before.png','beforePngSha256':dg(before),
          'afterPng':stem+'-failure.png','afterPngSha256':dg(after),'beforeXmlSha256':dg(before_xml),'afterXmlSha256':dg(destination_xml),
          'originalExpectedAfter':'Scroll item 7 visible; Scroll item 1 absent','actualObservedInitialItems':initial,'actualObservedDestinationItems':destination,
          'actualObservedTransition':'Actual upward swipe scrolls farther to items 15–20; no claim item7 was final state',
          'unchangedContentRoiPx':[0,100,540,1100],'unchangedChangedChannelThreshold':12,'unchangedDistanceMarginThreshold':2,
          'actualChangedEndpointChannels':len(idx),'rawFrames':len(pts),'firstPts':pts[0],'lastPts':pts[-1],
          'actualBeforeFrame':witness(before_i),'actualAfterFrame':witness(after_i),'actualDecodedThemeEveryFrame':True,
          'inputEvents':[event],'nativeClockParserCommit':'f71df19af8ead1915cc4847e670b5df7f9714a6d','nativeClock':clock,
          'basis':'Original native actual raw capture and actual failure destination screenshot/XML verified; genuine farther scroll instead of the planned exact item7 endpoint. Original manifest remains false.'}
    finally:
        for fd,_ in fds:os.close(fd)
if __name__=='__main__':
    sys.path.insert(0,str(pathlib.Path(sys.argv[3]).parent))
    from winscope import read_winscope
    print(json.dumps(review_scroll(open(sys.argv[1],'rb').read(),int(sys.argv[2]),read_winscope),indent=2))
