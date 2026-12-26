"""Canonically package only independently reviewed 7 original Flutter Android fallback records and 5 original after stills.
Do not transcode, trim, synthesize or alter sources; verify each exact source row and native PTS.
"""
import json,hashlib,io,pathlib,sys,zipfile,subprocess,struct
root=pathlib.Path(sys.argv[1]);archive_dir=pathlib.Path(sys.argv[2]);out=pathlib.Path(sys.argv[3])
cfg=json.loads((root/"evidence.json").read_text())
sha=lambda b:hashlib.sha256(b).hexdigest()
(out/"flutter").mkdir(parents=True,exist_ok=True);(out/"stills/flutter").mkdir(parents=True,exist_ok=True);(out/"diagnostics").mkdir(parents=True,exist_ok=True)
device={"platform":"android","name":"Pixel 7 Android emulator (API 35; 540×1200 capture override)","osVersion":"15 (API 35)","simulator":True}
captions={
 "glass-button":"Android translucent fallback: actual Continue tap changes Ready to Pressed.",
 "glass-toolbar":"Android translucent fallback: actual Like action changes Ready to Liked.",
 "glass-tab-bar":"Android translucent fallback: actual Explore tab selection.",
 "glass-navigation-bar":"Android translucent fallback: actual More action changes Ready to More.",
 "glass-morphing-controls":"Android translucent fallback: actual native control state changes Ready to Joined.",
 "glass-sheet":"Android translucent fallback: actual appearance sheet opens and native Dark selection is applied.",
 "glass-segmented-control":"Android translucent fallback: actual Saved segment selected.",
 "glass-search-bar":"Actual Android Skia translucent fallback after still: native keyboard enters Mountains; no video.",
 "glass-slider":"Actual Android Skia translucent fallback after still: native slider reaches Volume 85%; no video.",
 "glass-switch":"Actual Android Skia translucent fallback after still: native switch changes to On; no video.",
 "glass-menu":"Actual Android Skia translucent fallback after still: native menu Rename selected; no video.",
 "glass-card":"Actual Android Skia translucent fallback after still: native Save collection changes state to Saved; no video."
}
stills=[];videos=[];source_rows=[]
for art in cfg["artifacts"]:
 aid=art["artifactId"];archive=archive_dir/f"{aid}.zip"
 assert sha(archive.read_bytes())==art["artifactSha256"]
 z=zipfile.ZipFile(archive)
 raw=json.loads(z.read("manifest.json"));assert z.read("apk-sha256.txt").decode().split()[0]==cfg["apkSha256"]
 for selected in art["rows"]:
  row=selected["row"];expected=selected["probe"];cid=row["id"];assert sum(x==row for x in raw)==1
  cap=row["interaction"];assert cap["sourceCommit"]==cfg["sourceCommit"] and cap["sourceRun"]==art["artifactRun"] and row["tier"]=="plain"
  assert cap.get("apkSourceRun",cfg["apkSourceRun"])==cfg["apkSourceRun"]
  harness=cap.get("captureHarnessCommit",art["captureHarnessCommit"]);assert harness==art["captureHarnessCommit"]
  run=f"https://github.com/rsmp15/span/actions/runs/{cap['sourceRun']}"
  evidence={"originalArtifactId":aid,"originalArtifactSha256":art["artifactSha256"],"originalArtifactUrl":f"{run}/artifacts/{aid}","apkSourceRun":cfg["apkSourceRun"],"apkSha256":cfg["apkSha256"],"captureHarnessCommit":harness}
  source_rows.append({"artifact":evidence,"row":row})
  def verify_png(item,probe):
   data=z.read(item["file"]);assert sha(data)==item["sha256"] and data[:8]==b"\x89PNG\r\n\x1a\n"
   width,height=struct.unpack(">II",data[16:24]);assert width==probe["width"]==540 and height==probe["height"]==1200 and len(data)==probe["bytes"]
   (out/"diagnostics"/item["file"]).write_bytes(data)
   return data
  before=verify_png(cap["before"],expected["before"]);after=verify_png(cap["after"],expected["after"])
  if not cap.get("video"):
   rel=f"flutter/{cid}.png";(out/"stills"/rel).write_bytes(after)
   stills.append({"componentId":cid,"framework":"flutter","file":rel,"sourceCommit":cfg["sourceCommit"],"sourceRun":run,"device":device,"caption":captions[cid],"bytes":len(after),"width":540,"height":1200,"sha256":cap["after"]["sha256"],"artifactId":aid,"artifactSha256":art["artifactSha256"],"artifactUrl":f"{run}/artifacts/{aid}","apkSourceRun":cfg["apkSourceRun"],"apkSha256":cfg["apkSha256"],"captureHarnessCommit":harness,"assertedBefore":cap["assertedBefore"],"assertedAfter":cap["assertedAfter"]})
   continue
  probe=expected["video"];data=z.read(cap["video"]);assert sha(data)==cap["sha256"] and len(data)==probe["bytes"]
  rel=f"flutter/{cid}.mp4";path=out/rel;path.write_bytes(data)
  report=json.loads(subprocess.check_output(["ffprobe","-v","error","-select_streams","v:0","-show_streams","-show_format","-show_frames","-show_packets","-of","json",str(path)]))
  st=report["streams"][0];duration=round(float(report["format"]["duration"])*1000);frames=[item for item in report["packets_and_frames"] if item["type"]=="frame"];packets=[item for item in report["packets_and_frames"] if item["type"]=="packet"]
  assert st["codec_name"]=="h264" and st["width"]==cap["widthPx"]==540 and st["height"]==cap["heightPx"]==1200 and st["has_b_frames"]==0
  assert duration==probe["durationMs"] and len(frames)==len(packets)==probe["frameCount"]==cap["rawFrames"]
  pts=[round(float(f["best_effort_timestamp_time"])*1000000) for f in frames];assert pts==probe["ptsUs"] and all(a<b for a,b in zip(pts,pts[1:]))
  assert all(p["pts"]==p["dts"] for p in packets)
  end=max(float(p["pts_time"])+float(p.get("duration_time",0)) for p in packets);assert abs(end*1000-duration)<=2
  md5=subprocess.check_output(["ffmpeg","-v","error","-i",str(path),"-fps_mode","passthrough","-f","framemd5","-"],text=True)
  distinct=len(set(l.split(",")[-1].strip() for l in md5.splitlines() if not l.startswith("#")));assert distinct==probe["distinctFrames"]
  actions=cap["actions"];bounds=actions[0].get("boundsPx")
  result={"componentId":cid,"framework":"flutter","file":rel,"sourceCommit":cfg["sourceCommit"],"sourceRun":run,"device":device,"interaction":captions[cid]+" Original measured native screenrecord; not optical glass or iOS evidence.","durationMs":duration,"width":540,"height":1200,"bytes":len(data),"sha256":cap["sha256"],"assertedBefore":cap["assertedBefore"],"assertedAfter":cap["assertedAfter"],"beforeSha256":cap["before"]["sha256"],"afterSha256":cap["after"]["sha256"],"theme":"light","gestureDeviceSizePx":[540,1200],**evidence,
      "recording":{"method":"Original native Android screenrecord, unchanged raw H.264 capture bytes; no generated frames, retiming, re-encoding or artificial final hold","nativeSourceDurationMs":duration,"timelineScale":1,"normalizedDurationMs":duration,"finalFrameHoldMs":0,"distinctDecodedFrames":distinct,"encodedBFrames":0,"originalPresentationFrameCount":len(frames),"maxOriginalPresentationPtsErrorMs":0,"maxSampleTimestampErrorMs":None}}
  if bounds is not None: result["gestureBoundsPx"]=bounds
  if len(actions)>1 and actions[1].get("boundsPx") is not None:result["secondaryGestureBoundsPx"]=actions[1]["boundsPx"]
  videos.append(result)
assert len(stills)==5 and len(videos)==7 and len({x["componentId"] for x in stills+videos})==12
(out/"manifest.json").write_text(json.dumps({"schemaVersion":1,"videos":videos},indent=2)+"\n")
(out/"still-manifest.json").write_text(json.dumps({"schemaVersion":1,"stills":stills},indent=2)+"\n")
(out/"source-manifest.json").write_text(json.dumps(source_rows,indent=2)+"\n")
print(json.dumps({"sourceCommit":cfg["sourceCommit"],"apkSourceRun":cfg["apkSourceRun"],"apkSha256":cfg["apkSha256"],"actualOriginalMP4":len(videos),"actualAfterStills":len(stills),"rawVideoBytes":sum(v["bytes"] for v in videos),"stillBytes":sum(v["bytes"] for v in stills)},indent=2))
