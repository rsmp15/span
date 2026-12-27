#!/usr/bin/env python3
"""Verify real native gallery original samples, with strict state and presentation labels."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import struct
import subprocess
from fractions import Fraction

from record_dual_source_families import ALL as IDS, IMPLEMENTATION_SOURCE_COMMIT

def command(*args,**kwargs):return subprocess.run(args,check=True,text=True,**kwargs)
def read_output(*args):return command(*args,capture_output=True).stdout.strip()
def digest(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def write_json(path,value):path.write_text(json.dumps(value,indent=2)+"\n")

def visual_terminal(path,before,after,first=False):
    # Analysis only: compare source actual after-state pixels to the last
    # originally decoded frame. Do not alter canonical raw/preview pixels.
    size=240*522*3
    def rgb(p,last=False):
        args=["ffmpeg","-hide_banner","-loglevel","fatal","-i",str(p),
              "-vf","scale=240:522:flags=lanczos,format=rgb24","-an"]
        if not last:args.extend(["-frames:v","1"])
        args.extend(["-fps_mode","passthrough","-pix_fmt","rgb24","-f","rawvideo","-"])
        data=subprocess.check_output(args)
        if not data or len(data)%size:raise RuntimeError("Cannot decode genuine actual terminal RGB")
        return data[-size:]
    pre,post,terminal=rgb(before),rgb(after),rgb(path,not first)
    mask=[i for i in range(240*40*3,size-240*8*3,3) if max(abs(pre[i+j]-post[i+j]) for j in range(3))>28]
    if len(mask)<5:raise RuntimeError("Insufficient actual changed before/after ROI")
    after_mae=sum(abs(terminal[i+j]-post[i+j]) for i in mask for j in range(3))/(3*len(mask))
    before_mae=sum(abs(terminal[i+j]-pre[i+j]) for i in mask for j in range(3))/(3*len(mask))
    return {"changedRoiPixels":len(mask),"terminalAfterMAE":after_mae,"terminalBeforeMAE":before_mae,
            "pass":after_mae<18 and after_mae<0.4*before_mae}

def transient_content(path,before,after):
    size=240*522*3
    def rgb(p):
        args=["ffmpeg","-hide_banner","-loglevel","fatal","-i",str(p),
              "-vf","scale=240:522:flags=lanczos,format=rgb24","-an",
              "-fps_mode","passthrough","-pix_fmt","rgb24","-f","rawvideo","-"]
        data=subprocess.check_output(args)
        if not data or len(data)%size:raise RuntimeError("Cannot decode original native samples")
        return data
    pre,post,raw=rgb(before),rgb(after),rgb(path)
    clip=[raw[i:i+size] for i in range(0,len(raw),size)]
    start,end=240*40*3,size-240*8*3
    def mae(a,b):return sum(abs(x-y) for x,y in zip(a[start:end],b[start:end]))/(end-start)
    greatest=max(mae(pre,frame) for frame in clip)
    initial,terminal=mae(pre,clip[0]),mae(post,clip[-1])
    # This verifies the real recording against native endpoint screenshots
    # and visible change only. It deliberately does not infer control state.
    return {"initialContentMAE":initial,"terminalContentMAE":terminal,
            "maximumObservedContentChangeMAE":greatest,
            "pass":initial<10 and terminal<10 and greatest>max(initial,terminal)+0.18}

def encode_one(row,output,max_ms):
    c=row["componentId"]
    for key,name,hashkey in [
        ("raw",f"raw/{c}.mov","rawSha256"),
        ("before",f"evidence/{c}-before.png","beforeSha256"),
        ("after",f"evidence/{c}-after.png","afterSha256")]:
        if row["evidence"][key]!=name or digest(output/name)!=row["evidence"][hashkey]:
            raise RuntimeError(f"Original native evidence identity mismatch: {c} {key}")
    raw=output/row["evidence"]["raw"]
    before=output/row["evidence"]["before"]
    after=output/row["evidence"]["after"]
    probe=json.loads(read_output("ffprobe","-v","error","-select_streams","v:0",
                                 "-show_streams","-show_frames","-show_format","-of","json",str(raw)))
    frame_meta=output/"raw"/f"{c}-ffprobe.json"
    write_json(frame_meta,probe)
    pts=[float(f["best_effort_timestamp_time"]) for f in probe["frames"] if "best_effort_timestamp_time" in f]
    if len(pts)<2 or any(b<=a for a,b in zip(pts,pts[1:])):raise RuntimeError(f"Insufficient original native timestamps: {c}")
    raw_stream=probe["streams"][0]
    width,height=raw_stream["width"],raw_stream["height"]
    if (width,height)!=(row["sourceScreenshotWidth"],row["sourceScreenshotHeight"]):
        raise RuntimeError(f"Native MOV and screenshot resolution differ: {c}")
    for p in (before,after):
        if struct.unpack(">II",p.read_bytes()[16:24])!=(width,height):
            raise RuntimeError(f"Changed native screenshot resolution: {c}")
    raw_ms=round(float(probe["format"]["duration"])*1000)
    if raw_ms>max_ms:raise RuntimeError(f"Actual raw clip exceeds {max_ms}ms; no retime/trim: {c} {raw_ms}ms")
    hashes=read_output("ffmpeg","-hide_banner","-loglevel","error","-i",str(raw),
                       "-vf","scale=240:-2:flags=area,format=gray","-an",
                       "-fps_mode","passthrough","-f","framemd5","-")
    distinct=len({line.rsplit(",",1)[-1].strip() for line in hashes.splitlines() if line and not line.startswith("#")})
    if distinct<2:raise RuntimeError(f"No genuine native changing frames: {c}")
    scope=row["assertionScope"]
    strict=scope in ("nativeStateAsserted","catalogPresentation")
    visual={"raw":visual_terminal(raw,before,after), "rawInitial":visual_terminal(raw,after,before,first=True)} if strict else {"rawObservedGesture":transient_content(raw,before,after)}
    visual_path=output/"raw"/f"{c}-terminal-visual.json"
    write_json(visual_path,visual)
    if not all(v["pass"] for v in visual.values()):
        raise RuntimeError(f"Actual raw terminal frame does not match actual native after: {c} {visual}")
    mp4=output/"swiftui"/f"{c}.mp4"
    # Native H264 stream-copy remux. Preserve every original decoded frame
    # and its exact PTS; no CFR conversion, repeated/held frames or retiming.
    raw_timebase=Fraction(raw_stream["time_base"])
    if raw_timebase.numerator!=1:
        raise RuntimeError("Unsupported original native time base")
    command("ffmpeg","-hide_banner","-loglevel","error","-y","-i",str(raw),
            "-map","0:v:0","-c:v","copy","-an","-video_track_timescale",str(raw_timebase.denominator),
            "-movflags","+faststart",str(mp4))
    result=json.loads(read_output("ffprobe","-v","error","-select_streams","v:0","-show_streams",
                                  "-show_frames","-show_format","-of","json",str(mp4)))
    preview_frame_meta=output/"raw"/f"{c}-mp4-ffprobe.json"
    write_json(preview_frame_meta,result)
    streams=result["streams"];video=next((v for v in streams if v["codec_type"]=="video"),None)
    duration=round(float(result["format"]["duration"])*1000)
    if (not video or len(streams)!=1 or video["codec_name"]!="h264" or video["pix_fmt"]!="yuv420p"
            or video["height"]<=video["width"] or not 500<=duration<=max_ms+34
            or mp4.stat().st_size>25*1024*1024):
        raise RuntimeError(f"Invalid actual native MP4 remux: {c}")
    apts=[Fraction(int(f["best_effort_timestamp"]))*raw_timebase for f in probe["frames"] if "best_effort_timestamp" in f]
    mp4_timebase=Fraction(video["time_base"])
    bpts=[Fraction(int(f["best_effort_timestamp"]))*mp4_timebase for f in result["frames"] if "best_effort_timestamp" in f]
    if apts!=bpts or len(apts)!=len(pts):
        raise RuntimeError("Native decoded frame PTS changed during stream copy")
    if strict:
        visual["mp4"]=visual_terminal(mp4,before,after)
        visual["mp4Initial"]=visual_terminal(mp4,after,before,first=True)
        verified_mp4=visual["mp4"]["pass"] and visual["mp4Initial"]["pass"]
    else:
        visual["mp4ObservedGesture"]=transient_content(mp4,before,after)
        verified_mp4=visual["mp4ObservedGesture"]["pass"]
    def decoded(path):
        hashes=read_output("ffmpeg","-hide_banner","-loglevel","error","-i",str(path),
                           "-an","-fps_mode","passthrough","-f","framemd5","-")
        return [line.rsplit(",",1)[-1].strip() for line in hashes.splitlines() if line and not line.startswith("#")]
    raw_hashes,mp4_hashes=decoded(raw),decoded(mp4)
    if raw_hashes!=mp4_hashes or len(raw_hashes)!=len(apts):
        raise RuntimeError("Lossless remux altered original decoded samples")
    visual["decodedHashesIdentical"]=True
    write_json(visual_path,visual)
    if not verified_mp4:
        raise RuntimeError(f"Actual MP4 terminal frame avoids native after: {c} {visual}")
    contact=output/"evidence"/f"{c}-contact.jpg"
    command("ffmpeg","-hide_banner","-loglevel","error","-y","-i",str(mp4),
            "-vf",f"fps={5/(duration/1000):.8f},scale=180:-2,tile=5x1","-frames:v","1",str(contact))
    evidence=dict(row["evidence"],contact=str(contact.relative_to(output)),
                  frameMetadata=str(frame_meta.relative_to(output)),
                  previewFrameMetadata=str(preview_frame_meta.relative_to(output)),
                  terminalVisualMetadata=str(visual_path.relative_to(output)))
    meta=dict(row,file=f"swiftui/{c}.mp4",durationMs=duration,sourceDurationMs=raw_ms,
              heldLastFrameMs=0,containerDurationDifferenceMs=duration-raw_ms,width=video["width"],height=video["height"],
              bytes=mp4.stat().st_size,sha256=digest(mp4),nativeFrameCount=len(pts),
              nativeUniquePtsCount=len(set(pts)),nativeFirstPts=pts[0],nativeLastPts=pts[-1],
              distinctNativeFrameHashes=distinct,gestureSourceWidth=width,gestureSourceHeight=height,
              presentationFrameCount=len(bpts),presentationTimeBase=video["time_base"],presentationPtsExact=True,terminalVisual=visual,
              presentation={"nativeStateAsserted":"Actual native accessibility-asserted component state interaction","catalogPresentation":"Actual native primary gallery navigation to real example; no component gesture","actualGestureOnly":"Actual native control gesture; specific resulting component state not asserted"}[scope],
              encodePolicy="Native H264 lossless stream-copy remux with identical decoded frame count and exact original PTS. No CFR, frame repeats/drops, interpolation, re-encode or held frames. MP4/source container tail padding duration difference explicitly recorded.",
              evidence=evidence)
    write_json(output/"raw"/f"{c}-metadata.json",meta)
    return meta

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--theme",choices=["light","dark"],required=True)
    p.add_argument("--input",type=Path,required=True)
    p.add_argument("--output",type=Path,required=True)
    p.add_argument("--components",help="Exact native subset for bounded recapture")
    p.add_argument("--batch",type=int,choices=[0,1,2])
    p.add_argument("--max-display-ms",type=int,default=25000)
    args=p.parse_args()
    inp,out=args.input.resolve(),args.output.resolve()
    chosen=args.components.split(",") if args.components else IDS[args.batch::3] if args.batch is not None else IDS
    expected=set(chosen)
    if len(expected)!=len(chosen) or not expected or not expected.issubset(IDS):raise RuntimeError("Unexpected native media subset")
    if inp==out:raise RuntimeError("Encode output must not overwrite original capture")
    raw_manifest=json.loads((inp/"native-capture-manifest.json").read_text())
    report=json.loads((inp/"capture-report.json").read_text())
    source=read_output("git","rev-parse","HEAD")
    run=f"https://github.com/{os.environ['GITHUB_REPOSITORY']}/actions/runs/{os.environ['GITHUB_RUN_ID']}"
    rows=raw_manifest["captures"]
    # Only rows from actually completed XCTest markers were admitted by the
    # native host. Preserve valid partial rows; report incomplete overall gate.
    if (report.get("theme")!=args.theme or report.get("batch")!=args.batch
        or report.get("nativeStateVerified")!=len(rows) or report.get("sourceCommit")!=source
        or report.get("implementationSourceCommit")!=IMPLEMENTATION_SOURCE_COMMIT
        or len(rows)!=len({r["componentId"] for r in rows})
        or not {r["componentId"] for r in rows}.issubset(expected)):
        raise RuntimeError("Mismatched native gallery source/state capture")
    for row in rows:
        if (row.get("theme")!=args.theme or row.get("actualAppColorScheme")!=args.theme
            or row.get("actualSimulatorAppearance")!=args.theme or not row.get("themeProofToken")
            or row["sourceCommit"]!=source or row["captureCommit"]!=source
            or row["implementationSourceCommit"]!=IMPLEMENTATION_SOURCE_COMMIT
            or row["sourceRun"]!=run or row["sourceRenderer"]!="Native SwiftUI catalog"
            or row.get("assertionScope") not in ("nativeStateAsserted","catalogPresentation","actualGestureOnly")
            or row["device"]["name"]!="iPhone 16 Pro" or row["device"]["osVersion"]!="26.2"):
            raise RuntimeError("Native source/renderer/device evidence differs")
    out.mkdir(parents=True,exist_ok=True)
    shutil.copytree(inp/"raw",out/"raw",dirs_exist_ok=True)
    shutil.copytree(inp/"evidence",out/"evidence",dirs_exist_ok=True)
    shutil.copyfile(inp/"native-capture-manifest.json",out/"native-capture-manifest.json")
    shutil.copyfile(inp/"capture-report.json",out/"native-capture-report.json")
    (out/"swiftui").mkdir(exist_ok=True)
    videos=[];errors={}
    for row in rows:
        try:
            videos.append(encode_one(row,out,args.max_display_ms))
            print(f"Verified original native and MP4 {row['componentId']}",flush=True)
        except (RuntimeError,subprocess.CalledProcessError) as e:
            errors[row["componentId"]]=str(e)
    missing=sorted(expected-{v["componentId"] for v in videos})
    write_json(out/"manifest.json",{"schemaVersion":1,"videos":sorted(videos,key=lambda v:v["componentId"])})
    write_json(out/"capture-report.json",{"sourceCommit":source,"implementationSourceCommit":IMPLEMENTATION_SOURCE_COMMIT,
                                         "sourceRun":run,"theme":args.theme,"batch":args.batch,"expected":len(expected),"verified":len(videos),
                                         "xctestExitCode":report["xctestExitCode"],"missing":missing,"captureErrors":errors})
    if missing or report.get("xctestExitCode")!=0:raise RuntimeError(f"Incomplete exact native gallery media: {len(videos)}/{len(expected)} {errors}")

if __name__=="__main__":main()
