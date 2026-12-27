"""Fresh independently reviewed actual Flutter native theme captures; unchanged H.264 and exact WebM presentation sample extent."""
import json,hashlib,pathlib,sys,zipfile,subprocess,struct
config=json.loads(pathlib.Path(sys.argv[1]).read_text());archive=pathlib.Path(sys.argv[2]);out=pathlib.Path(sys.argv[3])
sha=lambda b:hashlib.sha256(b).hexdigest()
assert sha(archive.read_bytes())==config["artifactSha256"]
z=zipfile.ZipFile(archive);raw=json.loads(z.read("manifest.json"))
assert raw["theme"]==config["theme"] and raw["sourceCommit"]==config["sourceCommit"] and raw["captureHarnessCommit"]==config["captureHarnessCommit"]
(out/"flutter").mkdir(parents=True,exist_ok=True);(out/"diagnostics").mkdir(exist_ok=True);(out/"evidence").mkdir(exist_ok=True)
run=f"https://github.com/rsmp15/span/actions/runs/{config['sourceRun']}"
device={"platform":"android","name":"Pixel 7 Android emulator (API35; 540×1200 capture override)","osVersion":"15 (API 35)","simulator":True}
# Explicit WebM/Matroska BlockDuration mux of already encoded original-sample VP9 payloads.
# No re-encoding, interpolation or timing changes: every input encoded payload and rounded PTS is copied.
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

videos=[]
for r in raw["results"]:
 cid=r["componentId"];theme=r["theme"];stem=cid+"."+theme
 if cid not in config["ids"]:continue
 roi_config=config["roiReceipts"].get(cid);roi=json.loads(roi_config["content"]) if roi_config else None
 assert (r.get("qualified") is True and roi is None) or (r.get("qualified") is False and roi is not None and roi["qualifiedIndependentReviewCandidate"] and not roi["originalManifestQualified"])
 assert cid in config["ids"] and theme==config["theme"] and r["sourceCommit"]==config["sourceCommit"] and r["sourceRun"]==config["sourceRun"] and r["sourceApkSha256"]==config["apkSha256"] and r["fixture"]=="actual-source-gallery-route" and r["captureHarnessCommit"]==config["captureHarnessCommit"]
 assert r["actualStateEndpointsPassed"] and r["nativeLaunchMarker"]==f"SPAN_NATIVE_CAPTURE_ROUTE {cid} {theme} registry=133" and r["initialRouteMarkerObserved"] is True and r["actualOsNightMode"]==("Night mode: yes" if theme=="dark" else "Night mode: no") and r["apkCaptureSourceCommit"]==config["apkCaptureSourceCommit"] and r["apkSourceRun"]==config["apkSourceRun"]
 v=r["visualQualification"];assert v["themeEveryDecodedFrame"] and v["actualDecodedThemeFrames"]=={theme:r["rawFrames"]}
 if roi:
  assert not v["visualStateQualified"] and roi["rawVideoSha256"]==r["sha256"] and roi["artifactId"]==config["artifactId"] and roi["artifactZipSha256"]==config["artifactSha256"] and roi["beforePngSha256"]==r["before"]["sha256"] and roi["afterPngSha256"]==r["after"]["sha256"] and roi["beforeXmlSha256"]==sha(z.read(r["before"]["xml"])) and roi["afterXmlSha256"]==sha(z.read(r["after"]["xml"])) and roi["rawFrames"]==r["rawFrames"] and roi["actualDecodedThemeEveryFrame"] and roi["sourceCommit"]==r["sourceCommit"] and roi["captureHarnessCommit"]==r["captureHarnessCommit"]
  receipt_bytes=roi_config["content"].encode();assert hashlib.sha1(b"blob "+str(len(receipt_bytes)).encode()+b"\x00"+receipt_bytes).hexdigest()==roi_config["blob"];(out/"diagnostics"/f"{stem}-roi-receipt.json").write_bytes(receipt_bytes)
 elif r["presentationOnly"]:assert v["visualStateQualified"] and not r["inputEvents"]
 else:assert v["actualBeforeVisualSeen"] and v["actualAfterVisualSeen"] and v["visualStateQualified"]
 for im in [r["before"],r["after"],r["initialRoute"]]:
  data=z.read(im["file"]);assert sha(data)==im["sha256"] and data[:8]==b"\x89PNG\r\n\x1a\n" and struct.unpack(">II",data[16:24])==(540,1200) and im["themePixelEvidence"]["themeDecoded"]==theme
  (out/"diagnostics"/im["file"]).write_bytes(data);(out/"diagnostics"/im["xml"]).write_bytes(z.read(im["xml"]))
 rel=f"flutter/{stem}.mp4";path=out/rel;data=z.read(r["video"]);assert sha(data)==r["sha256"];path.write_bytes(data)
 clockfile=f"{cid}-{theme}-winscope.json";clock=json.loads(z.read(clockfile));assert clock["status"]=="VERIFIED_NATIVE_ABSOLUTE_FRAME_CLOCK" and clock["relativePtsAgreementMaxNs"]<=100000 and clock["nativeDuplicateClockCount"]==0 and clock["nativeFrameCount"]==r["rawFrames"]
 anchors=[]
 for e in r["inputEvents"]:
  if not e.get("nativeSdkReceipt") or not e.get("actualInputClockBrackets") or e.get("actualOverlayAnchorPtsSeconds") is None:continue
  picker=e["gesture"]=="picker"
  if picker:
   # Only this exact source-approved actual SDK filename tap, NOT the later ADB completion.
   assert cid=="chat-attachment" and theme=="dark" and r["sha256"]=="2fb592fb91c8dcb611507a6124981208d92d9a2c3cf0e5e25ddd0bf5dc58b547"
   assert e["targetActualNode"]["text"]=="Span-demo.txt" and e["targetActualNode"]["package"]=="com.google.android.documentsui" and e["actualClickableFilenameParent"]["clickable"]=="true"
   assert e["actualOverlayAnchorPtsSeconds"]==14.112358777 and e["startPx"]==[156,567]
   assert any(x.get("nativeInputClock")=="unavailable for actual ADB fallback title tap" for x in e.get("navigationReceipts",[]))
  else:assert e["gesture"] in ("tap","text","drag","hold-drag","vertical-drag")
  receipt=e["nativeSdkReceipt"];down=int(receipt["span_touch_down_elapsed_ns"]);delivery=int(receipt["span_touch_down_delivery_end_elapsed_ns"]);anchor=e["actualOverlayAnchorPtsSeconds"];assert abs(anchor-(r["firstPts"]+(down-clock["nativeFrameElapsedNs"][0])/1e9))<.00000001 and 0<=anchor<=r["lastPts"] and delivery>=down
  anchorKind="tap" if picker else {"tap":"tap","text":"focus-tap","drag":"drag-start","hold-drag":"hold-drag-start","vertical-drag":"drag-start"}[e["gesture"]]
  anchors.append({"gesture":anchorKind,"atSeconds":anchor,"devicePointPx":e["startPx"],"deviceSizePx":[540,1200],"nativeDownElapsedNs":str(down),"nativeDownDeliveryEndElapsedNs":str(delivery),"clockAgreementMaxNs":clock["relativePtsAgreementMaxNs"],"source":("Actual SDK filename title tap receipt mapped by Winscope v2; later actual ADB fallback completed selection, no exact native marker or causal claim for that fallback." if picker else "Native Android SDK DOWN receipt mapped by Winscope v2 recording clock; only actual focus/start location, no compositor onset, native drag trajectory or ADB key timing inferred.")})
 for name in [clockfile,f"{cid}-{theme}-input.json",f"{cid}-{theme}-ffprobe.json"]:(out/"diagnostics"/name).write_bytes(z.read(name))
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
 observed=None
 if roi:
  for phase in ("actualBeforeFrame","actualAfterFrame"):
   f=roi[phase];idx=f["rawDecodedFrameIndex"];assert abs(nativePts[idx]/90000-f["rawPtsSeconds"])<.000002
   pixels=subprocess.check_output(["ffmpeg","-nostdin","-v","error","-i",str(path),"-vf",f"select=eq(n\\,{idx})","-frames:v","1","-pix_fmt","rgb24","-f","rawvideo","-"])
   assert sha(pixels)==f["fullDecodedRgbSha256"]
  idx=roi["actualAfterFrame"]["rawDecodedFrameIndex"]
  observed={"frameIndex":idx,"sourcePtsTicks":nativePts[idx],"sourceTimeBase":"1/90000","state":roi["actualExpectedStatus"],"originalManifestQualified":False,"sourceReceiptUrl":f"https://github.com/rsmp15/span/blob/{roi_config['ref']}/{roi_config['path']}","sourceReceiptSha256":sha(roi_config["content"].encode())}
 elif not r["presentationOnly"]:
  distances=v["frameDistances"];assert len(distances)==len(frames)
  idx=min((j for j,f in enumerate(distances) if f["beforeDistance"]-f["afterDistance"]>2),key=lambda j:distances[j]["afterDistance"])
  observed={"frameIndex":idx,"sourcePtsTicks":nativePts[idx],"sourceTimeBase":"1/90000","state":", ".join(json.dumps(a["requested"],ensure_ascii=False,separators=(",",":")) for a in r["actualAfter"]),"originalManifestQualified":True}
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

 assert st["duration_ts"]==nativeExtent or int(st["duration_ts"])==nativeExtent
 before=", ".join(json.dumps(a["requested"],ensure_ascii=False,separators=(",",":")) for a in r["actualBefore"])
 after=", ".join(json.dumps(a["requested"],ensure_ascii=False,separators=(",",":")) for a in r["actualAfter"])
 impl=config["sourceCommit"];base=f"https://github.com/rsmp15/span";source_paths=config["sourcePaths"][cid];proof={"campaign":"native-dual-theme-rerecord-2026-12-27","theme":theme,"actualThemeConfiguration":r["themeSource"]+"; actual "+r["rendererTier"],"actualAppearanceVerification":f"Original native before/after and all {r['rawFrames']} decoded video frames verified {theme}; actual gallery route and state endpoints passed. No color filtering.","beforeSha256":r["before"]["sha256"],"afterSha256":r["after"]["sha256"],"implementationSourceUrl":f"{base}/blob/{impl}/packages/flutter/"+source_paths["impl"],"exampleSourceUrl":f"{base}/blob/{impl}/packages/flutter/"+source_paths["example"],"actualInputAnchors":anchors}
 if r["presentationOnly"]:proof["presentationOnly"]=True;proof["actualAppearanceVerification"]=f"Actual native {theme} layout presentation, native route marker and all {r['rawFrames']} decoded theme frames verified. No interaction or changed state is asserted."
 if observed:proof["observedStateFrame"]=observed
 details={"assertedBefore":before,"assertedAfter":after,"beforeSha256":proof["beforeSha256"],"afterSha256":proof["afterSha256"],"artifactId":config["artifactId"],"artifactSha256":config["artifactSha256"],"artifactUrl":f"{run}/artifacts/{config['artifactId']}","originalArtifactId":config["artifactId"],"originalArtifactSha256":config["artifactSha256"],"originalArtifactUrl":f"{run}/artifacts/{config['artifactId']}","captureHarnessCommit":r["captureHarnessCommit"],"apkSourceRun":config["apkSourceRun"],"apkSha256":config["apkSha256"],"nativePresentationExtent":nativeExtentProof,"recording":{"method":"Original actual native Android screenrecord H.264, unchanged VFR, no frame interpolation, retiming, or artificial hold","nativeSourceDurationMs":duration,"normalizedDurationMs":duration,"timelineScale":1,"finalFrameHoldMs":0,"distinctDecodedFrames":distinct,"encodedBFrames":0,"originalPresentationFrameCount":len(frames),"maxOriginalPresentationPtsErrorMs":0,"maxSampleTimestampErrorMs":None}}
 videos.append({"componentId":cid,"framework":"flutter","file":rel,"sourceCommit":r["captureHarnessCommit"],"implementationCommit":impl,"sourceRun":run,"device":device,"interaction":(f"Native example presentation in actual {theme} environment; no gesture or changed state asserted. {r['presentationReason']}" if r["presentationOnly"] else f"Fresh actual native {theme} environment: {before} → {after}. Renderer: {r['rendererTier']}." + (" Actual SDK filename tap was an attempt; later observed ADB fallback completed selection without exact native timestamp." if r["sha256"]=="2fb592fb91c8dcb611507a6124981208d92d9a2c3cf0e5e25ddd0bf5dc58b547" else "")),"durationMs":duration,"width":540,"height":1200,"bytes":len(data),"sha256":r["sha256"],"theme":theme,"themeRecapture":proof,"captureDetails":details,"webm":webmMeta})
assert sorted(v["componentId"] for v in videos)==sorted(config["ids"])
(out/"manifest.json").write_text(json.dumps({"schemaVersion":1,"themeVideos":videos},indent=2)+"\n")
(out/"source-manifest.json").write_text(json.dumps(raw,indent=2)+"\n")
print("Qualified fresh actual native recordings",len(videos))
