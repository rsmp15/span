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

IDS=["autocomplete","combo-box","morph-tabs","number-stepper","progress-bar","progress-circle","date-picker",
     "flip-card","timeline","model-selector","chat-attachment","motion-parallax-carousel","motion-stack-carousel",
     "motion-swipe-actions","motion-draggable-card"]
IMPLEMENTATION_SOURCE_COMMIT="2836604256980b4cde8aea6b16beffbd0b08e052"

def command(*args,**kwargs):return subprocess.run(args,check=True,text=True,**kwargs)
def read_output(*args):return command(*args,capture_output=True).stdout.strip()
def digest(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def write_json(path,value):path.write_text(json.dumps(value,indent=2)+"\n")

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
    if distinct<2:raise RuntimeError(f"No genuine native changing frames: {c}")
    mp4=output/"swiftui"/f"{c}.mp4"
    # Actual source speed unchanged; CFR may repeat/drop original frames.
    # If the source is under five seconds, only its real last frame is held.
    seconds=max(5.0,raw_ms/1000)
    command("ffmpeg","-hide_banner","-loglevel","error","-y","-i",str(raw),"-t",str(seconds),
            "-vf","scale=720:-2:flags=lanczos,fps=30,tpad=stop_mode=clone:stop_duration=5.0",
            "-an","-c:v","libx264","-pix_fmt","yuv420p","-crf","22","-preset","fast","-movflags","+faststart",str(mp4))
    result=json.loads(read_output("ffprobe","-v","error","-show_streams","-show_format","-of","json",str(mp4)))
    streams=result["streams"];video=next((v for v in streams if v["codec_type"]=="video"),None)
    duration=round(float(result["format"]["duration"])*1000)
    if (not video or len(streams)!=1 or video["codec_name"]!="h264" or video["pix_fmt"]!="yuv420p"
            or video["height"]<=video["width"] or not 2000<=duration<=max_ms+34
            or mp4.stat().st_size>25*1024*1024):
        raise RuntimeError(f"Invalid actual native MP4 presentation: {c}")
    contact=output/"evidence"/f"{c}-contact.jpg"
    command("ffmpeg","-hide_banner","-loglevel","error","-y","-i",str(mp4),
            "-vf",f"fps={5/(duration/1000):.8f},scale=180:-2,tile=5x1","-frames:v","1",str(contact))
    evidence=dict(row["evidence"],contact=str(contact.relative_to(output)),
                  frameMetadata=str(frame_meta.relative_to(output)))
    meta=dict(row,file=f"swiftui/{c}.mp4",durationMs=duration,sourceDurationMs=raw_ms,
              heldLastFrameMs=max(0,duration-raw_ms),width=video["width"],height=video["height"],
              bytes=mp4.stat().st_size,sha256=digest(mp4),nativeFrameCount=len(pts),
              nativeUniquePtsCount=len(set(pts)),nativeFirstPts=pts[0],nativeLastPts=pts[-1],
              distinctNativeFrameHashes=distinct,gestureSourceWidth=width,gestureSourceHeight=height,
              presentation="Genuine native iOS26.2 original Advanced interaction; no artificial route animation or cadence marker",
              encodePolicy="Original playback speed; CFR 30 repeats/drops existing source frames, no interpolation. Any final actual frame hold labeled.",
              evidence=evidence)
    write_json(output/"raw"/f"{c}-metadata.json",meta)
    return meta

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--input",type=Path,required=True)
    p.add_argument("--output",type=Path,required=True)
    p.add_argument("--max-display-ms",type=int,default=25000)
    args=p.parse_args()
    inp,out=args.input.resolve(),args.output.resolve()
    if inp==out:raise RuntimeError("Encode output must not overwrite original capture")
    raw_manifest=json.loads((inp/"native-capture-manifest.json").read_text())
    report=json.loads((inp/"capture-report.json").read_text())
    source=read_output("git","rev-parse","HEAD")
    run=f"https://github.com/{os.environ['GITHUB_REPOSITORY']}/actions/runs/{os.environ['GITHUB_RUN_ID']}"
    rows=raw_manifest["captures"]
    if (report.get("xctestExitCode")!=0 or report.get("missing") or report.get("captureErrors")
        or report.get("nativeStateVerified")!=len(IDS) or report.get("sourceCommit")!=source
        or report.get("implementationSourceCommit")!=IMPLEMENTATION_SOURCE_COMMIT
        or len(rows)!=len(IDS) or {r["componentId"] for r in rows}!=set(IDS)):
        raise RuntimeError("Incomplete or mismatched native Advanced source state capture")
    for row in rows:
        if (row["sourceCommit"]!=source or row["captureCommit"]!=source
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
    missing=sorted(set(IDS)-{v["componentId"] for v in videos})
    write_json(out/"manifest.json",{"schemaVersion":1,"videos":sorted(videos,key=lambda v:v["componentId"])})
    write_json(out/"capture-report.json",{"sourceCommit":source,"implementationSourceCommit":IMPLEMENTATION_SOURCE_COMMIT,
                                         "sourceRun":run,"expected":len(IDS),"verified":len(videos),
                                         "xctestExitCode":report["xctestExitCode"],"missing":missing,"captureErrors":errors})
    if missing:raise RuntimeError(f"Incomplete exact Advanced native media: {len(videos)}/{len(IDS)} {errors}")

if __name__=="__main__":main()
