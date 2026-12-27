"""Independent safe-content visual qualification of original raw native capture.
Reads original artifact ZIP and verifies every digest. Never modifies raw files
or the original capture manifest, and never manufactures frames or PTS.
Linux / ffmpeg / Python stdlib only.
"""
import hashlib,io,json,os,statistics,subprocess,sys,zipfile,xml.etree.ElementTree as ET
CROP='crop=540:1064:0:100,scale=270:532:flags=area'
FRAME=270*532*3
def digest(data):return hashlib.sha256(data).hexdigest()
def mempath(data,name):
    fd=os.memfd_create(name);os.write(fd,data);os.lseek(fd,0,0)
    return fd,'/proc/'+str(os.getpid())+'/fd/'+str(fd)
def png(path):
    return subprocess.check_output(['ffmpeg','-v','error','-i',path,'-vf',CROP,'-frames:v','1','-f','rawvideo','-pix_fmt','rgb24','pipe:1'],stderr=subprocess.PIPE)
def review(archive,artifact_id,component,theme,expected):
    z=zipfile.ZipFile(io.BytesIO(archive));m=json.loads(z.read('manifest.json'))
    x=next(r for r in m['results'] if r['componentId']==component and r['theme']==theme)
    assert x['qualified'] is False and x['actualStateEndpointsPassed'] is True
    for k,h in ((x['video'],x['sha256']),(x['before']['file'],x['before']['sha256']),(x['after']['file'],x['after']['sha256']),(x['initialRoute']['file'],x['initialRoute']['sha256'])):
        assert digest(z.read(k))==h
    before_xml=z.read(x['before']['xml']);after_xml=z.read(x['after']['xml'])
    def states(raw):
        return [dict(n.attrib) for n in ET.fromstring(raw).iter('node') if n.get('clickable')!='true' and expected in ((n.get('text') or '').splitlines()+(n.get('content-desc') or '').splitlines())]
    assert not states(before_xml) and states(after_xml),'Actual native state is absent before and present after'
    observed=states(after_xml)
    assert any(int(n['bounds'].split('][')[0].split(',')[1])>=1100 for n in observed),'Actual status lies outside original crop'
    fds=[]
    try:
        for key in (x['video'],x['before']['file'],x['after']['file']):
            fds.append(mempath(z.read(key),key))
        video,before,after=[p for _,p in fds]
        a,b=png(before),png(after)
        changed=[i for i,(u,v) in enumerate(zip(a,b)) if abs(u-v)>12]
        assert len(changed)>=3
        decoded=subprocess.check_output(['ffmpeg','-v','error','-i',video,'-vf',CROP,'-fps_mode','passthrough','-f','rawvideo','-pix_fmt','rgb24','pipe:1'],stderr=subprocess.PIPE)
        assert len(decoded)%FRAME==0
        scores=[];themes=[]
        for i in range(0,len(decoded),FRAME):
            frame=decoded[i:i+FRAME]
            d0=sum(abs(frame[j]-a[j]) for j in changed)/len(changed)
            d1=sum(abs(frame[j]-b[j]) for j in changed)/len(changed)
            sample=[frame[(y*270+px)*3+c] for y in range(70,300,20) for px in (1,2,3) for c in range(3)]
            lum=statistics.median(sample);themes.append('light' if lum>125 else 'dark')
            scores.append((d0,d1,lum))
        probe=json.loads(z.read(component+'-'+theme+'-ffprobe.json'))
        pts=[float(f['best_effort_timestamp_time']) for f in probe['frames']]
        assert len(pts)==len(scores)==x['rawFrames'] and all(u<v for u,v in zip(pts,pts[1:]))
        assert all(t==theme for t in themes)
        before_index=min(range(len(scores)),key=lambda i:scores[i][0]-scores[i][1])
        after_index=min(range(len(scores)),key=lambda i:scores[i][1]-scores[i][0])
        assert scores[before_index][0]+2<scores[before_index][1]
        assert scores[after_index][1]+2<scores[after_index][0]
        # Keep exact full decoded sample identity, not a manufactured still.
        full=subprocess.check_output(['ffmpeg','-v','error','-i',video,'-fps_mode','passthrough','-f','rawvideo','-pix_fmt','rgb24','pipe:1'],stderr=subprocess.PIPE)
        frame_size=540*1200*3
        assert len(full)==len(pts)*frame_size
        def witness(i):
            return {'rawDecodedFrameIndex':i,'rawPtsSeconds':pts[i],'fullDecodedRgbSha256':digest(full[i*frame_size:(i+1)*frame_size]),
                    'beforeDistance':scores[i][0],'afterDistance':scores[i][1],'actualThemeMarginMedian':scores[i][2]}
        return {'qualifiedIndependentReviewCandidate':True,'originalManifestQualified':False,
            'sourceCommit':x['sourceCommit'],'captureHarnessCommit':x['captureHarnessCommit'],'sourceRun':x['sourceRun'],
            'sourceApkSha256':x['sourceApkSha256'],'artifactId':artifact_id,'artifactZipSha256':digest(archive),
            'componentId':component,'theme':theme,'rawVideo':x['video'],'rawVideoSha256':x['sha256'],
            'beforePngSha256':x['before']['sha256'],'afterPngSha256':x['after']['sha256'],
            'beforeXmlSha256':digest(before_xml),'afterXmlSha256':digest(after_xml),'actualExpectedStatus':expected,
            'actualStatusNativeNodes':observed,'originalExcludedRoiPx':[0,100,540,1100],
            'correctedSafeContentRoiPx':[0,100,540,1164],'unchangedChangedChannelThreshold':12,
            'unchangedDistanceMarginThreshold':2,'actualChangedEndpointChannels':len(changed),'rawFrames':len(pts),
            'firstPts':pts[0],'lastPts':pts[-1],'actualBeforeFrame':witness(before_index),'actualAfterFrame':witness(after_index),
            'actualDecodedThemeEveryFrame':True,'inputEvents':x['inputEvents'],
            'basis':'Original native MP4 decoded passthrough; actual native status XML lies below former visual crop. Same endpoint distance thresholds applied to corrected safe content ROI. Original manifest/source media unchanged.'}
    finally:
        for fd,_ in fds:os.close(fd)
if __name__=='__main__':
    print(json.dumps(review(open(sys.argv[1],'rb').read(),int(sys.argv[2]),sys.argv[3],sys.argv[4],sys.argv[5]),indent=2))
