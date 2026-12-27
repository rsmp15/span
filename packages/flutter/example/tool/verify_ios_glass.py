"""Artifact acceptance requires actual native renderer support, tier and PNGs."""
import hashlib,json,os,pathlib,re
out=pathlib.Path(os.environ['SPAN_IOS_GLASS_OUT'])
result=json.loads((out/'integration-result.json').read_text())
def has(obj,key,value):
    if isinstance(obj,dict):
        return obj.get(key)==value or any(has(v,key,value) for v in obj.values())
    if isinstance(obj,list):return any(has(v,key,value) for v in obj)
    return False
for k,v in [('nativePlatform','iOS simulator'),('shaderFilterSupported',True),('shaderProgramsReady',True),('actualTier','liquid'),('runtimeImpellerEnabled',True),('nativeMetalLayerPresent',True)]:
    if not has(result,k,v):raise RuntimeError('Optical runtime assertion not present: '+k)
logs=(out/'drive.log').read_text(errors='replace')+'\n'+(out/'backend.log').read_text(errors='replace')
backend=[line for line in logs.splitlines() if re.search(r'Impeller.{0,80}Metal|Metal.{0,80}Impeller',line,re.I)]
probe=result.get('nativeRendererProbe',{})
if not probe.get('nativeMetalLayerPresent') or not probe.get('metalDeviceName'):raise RuntimeError('Actual native CAMetalLayer/MTLDevice probe not verified')
families=['button','toolbar','tab-bar','navigation-bar','morphing-controls','sheet','search-bar','segmented-control','slider','switch','menu','card']
files=[]
index=json.loads((out/'native-display-index.json').read_text())
if len(index)!=25 or len({x['sha256'] for x in index})!=25:raise RuntimeError('Actual distinct settled display evidence incomplete')
for x in index:
    if hashlib.sha256((out/x['file']).read_bytes()).hexdigest()!=x['sha256'] or hashlib.sha256((out/x['previousStableFile']).read_bytes()).hexdigest()!=x['previousStableSha256']:
        raise RuntimeError('Native display pair hashes mismatch '+x['name'])
by_name={x['name']:x for x in index}
for f in families:
    for phase in ('before','after'):
        p=out/f'glass-{f}-{phase}.png'
        if not p.exists() or p.stat().st_size<5000 or p.read_bytes()[:8]!=b'\x89PNG\r\n\x1a\n':
            raise RuntimeError('Actual native screenshot missing '+p.name)
        data=p.read_bytes()
        n=by_name[p.stem]
        digest=hashlib.sha256(data).hexdigest()
        if digest!=n['sha256'] or not n['actualOcrLines'] or n['meanSampleDifference']>.65 or n['fractionSampleDifferenceOver12']>.012:
            raise RuntimeError('Actual display acceptance mismatch '+p.name)
        files.append({'componentId':'glass-'+f,'phase':phase,'file':p.name,'sha256':digest,
          'widthPx':int.from_bytes(data[16:20],'big'),'heightPx':int.from_bytes(data[20:24],'big'),
          'actualTitle':n['title'],'actualStatus':n['status'],'displayIndexSequence':n['sequence'],
          'actualCapturedUtcEpoch':n['actualCapturedUtcEpoch']})
video=out/'native-simulator.mp4'
if not video.exists() or video.stat().st_size<10000:raise RuntimeError('Original actual native simulator recording missing')
(out/'manifest.json').write_text(json.dumps({'sourceCommit':os.environ['GITHUB_SHA'],'productSourceCommit':'8921e3392aa9320b6921a963b149fd9d5c5da0d0','captureHarnessCommit':os.environ['GITHUB_SHA'],'sourceRun':os.environ['GITHUB_RUN_ID'],
    'platform':'iOS simulator','tier':'liquid','backend':'Impeller enabled (actual runtime shader flag), Metal (actual FlutterViewController CAMetalLayer and MTLDevice probe)',
    'nativeRendererProbe':probe,'backendLogEvidence':backend[-5:],
    'captureMethod':'Actual simctl display screenshots accepted by persistent native Vision CPU route/status OCR and two stable real frames; original native recordVideo; no interpolation',
    'screenshots':files,'ocrVersionFile':'vision-runtime.json','nativeDisplayIndex':'native-display-index.json','additionalJoinedEvidence':by_name['glass-morphing-controls-joined-after']['file'],'nativeVideo':video.name,'nativeVideoSha256':hashlib.sha256(video.read_bytes()).hexdigest()},indent=2))
