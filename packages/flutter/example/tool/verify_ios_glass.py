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
for f in families:
    for phase in ('before','after'):
        p=out/f'glass-{f}-{phase}.png'
        if not p.exists() or p.stat().st_size<5000 or p.read_bytes()[:8]!=b'\x89PNG\r\n\x1a\n':
            raise RuntimeError('Actual native screenshot missing '+p.name)
        data=p.read_bytes()
        files.append({'componentId':'glass-'+f,'phase':phase,'file':p.name,'sha256':hashlib.sha256(data).hexdigest(),
          'widthPx':int.from_bytes(data[16:20],'big'),'heightPx':int.from_bytes(data[20:24],'big')})
video=out/'native-simulator.mp4'
if not video.exists() or video.stat().st_size<10000:raise RuntimeError('Original actual native simulator recording missing')
(out/'manifest.json').write_text(json.dumps({'sourceCommit':os.environ['GITHUB_SHA'],'sourceRun':os.environ['GITHUB_RUN_ID'],
    'platform':'iOS simulator','tier':'liquid','backend':'Impeller enabled (actual runtime shader flag), Metal (actual FlutterViewController CAMetalLayer and MTLDevice probe)',
    'nativeRendererProbe':probe,'backendLogEvidence':backend[-5:],
    'captureMethod':'Actual native simulator integration screenshots/recordVideo, no interpolated frames; widget integration pointer/text events',
    'screenshots':files,'nativeVideo':video.name,'nativeVideoSha256':hashlib.sha256(video.read_bytes()).hexdigest()},indent=2))
