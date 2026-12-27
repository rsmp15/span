import pathlib,json,hashlib,zipfile,struct,subprocess,sys
from fractions import Fraction
archive=pathlib.Path(sys.argv[1]); receiptFile=pathlib.Path(sys.argv[2]); out=pathlib.Path(sys.argv[3])
sha=lambda b:hashlib.sha256(b).hexdigest()
receiptBytes=receiptFile.read_bytes();roi=json.loads(receiptBytes)
assert hashlib.sha1(b"blob "+str(len(receiptBytes)).encode()+b"\0"+receiptBytes).hexdigest()=="1b3211b1b3a5f5b59f29d1691c56b08e1a198287"
assert sha(archive.read_bytes())==roi["artifactZipSha256"];assert roi["artifactId"]==17953649649
z=zipfile.ZipFile(archive);raw=json.loads(z.read("manifest.json"));cid="scroll-shadow";theme="dark";stem=cid+"."+theme
original=next(r for r in raw["results"] if r["componentId"]==cid)
assert original["qualified"] is False and original["failurePhase"]=="after"
assert all(original[k]==roi[k] for k in ["sourceCommit","captureHarnessCommit","sourceRun","theme"])
assert roi["originalManifestQualified"] is False and roi["qualifiedIndependentReviewCandidate"]
for p in ("flutter","diagnostics","evidence"): (out/p).mkdir(parents=True,exist_ok=True)
(out/"source-manifest.json").write_bytes(z.read("manifest.json"))
(out/"diagnostics"/f"{stem}-alternate-receipt.json").write_bytes(receiptBytes)
# Source's actual failure endpoint retained; no fabricated planned item7.
for phase,png,xml in [("before",roi["beforePng"],cid+"-"+theme+"-before.xml"),("after",roi["afterPng"],cid+"-"+theme+"-failure.xml")]:
 b=z.read(png);assert sha(b)==roi[phase+"PngSha256"] and struct.unpack(">II",b[16:24])==(540,1200)
 (out/"diagnostics"/png).write_bytes(b); b=z.read(xml);assert sha(b)==roi[phase+"XmlSha256"];(out/"diagnostics"/xml).write_bytes(b)
for suffix in ["route.png","route.xml","logcat.txt","input.json","failure.json","screenrecord.log"]:
 name=f"{cid}-{theme}-{suffix}";(out/"diagnostics"/name).write_bytes(z.read(name))
assert f"SPAN_NATIVE_CAPTURE_ROUTE {cid} {theme} registry=133" in z.read(f"{cid}-{theme}-logcat.txt").decode()
for phase,items,xml in [("before",roi["actualObservedInitialItems"],f"{cid}-{theme}-before.xml"),("after",roi["actualObservedDestinationItems"],f"{cid}-{theme}-failure.xml")]:
 import xml.etree.ElementTree as ET
 nodes=ET.fromstring(z.read(xml)).iter("node")
 present={(x.attrib.get("content-desc"),x.attrib.get("bounds")) for x in nodes}
 assert all((f"Scroll item {a['number']}",a["bounds"]) in present for a in items)
data=z.read(roi["rawVideo"]);assert sha(data)==roi["rawVideoSha256"]
path=out/f"flutter/{stem}.mp4";path.write_bytes(data)
r={"widthPx":540,"heightPx":1200,"rawFrames":roi["rawFrames"],"lastPts":roi["lastPts"],"presentationOnly":False,"sha256":roi["rawVideoSha256"]}

def explicit_webm(ivf,webm,ptsms,durations,width,height,color,packet_flags):
 import struct
 def idbytes(i):return i.to_bytes((i.bit_length()+7)//8,"big")
 def siz(n):
  for k in range(1,9):
   if n<(1<<(7*k))-1:return ((1<<(7*k))|n).to_bytes(k,"big")
  raise ValueError("Element too large")
 def el(i,data):return idbytes(i)+siz(len(data))+data
 def uint(i,n,fixed=None):return el(i,n.to_bytes(fixed or max(1,(n.bit_length()+7)//8),"big"))
 def signed(i,n):
  for k in range(1,9):
   if -(1<<(8*k-1))<=n<(1<<(8*k-1)):return el(i,n.to_bytes(k,"big",signed=True))
  raise ValueError("signed EBML too large")
 def string(i,s):return el(i,s.encode("utf-8"))
 d=ivf.read_bytes();assert d[:4]==b"DKIF" and struct.unpack_from("<II",d,16)==(1000,1)
 pos=32;frames=[]
 while pos<len(d):
  n,t=struct.unpack_from("<IQ",d,pos);pos+=12;payload=d[pos:pos+n];pos+=n;assert len(payload)==n;frames.append((t,payload))
 assert pos==len(d) and [t for t,_ in frames]==ptsms and len(frames)==len(durations)==len(packet_flags)
 header=el(0x1A45DFA3,uint(0x4286,1)+uint(0x42F7,1)+uint(0x42F2,4)+uint(0x42F3,8)+string(0x4282,"webm")+uint(0x4287,4)+uint(0x4285,2))
 info=el(0x1549A966,uint(0x2AD7B1,1000000)+el(0x4489,struct.pack(">d",float(ptsms[-1]+durations[-1])))+string(0x4D80,"Span exact sample mux")+string(0x5741,"Span exact sample mux"))
 colour=b""
 if color.get("color_space")=="bt709" and color.get("color_transfer")=="bt709" and color.get("color_primaries")=="bt709":
  colour=el(0x55B0,uint(0x55B1,1)+uint(0x55B2,8)+uint(0x55B9,1 if color.get("color_range")=="tv" else 2)+uint(0x55BA,1)+uint(0x55BB,1))
 video=el(0xE0,uint(0xB0,width)+uint(0xBA,height)+colour)
 tracks=el(0x1654AE6B,el(0xAE,uint(0xD7,1)+uint(0x73C5,1)+uint(0x83,1)+uint(0x9C,0)+string(0x86,"V_VP9")+video))
 clusters=[];base=None;parts=[];base_is_key=False
 def close():
  if base is not None:clusters.append((base,base_is_key,el(0x1F43B675,uint(0xE7,base)+b"".join(parts))))
 for i,((t,payload),duration,flags) in enumerate(zip(frames,durations,packet_flags)):
  key="K" in flags
  if base is None or key or t-base>30000:
   close();base=t;base_is_key=key;parts=[]
  block=el(0xA1,b"\x81"+struct.pack(">hB",t-base,0)+payload)+uint(0x9B,duration)
  if not key:
   assert i>0
   block+=signed(0xFB,ptsms[i-1]-t)
  parts.append(el(0xA0,block))
 close()
 assert clusters and clusters[0][1]
 # Fixed-width seek positions ensure deterministic offset bookkeeping.
 def seek(entries):
  return el(0x114D9B74,b"".join(el(0x4DBB,el(0x53AB,idbytes(i))+uint(0x53AC,o,8)) for i,o in entries))
 seek0=seek([(0x1549A966,0),(0x1654AE6B,0),(0x1F43B675,0),(0x1C53BB6B,0)])
 pos=len(seek0)+len(info)+len(tracks);first_cluster=pos;cues=[]
 for time,key,cl in clusters:
  if key:cues.append(el(0xBB,uint(0xB3,time)+el(0xB7,uint(0xF7,1)+uint(0xF1,pos))))
  pos+=len(cl)
 cue_data=el(0x1C53BB6B,b"".join(cues))
 seek_data=seek([(0x1549A966,len(seek0)),(0x1654AE6B,len(seek0)+len(info)),(0x1F43B675,first_cluster),(0x1C53BB6B,pos)])
 assert len(seek_data)==len(seek0)
 webm.write_bytes(header+el(0x18538067,seek_data+info+tracks+b"".join(x[2] for x in clusters)+cue_data))

report=json.loads(subprocess.check_output(["ffprobe","-v","error","-select_streams","v:0","-show_streams","-show_format","-show_frames","-show_packets","-of","json",str(path)]))
st=report["streams"][0];frames=[x for x in report["packets_and_frames"] if x["type"]=="frame"];packets=[x for x in report["packets_and_frames"] if x["type"]=="packet"]
duration=round(float(report["format"]["duration"])*1000)
assert st["codec_name"]=="h264" and st["has_b_frames"]==0 and st["width"]==r["widthPx"]==540 and st["height"]==r["heightPx"]==1200
assert len(frames)==len(packets)==r["rawFrames"]
pts=[round(float(f["best_effort_timestamp_time"])*1000000) for f in frames];assert all(a<b for a,b in zip(pts,pts[1:])) and abs(pts[-1]/1000000-r["lastPts"])<.000002
assert all(p["pts"]==p["dts"] for p in packets)
extent=max(float(p["pts_time"])+float(p.get("duration_time",0)) for p in packets)*1000;assert abs(extent-duration)<=2
md5=subprocess.check_output(["ffmpeg","-v","error","-i",str(path),"-fps_mode","passthrough","-f","framemd5","-"],text=True)
distinct=len(set(l.split(",")[-1].strip() for l in md5.splitlines() if not l.startswith("#")));assert distinct>=(1 if r["presentationOnly"] else 2)
# Preserve original native source packet presentation timestamps and the original
# final sample's genuine display duration; WebM uses only its millisecond time-base quantization.
from fractions import Fraction
tb=Fraction(st["time_base"]);assert tb==Fraction(1,90000)
nativePts=[int(f["best_effort_timestamp"]) for f in frames];nativeExtent=max(int(p["pts"])+int(p["duration"]) for p in packets)
nativeLastDuration=int(packets[-1]["duration"])
assert nativePts[-1]+nativeLastDuration==nativeExtent and nativePts[0]==0
duration=(nativeExtent*1000+45000)//90000
ms=[(t*1000+45000)//90000 for t in nativePts]+[(nativeExtent*1000+45000)//90000]
durations=[b-a for a,b in zip(ms,ms[1:])];assert min(durations)>0
def expr(lo,hi):
 if hi-lo==1:return str(durations[lo])
 mid=(lo+hi)//2
 return f'if(lt(N\\,{mid})\\,{expr(lo,mid)}\\,{expr(mid,hi)})'
ivf=out/"source.ivf";webm=out/f"flutter/{stem}.webm"
subprocess.run(["ffmpeg","-nostdin","-v","error","-y","-i",str(path),"-map","0:v:0","-an","-c:v","libvpx-vp9","-crf","24","-b:v","0","-deadline","realtime","-cpu-used","5","-row-mt","1","-threads","4","-fps_mode","passthrough","-enc_time_base","1:1000","-f","ivf",str(ivf)],check=True)
assert struct.unpack_from("<II",ivf.read_bytes(),16)==(1000,1)
def packetProbe(p):return json.loads(subprocess.check_output(["ffprobe","-v","error","-select_streams","v:0","-show_packets","-show_streams","-show_format","-show_data_hash","sha256","-of","json",str(p)]))
ipv=packetProbe(ivf)
explicit_webm(ivf,webm,ms[:-1],durations,540,1200,st,[f["flags"] for f in ipv["packets"]])
ivf.unlink();w=packetProbe(webm)
assert [(int(f["pts"]),int(f["duration"])) for f in w["packets"]]==list(zip(ms,durations))
assert [f["data_hash"] for f in ipv["packets"]]==[f["data_hash"] for f in w["packets"]]
assert abs(float(w["format"]["duration"])*1000-ms[-1])<.001
wf=json.loads(subprocess.check_output(["ffprobe","-v","error","-select_streams","v:0","-show_frames","-show_entries","frame=best_effort_timestamp","-of","json",str(webm)]))
assert [int(f["best_effort_timestamp"]) for f in wf["frames"]]==ms[:-1]
delta=max(abs(t*1000000/90000-m*1000) for t,m in zip(nativePts,ms));assert delta<=500.001
import re
sr=subprocess.run(["ffmpeg","-nostdin","-hide_banner","-i",str(path),"-i",str(webm),"-filter_complex","[0:v]settb=AVTB,setpts=N[a];[1:v]settb=AVTB,setpts=N[b];[a][b]ssim","-fps_mode","passthrough","-f","null","-"],capture_output=True,text=True,check=True)
score=float(re.findall(r"All:([0-9.]+)",sr.stderr)[-1]);assert score>=.97

# Independently reproduce approved actual native raw state and source input clock.
for phase in ("actualBeforeFrame","actualAfterFrame"):
 f=roi[phase];idx=f["rawDecodedFrameIndex"];assert abs(nativePts[idx]/90000-f["rawPtsSeconds"])<.000002
 pixels=subprocess.check_output(["ffmpeg","-nostdin","-v","error","-i",str(path),"-vf",f"select=eq(n\\,{idx})","-frames:v","1","-pix_fmt","rgb24","-f","rawvideo","-"])
 assert sha(pixels)==f["fullDecodedRgbSha256"]
clock=roi["nativeClock"];assert clock["status"]=="VERIFIED_NATIVE_ABSOLUTE_FRAME_CLOCK" and clock["nativeFrameCount"]==len(frames) and clock["nativeDuplicateClockCount"]==0
assert len(clock["nativeFrameElapsedNs"])==len(nativePts)
clockMax=max(abs((ns-clock["nativeFrameElapsedNs"][0])-t*1e9/90000) for ns,t in zip(clock["nativeFrameElapsedNs"],nativePts))
clockReported=max(abs((ns-clock["nativeFrameElapsedNs"][0])-p*1000) for ns,p in zip(clock["nativeFrameElapsedNs"],pts));assert clockReported==clock["relativePtsAgreementMaxNs"] and clockMax<=100000
# Source parser uses ffprobe microsecond timestamps (5000ns); independently rational native ticks give 5444.45ns, both under unchanged native clock 100us gate.
e=roi["inputEvents"][0];assert e["gesture"]=="vertical-drag" and e["actualInputClockBrackets"] and e["startPx"]==[270,524]
inputReceipt=e["nativeSdkReceipt"];down=int(inputReceipt["span_touch_down_elapsed_ns"]);delivery=int(inputReceipt["span_touch_down_delivery_end_elapsed_ns"]);anchor=e["actualOverlayAnchorPtsSeconds"];assert abs(anchor-(down-clock["nativeFrameElapsedNs"][0])/1e9)<1e-9
anchors=[{"gesture":"drag-start","atSeconds":anchor,"devicePointPx":e["startPx"],"deviceSizePx":[540,1200],"nativeDownElapsedNs":str(down),"nativeDownDeliveryEndElapsedNs":str(delivery),"clockAgreementMaxNs":clockMax,"source":"Native Android SDK DOWN receipt mapped by Winscope v2 recording clock; actual commanded start point only, not native path/touch compositor timing."}]
idx=roi["actualAfterFrame"]["rawDecodedFrameIndex"]
receiptUrl="https://github.com/rsmp15/span/blob/410aea6828672404451fa4a18dcbfc1cc030f90f/packages/flutter/example/tool/rerecord-review/scroll-shadow-dark-alternate-receipt.json"
observed={"frameIndex":idx,"sourcePtsTicks":nativePts[idx],"sourceTimeBase":"1/90000","state":roi["actualObservedTransition"],"originalManifestQualified":False,"sourceReceiptUrl":receiptUrl,"sourceReceiptSha256":sha(receiptBytes)}
diagnostics=[("first",0),("last",len(frames)-1)]+([("observed-state",observed["frameIndex"])] if observed else [])
for label,i in diagnostics:
 dest=out/"evidence"/f"{stem}-decoded-{label}.png"
 subprocess.run(["ffmpeg","-nostdin","-v","error","-y","-i",str(path),"-vf",f"select=eq(n\\,{i}),zscale=w=120:h=260:transfer=bt709,format=gbrp","-frames:v","1",str(dest)],check=True)
 # Diagnostic only: reference is same source BT.709 transfer RGB. Preserve decoded PNG pixel bytes; remove ancillary color tags so the browser does not apply an extra image-only transform when comparing with decoded video canvas pixels.
 png=dest.read_bytes();parts=[png[:8]];pos=8
 while pos<len(png):
  n,k=struct.unpack_from(">I4s",png,pos);end=pos+12+n
  if 65<=k[0]<=90:parts.append(png[pos:end])
  pos=end
 assert pos==len(png);dest.write_bytes(b"".join(parts))
nativeExtentProof={"sourceTimeBase":"1/90000","nativePtsTicks":nativePts,"nativeFinalSampleDurationTicks":nativeLastDuration,"nativeExtentTicks":nativeExtent,"webmPresentationPtsMs":ms[:-1],"webmPresentationDurationMs":durations}
webmMeta={"file":f"flutter/{stem}.webm","sha256":sha(webm.read_bytes()),"bytes":webm.stat().st_size,"durationMs":ms[-1],"codec":"vp9","width":540,"height":1200,"purpose":"compatibility","timelineVerification":{"frameCount":len(frames),"maxTimestampDeltaUs":round(delta)},"ssim":score,"sourceSha256":r["sha256"]}

assert int(st["duration_ts"])==nativeExtent
impl=roi["sourceCommit"];run="https://github.com/rsmp15/span/actions/runs/"+roi["sourceRun"];base="https://github.com/rsmp15/span/blob/"+impl+"/packages/flutter/"
device={"platform":"android","name":"Pixel 7 Android emulator (API35; 540×1200 capture override)","osVersion":"15 (API 35)","simulator":True}
before="Actual native Scroll items 1–6 visible";after="Actual native Scroll items 15–20 visible; planned exact item7 was not final"
proof={"campaign":"native-dual-theme-rerecord-2026-12-27","theme":"dark","actualThemeConfiguration":"Actual native gallery dark route, source color tokens and real decoded dark content","actualAppearanceVerification":"Original dark native route, actual before/after screenshots and all59 decoded theme frames independently verified; actual farther scroll items1–6→15–20, original planned-item7 manifest remains false. No color filtering.","beforeSha256":roi["beforePngSha256"],"afterSha256":roi["afterPngSha256"],"implementationSourceUrl":base+"lib/src/containers.dart","exampleSourceUrl":base+"example/lib/containers_demo.dart","actualInputAnchors":anchors,"observedStateFrame":observed}
details={"assertedBefore":before,"assertedAfter":after,"beforeSha256":proof["beforeSha256"],"afterSha256":proof["afterSha256"],"artifactId":roi["artifactId"],"artifactSha256":roi["artifactZipSha256"],"artifactUrl":run+"/artifacts/"+str(roi["artifactId"]),"originalArtifactId":roi["artifactId"],"originalArtifactSha256":roi["artifactZipSha256"],"originalArtifactUrl":run+"/artifacts/"+str(roi["artifactId"]),"captureHarnessCommit":roi["captureHarnessCommit"],"apkSourceRun":"52050589918","apkSha256":roi["sourceApkSha256"],"nativePresentationExtent":nativeExtentProof,"recording":{"method":"Original actual native Android screenrecord H.264, unchanged VFR, no interpolation, retiming, or artificial hold; independently reviewed alternate true scroll outcome","nativeSourceDurationMs":duration,"normalizedDurationMs":duration,"timelineScale":1,"finalFrameHoldMs":0,"distinctDecodedFrames":distinct,"encodedBFrames":0,"originalPresentationFrameCount":len(frames),"maxOriginalPresentationPtsErrorMs":0,"maxSampleTimestampErrorMs":None}}
v={"componentId":cid,"framework":"flutter","file":f"flutter/{stem}.mp4","sourceCommit":roi["captureHarnessCommit"],"implementationCommit":impl,"sourceRun":run,"device":device,"interaction":"Fresh actual native dark environment: "+before+" → "+after+". Original manifest remains false; actual alternate state separately approved.","durationMs":duration,"width":540,"height":1200,"bytes":len(data),"sha256":sha(data),"theme":"dark","themeRecapture":proof,"captureDetails":details,"webm":webmMeta}
(out/"manifest.json").write_text(json.dumps({"schemaVersion":1,"themeVideos":[v]},indent=2)+"\n")
print("Strict actual native alternate scroll capture qualified",duration,len(frames),distinct,round(delta),score)
