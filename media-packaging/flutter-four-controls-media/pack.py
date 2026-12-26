"""Canonical packaging of independently reviewed unchanged native aggregate-gallery captures."""
import json,hashlib,pathlib,sys,zipfile,subprocess,struct
config=json.loads(pathlib.Path(sys.argv[1]).read_text());archive=pathlib.Path(sys.argv[2]);out=pathlib.Path(sys.argv[3])
sha=lambda b:hashlib.sha256(b).hexdigest()
assert sha(archive.read_bytes())==config["artifactSha256"]
z=zipfile.ZipFile(archive);raw=json.loads(z.read("manifest.json"));assert raw==[x["row"] for x in config["rows"]] and len(raw)==4
assert config["apkSha256"] in z.read("build-sha256.txt").decode()
(out/"flutter").mkdir(parents=True,exist_ok=True);(out/"diagnostics").mkdir(exist_ok=True)
run=f"https://github.com/rsmp15/span/actions/runs/{config['sourceRun']}"
device={"platform":"android","name":"Pixel 7 Android emulator (API35; 540×1200 capture override)","osVersion":"15 (API 35)","simulator":True}
desc={
"motion-radio":"Actual native aggregate gallery radio selection, Maya → Kai.",
"motion-switch":"Actual native aggregate gallery toggle, Ready → Enabled.",
"motion-range-slider":"Actual physical native range slider drag, 25% → 75%.",
"motion-tabs":"Actual native aggregate gallery tab selection, Maya → Kai."
}
videos=[]
for item in config["rows"]:
 r=item["row"];q=item["probe"];cid=r["componentId"]
 assert r["sourceCommit"]==config["sourceCommit"] and r["sourceRun"]==config["sourceRun"] and r["sourceApkSha256"]==config["apkSha256"] and r["fixture"]=="actual-aggregate-gallery-route"
 nav=r["navigation"];assert nav["rootRegistryCount"]==133 and nav["componentId"]==cid and nav["sourceCommit"]==config["sourceCommit"] and nav["sourceApkSha256"]==config["apkSha256"] and nav["captureHarnessCommit"]==config["sourceCommit"]
 for im in [r["before"],r["after"],nav["screenshot"]]:
  data=z.read(im["file"]);assert sha(data)==im["sha256"] and data[:8]==b"\x89PNG\r\n\x1a\n" and struct.unpack(">II",data[16:24])==(540,1200)
  (out/"diagnostics"/im["file"]).write_bytes(data)
 rel=f"flutter/{cid}.mp4";path=out/rel;data=z.read(r["video"]);assert sha(data)==r["sha256"] and len(data)==q["bytes"];path.write_bytes(data)
 report=json.loads(subprocess.check_output(["ffprobe","-v","error","-select_streams","v:0","-show_streams","-show_format","-show_frames","-show_packets","-of","json",str(path)]))
 st=report["streams"][0];frames=[x for x in report["packets_and_frames"] if x["type"]=="frame"];packets=[x for x in report["packets_and_frames"] if x["type"]=="packet"]
 duration=round(float(report["format"]["duration"])*1000)
 assert st["codec_name"]=="h264" and st["has_b_frames"]==0 and st["width"]==r["widthPx"]==540 and st["height"]==r["heightPx"]==1200
 assert len(frames)==len(packets)==q["frameCount"]==r["rawFrames"] and duration==q["durationMs"]
 pts=[round(float(f["best_effort_timestamp_time"])*1000000) for f in frames];assert pts==q["ptsUs"] and all(a<b for a,b in zip(pts,pts[1:]))
 assert all(p["pts"]==p["dts"] for p in packets)
 extent=max(float(p["pts_time"])+float(p.get("duration_time",0)) for p in packets)*1000;assert abs(extent-duration)<=2
 md5=subprocess.check_output(["ffmpeg","-v","error","-i",str(path),"-fps_mode","passthrough","-f","framemd5","-"],text=True)
 distinct=len(set(l.split(",")[-1].strip() for l in md5.splitlines() if not l.startswith("#")));assert distinct==q["distinctFrames"]
 videos.append({"componentId":cid,"framework":"flutter","file":rel,"sourceCommit":config["sourceCommit"],"sourceRun":run,"device":device,
 "interaction":desc[cid]+" Native actual 133-route gallery, no reference fixture or timing parity claim.","durationMs":duration,"width":540,"height":1200,"bytes":len(data),"sha256":r["sha256"],"theme":r["theme"],
 "assertedBefore":r["assertedBefore"],"assertedAfter":r["assertedAfter"],"beforeSha256":r["before"]["sha256"],"afterSha256":r["after"]["sha256"],"gestureBoundsPx":r["gestureBoundsPx"],"gesturePathDevicePx":r["gestureStartPx"]+r["gestureEndPx"],"gestureDeviceSizePx":[540,1200],"gestureDispatchSecondsAfterHostRecordStart":r["gestureDispatchSecondsAfterHostRecordStart"],"originalArtifactId":config["artifactId"],"originalArtifactSha256":config["artifactSha256"],"originalArtifactUrl":f"{run}/artifacts/{config['artifactId']}","captureHarnessCommit":nav["captureHarnessCommit"],"apkSourceRun":config["sourceRun"],"apkSha256":config["apkSha256"],
 "recording":{"method":"Original actual native Android gallery screenrecord, unchanged VFR H.264; no generated frames, interpolation, retiming or artificial hold","nativeSourceDurationMs":duration,"normalizedDurationMs":duration,"timelineScale":1,"finalFrameHoldMs":0,"distinctDecodedFrames":distinct,"encodedBFrames":0,"originalPresentationFrameCount":len(frames),"maxOriginalPresentationPtsErrorMs":0,"maxSampleTimestampErrorMs":None}})
(out/"manifest.json").write_text(json.dumps({"schemaVersion":1,"videos":videos},indent=2)+"\n")
(out/"source-manifest.json").write_text(json.dumps(raw,indent=2)+"\n")
print("Canonical original native MP4s",len(videos),sum(v["bytes"] for v in videos))
