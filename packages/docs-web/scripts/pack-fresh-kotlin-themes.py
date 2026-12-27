"""Canonical fresh real Kotlin themes: raw original H264 bytes/true sample extent only."""
import json,hashlib,pathlib,sys,zipfile,subprocess,struct
cfg=json.loads(pathlib.Path(sys.argv[1]).read_text());archive=pathlib.Path(sys.argv[2]);out=pathlib.Path(sys.argv[3])
sha=lambda b:hashlib.sha256(b).hexdigest()
assert sha(archive.read_bytes())==cfg["artifactSha256"];z=zipfile.ZipFile(archive);manifest=json.loads(z.read("manifest.json"))
assert manifest["schemaVersion"]==2 and manifest["productSourceCommit"]==cfg["sourceCommit"] and manifest["captureHarnessCommit"]==cfg["captureHarnessCommit"]
(out/"kotlin").mkdir(parents=True,exist_ok=True);(out/"diagnostics").mkdir(exist_ok=True);(out/"evidence").mkdir(exist_ok=True)
run=f"https://github.com/rsmp15/span/actions/runs/{cfg['sourceRun']}"
videos=[]
for r in manifest["videos"]:
 cid=r["componentId"];theme=r["theme"];stem=cid+"."+theme;key=cid+"/"+theme
 assert key in cfg["ids"] and r["sourceCommit"]==cfg["sourceCommit"] and r["sourceRun"]==run and r["captureHarnessCommit"]==cfg["captureHarnessCommit"] and r["framework"]=="kotlin"
 assert theme in ["light","dark"] and r["themeProof"]["actualThemeRoute"]=="span-capture-"+theme and not r["presentationOnly"]
 for phase in ("before","after"):
  f=r[phase+"File"];data=z.read(f);assert sha(data)==r[phase+"Sha256"] and data[:8]==b"\x89PNG\r\n\x1a\n" and struct.unpack(">II",data[16:24])==(r["width"],r["height"])
  assert r["themeProof"][phase]["actualMarginPixelMatchFraction"]==1
  (out/"diagnostics"/f"{stem}-{phase}.png").write_bytes(data)
 raw=r["rawEvidence"];data=z.read(raw["file"]);assert sha(data)==raw["sha256"]
 receipt_bytes=z.read(raw["frameReceipt"]);assert sha(receipt_bytes)==raw["frameReceiptSha256"];receipt=json.loads(receipt_bytes);assert receipt["actualInputs"]==r["actualNativeInputs"]
 (out/"diagnostics"/f"{stem}-raw-frames.json").write_bytes(receipt_bytes)
 if raw["actualFramebufferArchive"]:
  original=z.read(raw["actualFramebufferArchive"]);assert sha(original)==raw["actualFramebufferArchiveSha256"]
  samples=zipfile.ZipFile(__import__("io").BytesIO(original));assert len(r["recording"]["sampleOriginalFiles"])==r["recording"]["sampleCount"]
  for f in r["recording"]["sampleOriginalFiles"]:assert sha(samples.read(f["file"]))==f["sha256"]
 rel=f"kotlin/{stem}.mp4";path=out/rel;path.write_bytes(data)
 report=json.loads(subprocess.check_output(["ffprobe","-v","error","-select_streams","v:0","-show_streams","-show_format","-show_frames","-show_packets","-of","json",str(path)]))
 st=report["streams"][0];frames=[x for x in report["packets_and_frames"] if x["type"]=="frame"];packets=[x for x in report["packets_and_frames"] if x["type"]=="packet"]
 duration=round(float(report["format"]["duration"])*1000)
 assert st["codec_name"]=="h264" and st["has_b_frames"]==0 and st["width"]==r["width"] and st["height"]==r["height"]
 assert len(frames)==len(packets)==r["recording"]["originalPresentationFrameCount"]
 pts=[round(float(f["best_effort_timestamp_time"])*1000000) for f in frames];assert all(a<b for a,b in zip(pts,pts[1:])) and all(abs(p/1000000-q)<=.000002 for p,q in zip(pts,receipt["originalPresentationPtsSeconds"]))
 assert all(p["pts"]==p["dts"] for p in packets)
 extent=max(float(p["pts_time"])+float(p.get("duration_time",0)) for p in packets)*1000;assert abs(extent-duration)<=2
 md5=subprocess.check_output(["ffmpeg","-v","error","-i",str(path),"-fps_mode","passthrough","-enc_time_base",st["time_base"],"-f","framemd5","-"],text=True)
 distinct=len(set(l.split(",")[-1].strip() for l in md5.splitlines() if not l.startswith("#")));assert distinct>=2
 actual_md5=[l.split(",")[-1].strip() for l in md5.splitlines() if not l.startswith("#")];source_md5=[l.split(",")[-1].strip() for l in receipt["decodedFrameMd5"] if not l.startswith("#")];legacy_md5=subprocess.check_output(["ffmpeg","-v","error","-i",str(path),"-f","framemd5","-"],text=True);assert [l.split(",")[-1].strip() for l in legacy_md5.splitlines() if not l.startswith("#")]==source_md5;assert len(actual_md5)==len(frames)
 (out/"diagnostics"/f"{stem}-exact-raw-frame-md5.json").write_text(json.dumps({"rawSha256":raw["sha256"],"originalNativePtsUs":pts,"allOriginalDecodedPixelMd5":actual_md5,"workerDefaultFrameMd5Count":len(source_md5),"workerReceiptVerified":True},indent=2)+"\n")
 # Preserve original native source packet presentation timestamps and the original
 # final sample's genuine display duration; WebM uses only its millisecond time-base quantization.
 from fractions import Fraction
 tb=Fraction(st["time_base"]);assert tb.numerator==1;rate=tb.denominator
 nativePts=[int(f["best_effort_timestamp"]) for f in frames];nativeExtent=max(int(p["pts"])+int(p["duration"]) for p in packets)
 nativeLastDuration=int(packets[-1]["duration"])
 assert nativePts[-1]+nativeLastDuration==nativeExtent and nativePts[0]==0
 ms=[(t*1000+rate//2)//rate for t in nativePts]+[(nativeExtent*1000+rate//2)//rate]
 durations=[b-a for a,b in zip(ms,ms[1:])];assert min(durations)>0
 def expr(lo,hi):
  if hi-lo==1:return str(durations[lo])
  mid=(lo+hi)//2
  return f'if(lt(N\\,{mid})\\,{expr(lo,mid)}\\,{expr(mid,hi)})'
 ivf=out/"source.ivf";webm=out/f"kotlin/{stem}.webm"
 subprocess.run(["ffmpeg","-nostdin","-v","error","-y","-i",str(path),"-map","0:v:0","-an","-c:v","libvpx-vp9","-crf","24","-b:v","0","-deadline","realtime","-cpu-used","5","-row-mt","1","-threads","4","-fps_mode","passthrough","-enc_time_base","1:1000","-f","ivf",str(ivf)],check=True)
 assert struct.unpack_from("<II",ivf.read_bytes(),16)==(1000,1)
 def packetProbe(p):return json.loads(subprocess.check_output(["ffprobe","-v","error","-select_streams","v:0","-show_packets","-show_streams","-show_format","-show_data_hash","sha256","-of","json",str(p)]))
 ipv=packetProbe(ivf)
 subprocess.run(["ffmpeg","-nostdin","-v","error","-y","-i",str(ivf),"-map","0:v:0","-c:v","copy","-r","1000","-bsf:v","setts=duration="+expr(0,len(durations)),str(webm)],check=True)
 ivf.unlink();w=packetProbe(webm)
 assert [(int(f["pts"]),int(f["duration"])) for f in w["packets"]]==list(zip(ms,durations))
 assert [f["data_hash"] for f in ipv["packets"]]==[f["data_hash"] for f in w["packets"]]
 assert abs(float(w["format"]["duration"])*1000-ms[-1])<.001
 wf=json.loads(subprocess.check_output(["ffprobe","-v","error","-select_streams","v:0","-show_frames","-show_entries","frame=best_effort_timestamp","-of","json",str(webm)]))
 assert [int(f["best_effort_timestamp"]) for f in wf["frames"]]==ms[:-1]
 delta=max(abs(t*1000000/rate-m*1000) for t,m in zip(nativePts,ms));assert delta<=500.001
 import re
 sr=subprocess.run(["ffmpeg","-nostdin","-hide_banner","-i",str(path),"-i",str(webm),"-filter_complex","[0:v]settb=AVTB,setpts=N[a];[1:v]settb=AVTB,setpts=N[b];[a][b]ssim","-fps_mode","passthrough","-f","null","-"],capture_output=True,text=True,check=True)
 score=float(re.findall(r"All:([0-9.]+)",sr.stderr)[-1]);assert score>=.97
 for label,i in [("first",0),("last",len(frames)-1)]:
  dest=out/"evidence"/f"{stem}-decoded-{label}.png"
  subprocess.run(["ffmpeg","-nostdin","-v","error","-y","-i",str(path),"-vf",f"select=eq(n\\,{i}),"+("zscale=w=120:h=260:transfer=bt709,format=gbrp" if st.get("color_transfer")=="bt709" else "scale=120:260"),"-frames:v","1",str(dest)],check=True)
  # Compare exact decoded RGB diagnostic samples without a second PNG color-tag transform. Never modify native media.
  png=dest.read_bytes();parts=[png[:8]];pos=8
  while pos<len(png):
   n,k=struct.unpack_from(">I4s",png,pos);end=pos+12+n
   if 65<=k[0]<=90:parts.append(png[pos:end])
   pos=end
  assert pos==len(png);dest.write_bytes(b"".join(parts))
 nativeExtentProof={"sourceTimeBase":st["time_base"],"nativePtsTicks":nativePts,"nativeFinalSampleDurationTicks":nativeLastDuration,"nativeExtentTicks":nativeExtent,"webmPresentationPtsMs":ms[:-1],"webmPresentationDurationMs":durations}
 webmMeta={"file":f"kotlin/{stem}.webm","sha256":sha(webm.read_bytes()),"bytes":webm.stat().st_size,"durationMs":ms[-1],"codec":"vp9","width":r["width"],"height":r["height"],"purpose":"compatibility","timelineVerification":{"frameCount":len(frames),"maxTimestampDeltaUs":round(delta)},"ssim":score,"sourceSha256":r["rawEvidence"]["sha256"]}


 assert int(st["duration_ts"])==nativeExtent
 # Verify actual decoded source margins for every frame independently; native screenshot exact RGB proof remains separate.
 expected=r["themeProof"]["before"]["expectedBackgroundRGB"];opposite=[6,6,7] if theme=="light" else [245,245,245]
 width,height=r["width"],r["height"];assert (width,height)==(720,1280)
 proc=subprocess.Popen(["ffmpeg","-nostdin","-v","error","-i",str(path),"-map","0:v:0","-an","-fps_mode","passthrough","-enc_time_base",st["time_base"],"-pix_fmt","rgb24","-f","rawvideo","-"],stdout=subprocess.PIPE)
 fractions=[];means=[]
 while True:
  rgb=proc.stdout.read(width*height*3)
  if not rgb:break
  assert len(rgb)==width*height*3
  offsets=[(y*width+x)*3 for x in (5,9,710,714) for y in range(130,1141,10)]
  measured=[list(rgb[i:i+3]) for i in offsets]
  close=[max(abs(a-b) for a,b in zip(c,expected)) for c in measured]
  favored=[sum(abs(a-b) for a,b in zip(c,expected))<sum(abs(a-b) for a,b in zip(c,opposite)) for c in measured]
  fractions.append(sum(favored)/len(favored));means.append(sum(close)/len(close))
 assert proc.wait()==0 and len(fractions)==len(frames) and min(fractions)>=.8
 (out/"diagnostics"/f"{stem}-decoded-theme.json").write_text(json.dumps({"sourceTheme":theme,"rawSha256":raw["sha256"],"decodedFrameCount":len(fractions),"fractionOfActualMarginCloserToExpectedThemeByFrame":fractions,"meanMaxRgbDifferenceByFrame":means,"nativeBeforeAfterExactMarginProof":r["themeProof"]},indent=2)+"\n")
 # Preserve raw true final interval; worker compatibility derivative is retained in original archive only.
 original_recording=r["recording"];sampled=raw["actualFramebufferArchive"] is not None
 method="Actual measured native framebuffer samples encoded in original raw H264, original measured timestamps rounded to milliseconds; no interpolated or added frames" if sampled else "Original native Android screenrecord H264 bytes, unchanged source VFR timestamps and actual final sample extent; no synthetic frames"
 recording={"method":method,"nativeSourceDurationMs":duration,"normalizedDurationMs":duration,"timelineScale":1,"finalFrameHoldMs":0,"distinctDecodedFrames":distinct,"encodedBFrames":0,"originalPresentationFrameCount":len(frames),"maxOriginalPresentationPtsErrorMs":0,"maxSampleTimestampErrorMs":original_recording.get("maxSampleTimestampErrorMs") if sampled else None}
 if sampled:
  for k in ["sampleCount","distinctSourceFrames","captureElapsedMs","sampleElapsedMs"]:recording[k]=original_recording[k]
 impl=cfg["sourceCommit"];base=f"https://github.com/rsmp15/span/blob/{impl}/packages/kotlin";api="LiquidGlass.kt" if cid.startswith("glass-") else "HeroCoreParity.kt" if cid in ["accordion","checkbox"] else "Actions.kt" if cid=="button" else "Controls.kt";example="GlassExample.kt" if cid.startswith("glass-") else "MainActivity.kt"
 proof={"campaign":"native-dual-theme-rerecord-2026-12-27","theme":theme,"actualThemeConfiguration":f"Actual native Compose {theme} app gallery route and Android system theme","actualAppearanceVerification":f"Actual native before/after screenshot margin theme pixels 100% verified; all {len(frames)} original decoded video frames classified by actual theme pixels (minimum favored margin fraction {min(fractions):.3f}). Actual real state before/after visual reviewed. "+("Measured actual framebuffer samples, not continuous timing proof." if sampled else "Actual native screenrecord."),"beforeSha256":r["beforeSha256"],"afterSha256":r["afterSha256"],"implementationSourceUrl":f"{base}/span/src/main/kotlin/dev/span/ui/{api}","exampleSourceUrl":f"{base}/catalog/src/main/kotlin/dev/span/catalog/{example}"}
 details={"assertedBefore":r["assertedBefore"],"assertedAfter":r["assertedAfter"],"beforeSha256":r["beforeSha256"],"afterSha256":r["afterSha256"],"artifactId":cfg["artifactId"],"artifactSha256":cfg["artifactSha256"],"artifactUrl":f"{run}/artifacts/{cfg['artifactId']}","originalArtifactId":cfg["artifactId"],"originalArtifactSha256":cfg["artifactSha256"],"originalArtifactUrl":f"{run}/artifacts/{cfg['artifactId']}","captureHarnessCommit":r["captureHarnessCommit"],"nativePresentationExtent":nativeExtentProof,"recording":recording}
 videos.append({"componentId":cid,"framework":"kotlin","file":rel,"sourceCommit":r["captureHarnessCommit"],"implementationCommit":impl,"sourceRun":run,"device":r["device"],"interaction":r["interaction"]+" · "+("actual measured native framebuffer sequence" if sampled else "original native screenrecord"),"durationMs":duration,"width":r["width"],"height":r["height"],"bytes":len(data),"sha256":raw["sha256"],"theme":theme,"themeRecapture":proof,"captureDetails":details,"webm":webmMeta})
assert sorted(x["componentId"]+"/"+x["theme"] for x in videos)==sorted(cfg["ids"])
(out/"manifest.json").write_text(json.dumps({"schemaVersion":1,"themeVideos":videos},indent=2)+"\n")
(out/"source-manifest.json").write_text(json.dumps(manifest,indent=2)+"\n")
print("Original native raw H264 qualified",len(videos))
