#!/usr/bin/env python3
"""Verify and present actual native iOS Advanced raw footage, not generate UI."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import struct
import subprocess
from fractions import Fraction

IDS=["autocomplete","combo-box","morph-tabs","number-stepper","progress-bar","progress-circle","date-picker",
     "flip-card","timeline","model-selector","chat-attachment","motion-parallax-carousel","motion-stack-carousel",
     "motion-swipe-actions","motion-draggable-card"]
IMPLEMENTATION_SOURCE_COMMIT="2836604256980b4cde8aea6b16beffbd0b08e052"

def command(*args,**kwargs):return subprocess.run(args,check=True,text=True,**kwargs)
def read_output(*args):return command(*args,capture_output=True).stdout.strip()
def digest(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def write_json(path,value):path.write_text(json.dumps(value,indent=2)+"\n")

def visual_terminal(path,before,after,initial=False):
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
    pre,post,terminal=rgb(before),rgb(after),rgb(path,not initial)
    mask=[i for i in range(240*40*3,size-240*8*3,3) if max(abs(pre[i+j]-post[i+j]) for j in range(3))>28]
    if len(mask)<5:raise RuntimeError("Insufficient actual changed before/after ROI")
    after_mae=sum(abs(terminal[i+j]-post[i+j]) for i in mask for j in range(3))/(3*len(mask))
    before_mae=sum(abs(terminal[i+j]-pre[i+j]) for i in mask for j in range(3))/(3*len(mask))
    return {"changedRoiPixels":len(mask),"comparison":"initial" if initial else "terminal",
            "afterMAE":after_mae,"beforeMAE":before_mae,
            "pass":before_mae<18 and before_mae<0.4*after_mae if initial else after_mae<18 and after_mae<0.4*before_mae}

def date_actual_middle(path,before,middle,pts):
    # Exclude status bar / dynamic island and home indicator from the actual component ROI.
    # Compare the actual Jan18 PNG taken by native XCTest WHILE original
    # recorder ran against only original decoded frames, not a composition.
    size=240*522*3
    def decode(p,all_frames):
        args=["ffmpeg","-hide_banner","-loglevel","fatal","-i",str(p),
              "-vf","scale=240:522:flags=lanczos,format=rgb24","-an"]
        if not all_frames:args.extend(["-frames:v","1"])
        args.extend(["-fps_mode","passthrough","-pix_fmt","rgb24","-f","rawvideo","-"])
        data=subprocess.check_output(args)
        if not data or len(data)%size:raise RuntimeError("Invalid decoded actual middle RGB")
        return data
    pre,mid,original=decode(before,False),decode(middle,False),decode(path,True)
    count=len(original)//size
    if count!=len(pts) or count<3:raise RuntimeError("At least three original actual native samples required")
    mask=[i for i in range(240*40*3,size-240*8*3,3) if max(abs(pre[i+j]-mid[i+j]) for j in range(3))>28]
    if len(mask)<5:raise RuntimeError("Insufficient actual Jan18 screenshot changed ROI")
    candidates=[]
    for idx in range(1,count-1):
        frame=original[idx*size:(idx+1)*size]
        middle_mae=sum(abs(frame[i+j]-mid[i+j]) for i in mask for j in range(3))/(3*len(mask))
        before_mae=sum(abs(frame[i+j]-pre[i+j]) for i in mask for j in range(3))/(3*len(mask))
        candidates.append((middle_mae,before_mae,idx))
    best=min(candidates)
    return {"changedRoiPixels":len(mask),"actualOriginalFrameIndex":best[2],"actualOriginalFramePts":float(pts[best[2]]),
            "actualIntermediateAfterMAE":best[0],"actualBeforeMAE":best[1],
            "pass":best[0]<18 and best[0]<0.4*best[1]}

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
    if len(pts)<2 or pts[-1]<=pts[0]:raise RuntimeError(f"Insufficient original native timestamps: {c}")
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
    if distinct<3:raise RuntimeError(f"Fewer than three actual distinct native frames: {c}")
    raw_timebase=Fraction(raw_stream["time_base"])
    source_pts=[Fraction(int(f["best_effort_timestamp"]))*raw_timebase for f in probe["frames"] if "best_effort_timestamp" in f]
    if len(source_pts)!=len(pts) or len(set(source_pts))!=len(source_pts) or any(b<=a for a,b in zip(source_pts,source_pts[1:])):
        raise RuntimeError("Actual original native PTS are duplicate/non-increasing; do not normalize")
    visual={"raw":visual_terminal(raw,before,after),"rawInitial":visual_terminal(raw,before,after,initial=True)}
    if c=="date-picker":
        middle=output/"evidence"/"date-picker-intermediate.png"
        if (row.get("assertedIntermediate")!="Date: 2027-01-18"
                or row["evidence"].get("intermediate")!="evidence/date-picker-intermediate.png"
                or digest(middle)!=row["evidence"].get("intermediateSha256")):
            raise RuntimeError("Actual native Jan18 evidence identity mismatch")
        visual["actualDateMiddle"]=date_actual_middle(raw,before,middle,source_pts)
    visual_path=output/"raw"/f"{c}-terminal-visual.json"
    write_json(visual_path,visual)
    if not all(check["pass"] for check in visual.values()):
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
    visual["mp4"]=visual_terminal(mp4,before,after)
    visual["mp4Initial"]=visual_terminal(mp4,before,after,initial=True)
    if c=="date-picker":
        visual["mp4DateMiddle"]=date_actual_middle(mp4,before,middle,bpts)
        if not visual["mp4DateMiddle"]["pass"]:
            raise RuntimeError("Same native actual middle state not visible in MP4")
    def decoded(path):
        hashes=read_output("ffmpeg","-hide_banner","-loglevel","error","-i",str(path),
                           "-an","-fps_mode","passthrough","-f","framemd5","-")
        return [line.rsplit(",",1)[-1].strip() for line in hashes.splitlines() if line and not line.startswith("#")]
    raw_hashes,mp4_hashes=decoded(raw),decoded(mp4)
    if raw_hashes!=mp4_hashes or len(raw_hashes)!=len(apts):
        raise RuntimeError("Lossless remux altered original decoded samples")
    visual["decodedHashesIdentical"]=True
    write_json(visual_path,visual)
    if not visual["mp4"]["pass"] or not visual["mp4Initial"]["pass"]:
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
              presentation="Genuine native iOS26.2 original Advanced interaction; no artificial route animation or cadence marker",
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
    p.add_argument("--max-display-ms",type=int,default=25000)
    args=p.parse_args()
    inp,out=args.input.resolve(),args.output.resolve()
    chosen=args.components.split(",") if args.components else IDS
    expected=set(chosen)
    if len(expected)!=len(chosen) or not expected or not expected.issubset(IDS):raise RuntimeError("Unexpected native media subset")
    if inp==out:raise RuntimeError("Encode output must not overwrite original capture")
    raw_manifest=json.loads((inp/"native-capture-manifest.json").read_text())
    report=json.loads((inp/"capture-report.json").read_text())
    source=read_output("git","rev-parse","HEAD")
    run=f"https://github.com/{os.environ['GITHUB_REPOSITORY']}/actions/runs/{os.environ['GITHUB_RUN_ID']}"
    rows=raw_manifest["captures"]
    if (report.get("xctestExitCode")!=0 or report.get("missing") or report.get("captureErrors")
        or report.get("theme")!=args.theme
        or report.get("nativeStateVerified")!=len(expected) or report.get("sourceCommit")!=source
        or report.get("implementationSourceCommit")!=IMPLEMENTATION_SOURCE_COMMIT
        or len(rows)!=len(expected) or {r["componentId"] for r in rows}!=expected):
        raise RuntimeError("Incomplete or mismatched native Advanced source state capture")
    for row in rows:
        if (row.get("theme")!=args.theme or row.get("actualAppColorScheme")!=args.theme
            or row.get("actualSimulatorAppearance")!=args.theme or not row.get("themeProofToken")
            or row["sourceCommit"]!=source or row["captureCommit"]!=source
            or row["implementationSourceCommit"]!=IMPLEMENTATION_SOURCE_COMMIT
            or row["sourceRun"]!=run or row["sourceRenderer"]!="Original native SwiftUI component"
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
                                         "sourceRun":run,"theme":args.theme,"expected":len(expected),"verified":len(videos),
                                         "xctestExitCode":report["xctestExitCode"],"missing":missing,"captureErrors":errors})
    if missing:raise RuntimeError(f"Incomplete exact Advanced native media: {len(videos)}/{len(expected)} {errors}")

if __name__=="__main__":main()
