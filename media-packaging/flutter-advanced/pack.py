"""Package only exact independently verified real native Flutter captures and stills.
No video/image synthesis or re-encoding. Source ZIP and every media hash are pinned.
"""
import json,hashlib,io,pathlib,sys,zipfile,subprocess,tempfile,struct
root=pathlib.Path(sys.argv[1]);archive=pathlib.Path(sys.argv[2]);out=pathlib.Path(sys.argv[3])
cfg=json.loads((root/"flutter-advanced-evidence.json").read_text())
sha=lambda b:hashlib.sha256(b).hexdigest()
assert sha(archive.read_bytes())==cfg["artifactSha256"]
z=zipfile.ZipFile(archive)
raw=json.loads(z.read("manifest.json"))
assert raw==cfg["rows"] and len(raw)==len({e["id"] for e in raw})==15
out.mkdir(parents=True,exist_ok=True)
(out/"flutter").mkdir(exist_ok=True)
(out/"stills"/"flutter").mkdir(parents=True,exist_ok=True)
(out/"diagnostics").mkdir(exist_ok=True)
probes={p["id"]:p for p in cfg["probes"]}
device={"platform":"android","name":"Pixel 7 Android emulator (API 36)","osVersion":"16 (API 36)","simulator":True}
run=f"https://github.com/rsmp15/span/actions/runs/{cfg['sourceRun']}"
captions={
 "autocomplete":"Actual native baseline still: city search field, no selection shown.",
 "combo-box":"Actual native baseline still: editable choice field.",
 "morph-tabs":"Actual native baseline still: Today selected in the segmented morph tabs.",
 "number-stepper":"Actual native baseline still: quantity 2.",
 "progress-bar":"Actual native baseline still: 35% upload progress.",
 "progress-circle":"Actual native baseline still: 35% upload progress circle.",
 "date-picker":"Actual native baseline still: selected date field.",
 "flip-card":"Actual native baseline still: membership card front.",
 "timeline":"Actual native baseline still: order tracking timeline.",
 "model-selector":"Actual native baseline still: Balanced model option selected.",
 "chat-attachment":"Actual native after screenshot: one local demo attachment selected in the system DocumentsUI picker. No file upload.",
 "motion-parallax-carousel":"Actual native after screenshot: Coastline, page 2 of 3.",
 "motion-stack-carousel":"Actual native after screenshot: Coastline, page 2 of 3.",
 "motion-swipe-actions":"Actual native after screenshot: physical swipe reveals Pin and Archive actions; no Archive execution implied.",
 "motion-draggable-card":"Actual native after screenshot: card docked on the right."
}
interactions={
 "motion-parallax-carousel":"Actual native physical left swipe: Highland → Coastline, Card 2.",
 "motion-stack-carousel":"Actual native physical left swipe: Highland → Coastline, Card 2.",
 "motion-swipe-actions":"Actual native physical left swipe on Design review reveals Pin and Archive. The later Archive action is separately verified by a still; not shown in this clip.",
 "motion-draggable-card":"Actual native physical right drag: Drag me card moves to Right dock."
}
stills=[];videos=[]
def verified_png(item):
 data=z.read(item["file"]);assert sha(data)==item["sha256"] and data[:8]==b"\x89PNG\r\n\x1a\n"
 width,height=struct.unpack(">II",data[16:24]);assert width==1080 and height==2400
 return data,width,height
for row in raw:
 cid=row["id"];assert row["sourceCommit"]==cfg["sourceCommit"] and row["sourceRun"]==cfg["sourceRun"]
 assert row["device"]=="Physical size: 1080x2400"
 for item in [row["screenshot"],row.get("picker"),row.get("action"),row.get("interaction",{}).get("after")]:
  if item:
   data,_,_=verified_png(item)
   (out/"diagnostics"/item["file"]).write_bytes(data)
 still=row.get("picker") or row.get("interaction",{}).get("after") or row["screenshot"]
 data,width,height=verified_png(still);rel=f"flutter/{cid}.png"
 (out/"stills"/rel).write_bytes(data)
 stills.append({"componentId":cid,"framework":"flutter","file":rel,"sourceCommit":cfg["sourceCommit"],"sourceRun":run,"device":device,
                "caption":captions[cid],"bytes":len(data),"width":width,"height":height,"sha256":still["sha256"],
                "artifactId":cfg["artifactId"],"artifactSha256":cfg["artifactSha256"]})
 if not row.get("interaction"):continue
 cap=row["interaction"];assert cid in probes and cap["sha256"]==probes[cid]["sha256"]
 data=z.read(cap["video"]);assert sha(data)==cap["sha256"] and len(data)==probes[cid]["bytes"]
 rel=f"flutter/{cid}.mp4";path=out/rel;path.write_bytes(data)
 report=json.loads(subprocess.check_output(["ffprobe","-v","error","-select_streams","v:0","-show_streams","-show_format","-show_frames","-show_entries","stream=codec_name,width,height:format=duration:frame=best_effort_timestamp_time,duration_time,pkt_duration_time","-of","json",str(path)]))
 st=report["streams"][0];duration=round(float(report["format"]["duration"])*1000);frames=report["frames"]
 assert st["codec_name"]=="h264" and st["width"]==cap["widthPx"]==540 and st["height"]==cap["heightPx"]==1200
 assert duration==probes[cid]["durationMs"] and len(frames)==probes[cid]["frameCount"]
 last=float(frames[-1]["best_effort_timestamp_time"]);sample=float(frames[-1].get("duration_time",frames[-1].get("pkt_duration_time","0")))
 assert abs((last+sample)*1000-duration)<=2
 md5=subprocess.check_output(["ffmpeg","-v","error","-i",str(path),"-fps_mode","passthrough","-f","framemd5","-"],text=True)
 distinct=len(set(l.split(",")[-1].strip() for l in md5.splitlines() if not l.startswith("#")));assert distinct==probes[cid]["distinctFrames"]
 touch=cap["touchPx"];assert len(touch)==4 and touch[1]==touch[3] and all(0<=x<=1080 for x in (touch[0],touch[2])) and all(0<=y<=2400 for y in (touch[1],touch[3]))
 before="Visible native target: "+cap["target"]
 after="Visible native result: "+cap["result"] if cid!="motion-swipe-actions" else "Native Pin/Archive actions visible; no archive execution in the clip."
 videos.append({"componentId":cid,"framework":"flutter","file":rel,"sourceCommit":cfg["sourceCommit"],"sourceRun":run,"device":device,
                "interaction":interactions[cid],"durationMs":duration,"width":540,"height":1200,"bytes":len(data),"sha256":cap["sha256"],
                "assertedBefore":before,"assertedAfter":after,"beforeSha256":row["screenshot"]["sha256"],"afterSha256":cap["after"]["sha256"],"theme":"light",
                "gesturePathDevicePx":touch,"gestureDeviceSizePx":[1080,2400],
                "recording":{"method":"Actual Android emulator screenrecord, raw H.264 capture bytes; no re-encoding or artificial final hold","nativeSourceDurationMs":duration,
                             "timelineScale":1,"normalizedDurationMs":duration,"finalFrameHoldMs":0,"distinctDecodedFrames":distinct}})
assert len(stills)==15 and len(videos)==4
(out/"manifest.json").write_text(json.dumps({"schemaVersion":1,"videos":videos},indent=2)+"\n")
(out/"still-manifest.json").write_text(json.dumps({"schemaVersion":1,"stills":stills},indent=2)+"\n")
(out/"source-manifest.json").write_text(json.dumps(raw,indent=2)+"\n")
print(json.dumps({"sourceCommit":cfg["sourceCommit"],"sourceRun":run,"sourceArtifact":cfg["artifactId"],"sourceArtifactSha256":cfg["artifactSha256"],"canonicalMP4":len(videos),"actualStills":len(stills),"rawVideoBytes":sum(v["bytes"] for v in videos)},indent=2))
