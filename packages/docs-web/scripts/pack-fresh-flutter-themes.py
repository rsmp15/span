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
videos=[]
for r in raw["results"]:
 if not r.get("qualified"):continue
 cid=r["componentId"];theme=r["theme"];stem=cid+"."+theme
 assert cid in config["ids"] and theme==config["theme"] and r["sourceCommit"]==config["sourceCommit"] and r["sourceRun"]==config["sourceRun"] and r["sourceApkSha256"]==config["apkSha256"] and r["fixture"]=="actual-source-gallery-route" and r["captureHarnessCommit"]==config["captureHarnessCommit"]
 assert r["actualStateEndpointsPassed"] and r["nativeLaunchMarker"]==f"SPAN_NATIVE_CAPTURE_ROUTE {cid} {theme} registry=133"
 v=r["visualQualification"];assert v["themeEveryDecodedFrame"] and v["actualDecodedThemeFrames"]=={theme:r["rawFrames"]} and v["actualBeforeVisualSeen"] and v["actualAfterVisualSeen"] and v["visualStateQualified"]
 for im in [r["before"],r["after"]]:
  data=z.read(im["file"]);assert sha(data)==im["sha256"] and data[:8]==b"\x89PNG\r\n\x1a\n" and struct.unpack(">II",data[16:24])==(540,1200) and im["themePixelEvidence"]["themeDecoded"]==theme
  (out/"diagnostics"/im["file"]).write_bytes(data);(out/"diagnostics"/im["xml"]).write_bytes(z.read(im["xml"]))
 rel=f"flutter/{stem}.mp4";path=out/rel;data=z.read(r["video"]);assert sha(data)==r["sha256"];path.write_bytes(data)
 clockfile=f"{cid}-{theme}-winscope.json";clock=json.loads(z.read(clockfile));assert clock["status"]=="VERIFIED_NATIVE_ABSOLUTE_FRAME_CLOCK" and clock["relativePtsAgreementMaxNs"]<=100000 and clock["nativeDuplicateClockCount"]==0 and clock["nativeFrameCount"]==r["rawFrames"]
 anchors=[]
 for e in r["inputEvents"]:
  assert e["actualInputClockBrackets"] and e["gesture"]=="tap" and e["actualOverlayAnchorPtsSeconds"] is not None
  receipt=e["nativeSdkReceipt"];down=int(receipt["span_touch_down_elapsed_ns"]);delivery=int(receipt["span_touch_down_delivery_end_elapsed_ns"]);anchor=e["actualOverlayAnchorPtsSeconds"];assert abs(anchor-(r["firstPts"]+(down-clock["nativeFrameElapsedNs"][0])/1e9))<.00000001 and 0<=anchor<=r["lastPts"] and delivery>=down
  anchors.append({"gesture":"tap","atSeconds":anchor,"devicePointPx":e["startPx"],"deviceSizePx":[540,1200],"nativeDownElapsedNs":str(down),"nativeDownDeliveryEndElapsedNs":str(delivery),"clockAgreementMaxNs":clock["relativePtsAgreementMaxNs"],"source":"Native Android SDK input receipt mapped by Winscope v2 recording clock; dispatch receipt is not compositor touch onset"})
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
 distinct=len(set(l.split(",")[-1].strip() for l in md5.splitlines() if not l.startswith("#")));assert distinct>=2
 # Preserve original native source packet presentation timestamps and the original
 # final sample's genuine display duration; WebM uses only its millisecond time-base quantization.
 from fractions import Fraction
 tb=Fraction(st["time_base"]);assert tb==Fraction(1,90000)
 nativePts=[int(f["best_effort_timestamp"]) for f in frames];nativeExtent=max(int(p["pts"])+int(p["duration"]) for p in packets)
 nativeLastDuration=int(packets[-1]["duration"])
 assert nativePts[-1]+nativeLastDuration==nativeExtent and nativePts[0]==0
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
 subprocess.run(["ffmpeg","-nostdin","-v","error","-y","-i",str(ivf),"-map","0:v:0","-c:v","copy","-bsf:v","setts=duration="+expr(0,len(durations)),str(webm)],check=True)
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
 for label,i in [("first",0),("last",len(frames)-1)]:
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
 impl=config["sourceCommit"];base=f"https://github.com/rsmp15/span";proof={"campaign":"native-dual-theme-rerecord-2026-12-27","theme":theme,"actualThemeConfiguration":r["themeSource"]+"; actual "+r["rendererTier"],"actualAppearanceVerification":f"Original native before/after and all {r['rawFrames']} decoded video frames verified {theme}; actual gallery route and state endpoints passed. No color filtering.","beforeSha256":r["before"]["sha256"],"afterSha256":r["after"]["sha256"],"implementationSourceUrl":f"{base}/blob/{impl}/packages/flutter/lib/src/"+("beui_actions.dart" if cid=="motion-button" else "beui_fidelity.dart" if cid=="motion-checkbox" else "glass.dart" if cid.startswith("glass-") else "containers.dart" if cid=="accordion" else "controls.dart"),"exampleSourceUrl":f"{base}/blob/{impl}/packages/flutter/"+("lib/src/motion.dart" if cid.startswith("motion-") else "example/lib/glass_demo.dart" if cid.startswith("glass-") else "example/lib/containers_demo.dart" if cid=="accordion" else "example/lib/controls_demo.dart"),"actualInputAnchors":anchors}
 details={"assertedBefore":before,"assertedAfter":after,"beforeSha256":proof["beforeSha256"],"afterSha256":proof["afterSha256"],"artifactId":config["artifactId"],"artifactSha256":config["artifactSha256"],"artifactUrl":f"{run}/artifacts/{config['artifactId']}","originalArtifactId":config["artifactId"],"originalArtifactSha256":config["artifactSha256"],"originalArtifactUrl":f"{run}/artifacts/{config['artifactId']}","captureHarnessCommit":r["captureHarnessCommit"],"apkSourceRun":config["sourceRun"],"apkSha256":config["apkSha256"],"nativePresentationExtent":nativeExtentProof,"recording":{"method":"Original actual native Android screenrecord H.264, unchanged VFR, no frame interpolation, retiming, or artificial hold","nativeSourceDurationMs":duration,"normalizedDurationMs":duration,"timelineScale":1,"finalFrameHoldMs":0,"distinctDecodedFrames":distinct,"encodedBFrames":0,"originalPresentationFrameCount":len(frames),"maxOriginalPresentationPtsErrorMs":0,"maxSampleTimestampErrorMs":None}}
 videos.append({"componentId":cid,"framework":"flutter","file":rel,"sourceCommit":r["captureHarnessCommit"],"implementationCommit":impl,"sourceRun":run,"device":device,"interaction":f"Fresh actual native {theme} environment: {before} → {after}. Renderer: {r['rendererTier']}.","durationMs":duration,"width":540,"height":1200,"bytes":len(data),"sha256":r["sha256"],"theme":theme,"themeRecapture":proof,"captureDetails":details,"webm":webmMeta})
assert sorted(v["componentId"] for v in videos)==sorted(config["ids"])
(out/"manifest.json").write_text(json.dumps({"schemaVersion":1,"themeVideos":videos},indent=2)+"\n")
(out/"source-manifest.json").write_text(json.dumps(raw,indent=2)+"\n")
print("Qualified fresh actual native recordings",len(videos))
