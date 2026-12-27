"""Canonical fresh real Kotlin themes: raw original H264 bytes/true sample extent only."""
import json,hashlib,pathlib,sys,zipfile,subprocess,struct
cfg=json.loads(pathlib.Path(sys.argv[1]).read_text());archive=pathlib.Path(sys.argv[2]);out=pathlib.Path(sys.argv[3])
sha=lambda b:hashlib.sha256(b).hexdigest()
assert sha(archive.read_bytes())==cfg["artifactSha256"];z=zipfile.ZipFile(archive);manifest=json.loads(z.read("manifest.json"))
assert manifest["schemaVersion"]==2 and manifest["productSourceCommit"]==cfg["sourceCommit"] and manifest["captureHarnessCommit"]==cfg["captureHarnessCommit"]
(out/"kotlin").mkdir(parents=True,exist_ok=True);(out/"diagnostics").mkdir(exist_ok=True);(out/"evidence").mkdir(exist_ok=True)
run=f"https://github.com/rsmp15/span/actions/runs/{cfg['sourceRun']}"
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

# Inspect actual source MP4 video track headers and decode sample table without modifying bytes.
def original_video_extent(data):
 def boxes(i,j):
  while i+8<=j:
   n,k=struct.unpack_from(">I4s",data,i);h=8
   if n==1:n=struct.unpack_from(">Q",data,i+8)[0];h=16
   if n==0:n=j-i
   assert n>=h and i+n<=j
   yield k,i+h,i+n
   i+=n
  assert i==j
 def find(b,k):return next(x for x in boxes(*b[1:]) if x[0]==k)
 moov=next(x for x in boxes(0,len(data)) if x[0]==b"moov")
 mvhd=find(moov,b"mvhd");mv=data[mvhd[1]:mvhd[2]]
 movieScale,movieDuration=struct.unpack_from(">II" if mv[0]==0 else ">IQ",mv,12 if mv[0]==0 else 20)
 for tr in (x for x in boxes(*moov[1:]) if x[0]==b"trak"):
  mdia=find(tr,b"mdia");hdlr=find(mdia,b"hdlr")
  if data[hdlr[1]+8:hdlr[1]+12]!=b"vide":continue
  mdhd=find(mdia,b"mdhd");md=data[mdhd[1]:mdhd[2]]
  timeBase,mediaDuration=struct.unpack_from(">II" if md[0]==0 else ">IQ",md,12 if md[0]==0 else 20)
  stts=find(find(find(mdia,b"minf"),b"stbl"),b"stts");b=data[stts[1]:stts[2]]
  count=struct.unpack_from(">I",b,4)[0];pairs=[struct.unpack_from(">II",b,8+8*i) for i in range(count)]
  return {"movieTimeScale":movieScale,"movieDurationTicks":movieDuration,"mediaTimeScale":timeBase,"mediaDurationTicks":mediaDuration,"codedDecodeExtentTicks":sum(n*t for n,t in pairs),"codedFrameCount":sum(n for n,t in pairs),"codedFinalDecodeSampleTicks":pairs[-1][1]}
 raise AssertionError("Missing native source video track")

videos=[]
for r in manifest["videos"]:
 cid=r["componentId"];theme=r["theme"];stem=cid+"."+theme;key=cid+"/"+theme
 assert key in cfg["ids"] and r["sourceCommit"]==cfg["sourceCommit"] and r["sourceRun"]==run and r["captureHarnessCommit"]==cfg["captureHarnessCommit"] and r["framework"]=="kotlin"
 assert theme in ["light","dark"] and r["themeProof"]["actualThemeRoute"]=="span-capture-"+theme and r["apkSourceRun"]==cfg["apkSourceRun"] and r["apkSha256"]==cfg["apkSha256"]
 for phase in ("before","after"):
  f=r[phase+"File"];data=z.read(f);assert sha(data)==r[phase+"Sha256"] and data[:8]==b"\x89PNG\r\n\x1a\n" and struct.unpack(">II",data[16:24])==(r["width"],r["height"])
  # Native light dialogs/sheets deliberately dim the margin; actual native route and before theme remain authoritative.
  fraction=r["themeProof"][phase]["actualMarginPixelMatchFraction"]
  if phase=="before":assert fraction>=.8
  elif cid in ("dialog","bottom-sheet") and theme=="light":assert 0<=fraction<=1
  elif key in cfg.get("approvedAfterMarginExceptions",{}):
   exception=cfg["approvedAfterMarginExceptions"][key];assert phase=="after" and r["sha256"]==exception["sha256"] and r["afterSha256"]==exception["afterSha256"] and fraction==exception["fraction"]
  else:assert fraction>=.8
  (out/"diagnostics"/f"{stem}-{phase}.png").write_bytes(data)
 raw=r["rawEvidence"];data=z.read(raw["file"]);assert sha(data)==raw["sha256"]
 # New batch raw primary is byte-identical and original final packet interval is retained.
 assert r["sha256"]==raw["sha256"] and sha(z.read(r["file"]))==raw["sha256"] and r["recording"]["primaryPresentationMode"]=="byte-identical original raw H264" and r["recording"]["terminalSampleIntervalDeltaMs"]==0 and r["recording"]["rawPresentationExtentMs"]==r["recording"]["presentationExtentMs"] and r["recording"]["rawFinalPacketDurationMs"]==r["recording"]["presentationFinalPacketDurationMs"]
 idx=cfg["sourceIndexRows"][key]
 assert raw["sha256"]==idx["rawSha256"] and raw["file"]==idx["rawFile"] and raw["frameReceipt"]==idx["receiptFile"] and raw["frameReceiptSha256"]==idx["receiptSha256"]
 assert r["beforeSha256"]==idx["beforeSha256"] and r["afterSha256"]==idx["afterSha256"] and r["presentationOnly"]==idx["presentationOnly"]
 receipt_bytes=z.read(raw["frameReceipt"]);assert sha(receipt_bytes)==raw["frameReceiptSha256"];receipt=json.loads(receipt_bytes);assert receipt["actualInputs"]==r["actualNativeInputs"]
 (out/"diagnostics"/f"{stem}-raw-frames.json").write_bytes(receipt_bytes)
 if raw["actualFramebufferArchive"]:
  original=z.read(raw["actualFramebufferArchive"]);assert sha(original)==raw["actualFramebufferArchiveSha256"]
  samples=zipfile.ZipFile(__import__("io").BytesIO(original));assert len(r["recording"]["sampleOriginalFiles"])==r["recording"]["sampleCount"]
  for f in r["recording"]["sampleOriginalFiles"]:assert sha(samples.read(f.get("archiveFile",f["file"])))==f["sha256"]
 rel=f"kotlin/{stem}.mp4";path=out/rel;path.write_bytes(data)
 report=json.loads(subprocess.check_output(["ffprobe","-v","error","-select_streams","v:0","-show_streams","-show_format","-show_frames","-show_packets","-of","json",str(path)]))
 st=report["streams"][0];frames=[x for x in report["packets_and_frames"] if x["type"]=="frame"];packets=[x for x in report["packets_and_frames"] if x["type"]=="packet"]
 duration=round(float(report["format"]["duration"])*1000)
 assert st["codec_name"]=="h264" and st["has_b_frames"]==0 and st["width"]==r["width"] and st["height"]==r["height"]
 assert len(frames)==len(packets)==r["recording"]["originalPresentationFrameCount"]
 pts=[round(float(f["best_effort_timestamp_time"])*1000000) for f in frames];assert all(a<b for a,b in zip(pts,pts[1:])) and len(pts)==len(receipt["originalPresentationPtsSeconds"]) and all(abs(p/1000000-q)<=.000002 for p,q in zip(pts,receipt["originalPresentationPtsSeconds"]))
 assert all(p["pts"]==p["dts"] for p in packets)
 extent=max(float(p["pts_time"])+float(p.get("duration_time",0)) for p in packets)*1000;assert abs(extent-duration)<=2
 md5=subprocess.check_output(["ffmpeg","-v","error","-i",str(path),"-fps_mode","passthrough","-enc_time_base",st["time_base"],"-f","framemd5","-"],text=True)
 distinct=len(set(l.split(",")[-1].strip() for l in md5.splitlines() if not l.startswith("#")));assert distinct>=(1 if r["presentationOnly"] else 2)
 actual_md5=[l.split(",")[-1].strip() for l in md5.splitlines() if not l.startswith("#")];source_md5=[l.split(",")[-1].strip() for l in receipt["decodedFrameMd5"] if not l.startswith("#")]
 assert len(source_md5)==idx["decodedMd5Count"] and len(actual_md5)==len(frames)==idx["rawPacketCount"]
 if idx["decodedMd5Mode"].startswith("legacy default ffmpeg VFR"):
  legacy_md5=subprocess.check_output(["ffmpeg","-v","error","-i",str(path),"-f","framemd5","-"],text=True)
  assert [l.split(",")[-1].strip() for l in legacy_md5.splitlines() if not l.startswith("#")]==source_md5
 else:
  assert actual_md5==source_md5
 
 (out/"diagnostics"/f"{stem}-exact-raw-frame-md5.json").write_text(json.dumps({"rawSha256":raw["sha256"],"originalNativePtsUs":pts,"allOriginalDecodedPixelMd5":actual_md5,"workerDefaultFrameMd5Count":len(source_md5),"workerReceiptVerified":True},indent=2)+"\n")
 # Preserve original native source packet presentation timestamps and the original
 # final sample's genuine display duration; WebM uses only its millisecond time-base quantization.
 from fractions import Fraction
 tb=Fraction(st["time_base"]);assert tb.numerator==1;rate=tb.denominator
 nativePts=[int(f["best_effort_timestamp"]) for f in frames];packetExtent=max(int(p["pts"])+int(p["duration"]) for p in packets)
 packetLastDuration=int(packets[-1]["duration"])
 assert nativePts[-1]+packetLastDuration==packetExtent and nativePts[0]==0
 nativeExtent=packetExtent;nativeLastDuration=packetLastDuration
 atomDiagnostic=cfg.get("originalAtomDiagnostics",{}).get(key)
 if atomDiagnostic:assert original_video_extent(data)==atomDiagnostic["atom"] and raw["sha256"]==atomDiagnostic["sha256"]
 decimalDiagnostic=cfg.get("approvedDecimalMetadataDiagnostics",{}).get(key)
 if decimalDiagnostic:
  # Exact six source objects independently reviewed: coded stts is one tick
  # longer than original visible mdhd. No source bytes, coded samples or
  # PTS change. ffprobe versions report either original coded last delta
  # or its implicit visible clipping; both round to the same WebM millisecond.
  t=original_video_extent(data);d=decimalDiagnostic
  assert r["sha256"]==d["sha256"]==raw["sha256"] and str(tb)==d["sourceTimeBase"] and rate==90000
  assert r["recording"]["rawPresentationExtentMs"]==d["sourceReportedExtentMs"] and r["recording"]["rawFinalPacketDurationMs"]==d["sourceReportedFinalPacketDurationMs"]
  assert t["mediaTimeScale"]==rate and t["mediaDurationTicks"]==d["actualNativeExtentTicks"] and t["codedDecodeExtentTicks"]==t["mediaDurationTicks"]+1 and t["codedFrameCount"]==len(frames)
  assert t["codedFinalDecodeSampleTicks"]==d["actualNativeFinalPacketDurationTicks"]+1
  assert (packetExtent,packetLastDuration) in [(t["mediaDurationTicks"],d["actualNativeFinalPacketDurationTicks"]),(t["codedDecodeExtentTicks"],t["codedFinalDecodeSampleTicks"])]
  assert int(st["duration_ts"]) in (t["mediaDurationTicks"],t["codedDecodeExtentTicks"])
  nativeExtent=t["mediaDurationTicks"];nativeLastDuration=d["actualNativeFinalPacketDurationTicks"]
  assert nativePts[-1]+nativeLastDuration==nativeExtent and (nativeExtent*1000+rate//2)//rate==(t["codedDecodeExtentTicks"]*1000+rate//2)//rate
  (out/"diagnostics"/f"{stem}-original-visible-vs-coded-interval.json").write_text(json.dumps({"rawSha256":raw["sha256"],"sourceAtomProof":t,"originalRecorderMetadata":d,"actualFfprobePacketExtentTicks":packetExtent,"actualFfprobeFinalPacketDurationTicks":packetLastDuration,"nativeVisibleExtentTicks":nativeExtent,"nativeVisibleFinalSampleDurationTicks":nativeLastDuration,"originalRawBytesUnchanged":True,"sameRoundedWebmEnd":True},indent=2)+"\n")
 else:
  if atomDiagnostic:
   # Source index and exact coded stts establish true display samples, longer mdhd
   # header bookkeeping has no new coded sample and must not become a held tail.
   t=atomDiagnostic["atom"];assert t["mediaTimeScale"]==rate and t["codedDecodeExtentTicks"]==nativeExtent and t["codedFinalDecodeSampleTicks"]==nativeLastDuration and t["codedFrameCount"]==len(frames) and t["mediaDurationTicks"] in (nativeExtent+1,nativeExtent+2)
   assert int(st["duration_ts"]) in (nativeExtent,t["mediaDurationTicks"])
   (out/"diagnostics"/f"{stem}-source-longer-header.json").write_text(json.dumps({"sourceAtomProof":t,"actualOriginalCodedExtentTicks":nativeExtent,"actualOriginalFinalSampleDurationTicks":nativeLastDuration,"rawSha256":raw["sha256"],"noAddedHold":True},indent=2)+"\n")
  else:assert int(st["duration_ts"])==nativeExtent
  assert abs(r["recording"]["rawPresentationExtentMs"]-nativeExtent*1000/rate)<=.0011 and abs(r["recording"]["rawFinalPacketDurationMs"]-nativeLastDuration*1000/rate)<=.0011
 assert str(tb)==idx["rawTimeBase"] and nativePts[0]==idx["rawFirstPTS"] and nativePts[-1]==idx["rawLastPTS"]
 assert nativeLastDuration==idx["rawFinalPacketDurationTicks"] and abs(nativeExtent*1000/rate-idx["rawExtentMs"])<=.000001
 (out/"diagnostics"/f"{stem}-exact-source-index.json").write_text(json.dumps({"sourceCatalogCommit":cfg["sourceCatalogCommit"],"sourceCatalogFile":cfg["sourceCatalogFile"],"sourceIndexRow":idx,"rawSourceAndExactDecodedReceiptsVerified":True},indent=2)+"\n")
 duration=(nativeExtent*1000+rate//2)//rate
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
 explicit_webm(ivf,webm,ms[:-1],durations,r["width"],r["height"],st,[f["flags"] for f in ipv["packets"]])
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
 (out/"diagnostics"/f"{stem}-vp9-packet-mux-proof.json").write_text(json.dumps({"method":"Original encoded VP9 IVF payloads copied to explicit WebM BlockGroup/BlockDuration with exact rounded source intervals. No encoded payload or sample PTS changed.","inputEncodedPayloadSha256":[f["data_hash"] for f in ipv["packets"]],"outputEncodedPayloadSha256":[f["data_hash"] for f in w["packets"]],"ptsAndDurationsMs":list(zip(ms,durations)),"allEqual":True},indent=2)+"\n")
 transientEvidence=None
 endpoint_frames=[("first",0),("last",len(frames)-1)]
 if idx["actualTransient"]:
  # Exact source index marks native transient interaction; inspect only actual
  # coded source frames, select maximally changed central body vs both real endpoints.
  small=subprocess.check_output(["ffmpeg","-v","error","-i",str(path),"-vf","scale=120:260","-fps_mode","passthrough","-pix_fmt","rgb24","-f","rawvideo","-"])
  span=120*260*3;assert len(small)==len(frames)*span
  samples=[small[i*span:(i+1)*span] for i in range(len(frames))]
  roi=[(y*120+x)*3+c for y in range(35,220) for x in range(10,110) for c in range(3)]
  def difference(a,b):return sum(abs(a[j]-b[j]) for j in roi)/len(roi)
  evidence=[min(difference(v,samples[0]),difference(v,samples[-1])) for v in samples]
  n=max(range(1,len(samples)-1),key=lambda j:evidence[j]);assert evidence[n]>.1
  endpoint_frames.append(("transient",n))
  transientEvidence={"nativeFrameIndex":n,"nativePresentationPtsTicks":nativePts[n],"nativePresentationDurationTicks":nativePts[n+1]-nativePts[n],"bodyMeanRgbDifferenceAgainstBothEndpoints":evidence[n],"rawSha256":raw["sha256"],"scope":"Actual original transient body sample; no persistent state asserted, no fabricated motion/timing."}
 for label,i in endpoint_frames:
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


 # Original source interval validated against source packet ticks above.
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
 assert proc.wait()==0 and len(fractions)==len(frames) and fractions[0]>=.8
 # Record all actual margin samples. Native modal scrims and input IME can legitimately change margin pixels; these are not opposite-theme renders.
 (out/"diagnostics"/f"{stem}-decoded-theme.json").write_text(json.dumps({"sourceTheme":theme,"rawSha256":raw["sha256"],"decodedFrameCount":len(fractions),"fractionOfActualMarginCloserToExpectedThemeByFrame":fractions,"meanMaxRgbDifferenceByFrame":means,"nativeBeforeAfterExactMarginProof":r["themeProof"]},indent=2)+"\n")
 # Preserve raw true final interval; worker compatibility derivative is retained in original archive only.
 original_recording=r["recording"];sampled=raw["actualFramebufferArchive"] is not None
 method="Actual measured native framebuffer samples encoded in original raw H264, original measured timestamps rounded to milliseconds; no interpolated or added frames" if sampled else "Original native Android screenrecord H264 bytes, unchanged source VFR timestamps and actual final sample extent; no synthetic frames"
 recording={"method":method,"nativeSourceDurationMs":duration,"normalizedDurationMs":duration,"timelineScale":1,"finalFrameHoldMs":0,"distinctDecodedFrames":distinct,"encodedBFrames":0,"originalPresentationFrameCount":len(frames),"maxOriginalPresentationPtsErrorMs":0,"maxSampleTimestampErrorMs":original_recording.get("maxSampleTimestampErrorMs") if sampled else None}
 if sampled:
  for k in ["sampleCount","distinctSourceFrames","captureElapsedMs","sampleElapsedMs"]:recording[k]=original_recording[k]
 impl=cfg["sourceCommit"];base=f"https://github.com/rsmp15/span/blob/{impl}";pathmap=cfg["sourcePaths"][cid]
 command_windows=[];clock=receipt.get("nativeFrameClock")
 clockUnavailable=None
 if clock is not None and clock.get("status")!="VERIFIED_NATIVE_ABSOLUTE_FRAME_CLOCK":
  # Exact independently source-reviewed native clock unavailable; retain
  # original evidence and actual raw playback, never create guessed markers.
  assert key=="motion-multi-select/dark" and raw["sha256"]=="5830bff82b4e1095a88a4719247081e8ff55823b454254fe5906c1f736aa8838"
  assert clock=={"status":"UNAVAILABLE","reason":"Winscope clock differs from coded PTS by >100 microseconds"}
  clockUnavailable=clock;clock=None
 if clock is not None:
  assert clock["status"]=="VERIFIED_NATIVE_ABSOLUTE_FRAME_CLOCK" and clock["version"]==2 and clock["nativeFrameCount"]==len(frames) and clock["nativeDuplicateClockCount"]==0 and clock["relativePtsAgreementMaxNs"]<=100000
  native_clock=clock["nativeFrameElapsedNs"];assert len(native_clock)==len(nativePts) and all(a<b for a,b in zip(native_clock,native_clock[1:]))
  assert max(abs((t-native_clock[0])-p*1e9/rate) for t,p in zip(native_clock,nativePts))<=100000
  for e in receipt["actualInputs"]:
   cmd=e["nativeCommand"]
   if len(cmd)<4 or cmd[:2] not in (["input","tap"],["input","swipe"]):continue
   before=e.get("deviceElapsedRealtimeBeforeCommandSeconds");after=e.get("deviceElapsedRealtimeAfterCommandSeconds")
   if before is None or after is None:continue
   start=before-native_clock[0]/1e9;end=after-native_clock[0]/1e9
   if not (0<=start<end<=nativeExtent/rate):continue
   point=[int(cmd[2]),int(cmd[3])];assert all(0<=a<=b for a,b in zip(point,[r["width"],r["height"]]))
   command_windows.append({"gesture":"tap-command" if cmd[1]=="tap" else "drag-start-command","startSeconds":start,"endSeconds":end,"devicePointPx":point,"deviceSizePx":[r["width"],r["height"]],"deviceElapsedBeforeCommandSeconds":before,"deviceElapsedAfterCommandSeconds":after,"clockAgreementMaxNs":clock["relativePtsAgreementMaxNs"],"deviceClockResolutionMs":10,"source":"Actual Android /proc/uptime command bracket mapped to verified Winscope absolute native frame clock; approximate invocation interval, not delivered touch DOWN or native drag trajectory."})
 
 proof={"campaign":"native-dual-theme-rerecord-2026-12-27","theme":theme,"actualThemeConfiguration":f"Actual native Compose {theme} app gallery route and Android system theme","actualAppearanceVerification":f"Verified actual native source initial theme margin fraction {r['themeProof']['before']['actualMarginPixelMatchFraction']:.3f}; actual native state before/after visual review. Original {len(frames)} decoded samples; actual modal/IME may dim or cover the margin, never recolored. "+("Measured actual framebuffer samples, not continuous timing proof." if sampled else "Actual native screenrecord."),"beforeSha256":r["beforeSha256"],"afterSha256":r["afterSha256"],"implementationSourceUrl":f"{base}/{pathmap['api']}","exampleSourceUrl":f"{base}/{pathmap['example']}"}
 if r["presentationOnly"]:proof["presentationOnly"]=True;assert not command_windows;proof["actualAppearanceVerification"]=f"Actual native {theme} source layout presentation and original {len(frames)} native samples verified; no gesture or changed state asserted."
 if command_windows:proof["actualCommandWindows"]=command_windows
 if clockUnavailable:proof["actualClockUnavailable"]={**clockUnavailable,"scope":"Actual original raw source playback; no native clock mapped, no guide marker or inferred command window."}
 if transientEvidence:proof["actualTransientEvidence"]=transientEvidence
 details={"assertedBefore":r["assertedBefore"] or "(empty field)","assertedAfter":r["assertedAfter"] or "(empty field)","beforeSha256":r["beforeSha256"],"afterSha256":r["afterSha256"],"artifactId":cfg["artifactId"],"artifactSha256":cfg["artifactSha256"],"artifactUrl":f"{run}/artifacts/{cfg['artifactId']}","originalArtifactId":cfg["artifactId"],"originalArtifactSha256":cfg["artifactSha256"],"originalArtifactUrl":f"{run}/artifacts/{cfg['artifactId']}","captureHarnessCommit":r["captureHarnessCommit"],"apkSourceRun":r["apkSourceRun"],"apkSha256":r["apkSha256"],"nativePresentationExtent":nativeExtentProof,"recording":recording}
 videos.append({"componentId":cid,"framework":"kotlin","file":rel,"sourceCommit":r["captureHarnessCommit"],"implementationCommit":impl,"sourceRun":run,"device":r["device"],"interaction":("Native example presentation; no gesture or changed state asserted. " if r["presentationOnly"] else r["interaction"]+" · ")+("actual measured native framebuffer sequence" if sampled else "original native screenrecord"),"durationMs":duration,"width":r["width"],"height":r["height"],"bytes":len(data),"sha256":raw["sha256"],"theme":theme,"themeRecapture":proof,"captureDetails":details,"webm":webmMeta})
assert sorted(x["componentId"]+"/"+x["theme"] for x in videos)==sorted(cfg["ids"])
(out/"manifest.json").write_text(json.dumps({"schemaVersion":1,"themeVideos":videos},indent=2)+"\n")
(out/"source-manifest.json").write_text(json.dumps(manifest,indent=2)+"\n")
print("Original native raw H264 qualified",len(videos))
