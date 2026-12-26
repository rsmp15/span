#!/usr/bin/env python3
"""Capture four single-gesture, unaltered native iOS simulator clips.

The actual Span SwiftUI view is measured by XCUI (not a mocked canvas),
and the host waits token-by-token before every native gesture. Raw MOV and
per-frame original PTS are preserved; still screenshots are separate evidence.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import plistlib
import signal
import subprocess
import time

BUNDLE = "dev.span.catalog"
EXPECTED = {
    "accordion-expand": ("accordion", "default", "tap", "expand", 0),
    "accordion-collapse": ("accordion", "default", "tap", "collapse", 0),
    "checkbox-select": ("checkbox", "primary", "hold", "select", 350),
    "checkbox-deselect": ("checkbox", "primary", "hold", "deselect", 350),
}

def cmd(*args, **kwargs):
    return subprocess.run(args, check=True, text=True, **kwargs)

def output(*args):
    return cmd(*args, capture_output=True).stdout.strip()

def write_json(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_suffix(".tmp")
    temporary.write_text(json.dumps(data, indent=2) + "\n")
    os.replace(temporary, path)

def matching_marker(path, token, timeout):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        try:
            marker = json.loads(path.read_text())
            if marker.get("token") == token:
                return marker
        except (OSError, json.JSONDecodeError):
            pass
        time.sleep(0.08)
    raise RuntimeError(f"Missing token-specific acknowledgment: {path}")

def device_info(udid):
    devices = json.loads(output("xcrun", "simctl", "list", "devices", "available", "-j"))["devices"]
    for runtime, rows in devices.items():
        for row in rows:
            if row["udid"] == udid:
                return {"name": row["name"], "sdk": runtime.split(".iOS-")[-1].replace("-", ".")}
    raise RuntimeError("Selected iOS simulator not found")

def configure_xctestrun(derived):
    files = list((derived / "Build" / "Products").rglob("*.xctestrun"))
    if len(files) != 1:
        raise RuntimeError(f"Expected one xctestrun, found {files}")
    path = files[0]
    with path.open("rb") as f:
        value = plistlib.load(f)
    matched = 0
    def visit(node):
        nonlocal matched
        if isinstance(node, dict):
            if "TestBundlePath" in node and "SpanCatalogUITests" in str(node["TestBundlePath"]):
                node.setdefault("EnvironmentVariables", {})["SPAN_RECORDING_ENABLED"] = "1"
                matched += 1
            for child in node.values():
                visit(child)
        elif isinstance(node, list):
            for child in node:
                visit(child)
    visit(value)
    if not matched:
        raise RuntimeError("UI test target missing from xctestrun")
    with path.open("wb") as f:
        plistlib.dump(value, f)
    return path

def bounds(frame, scale):
    return [round(frame["x"] * scale), round(frame["y"] * scale),
            round((frame["x"] + frame["width"]) * scale),
            round((frame["y"] + frame["height"]) * scale)]

def record(udid, marker, runner_docs, dest, scratch, device, sha, run):
    identifier, token = marker["id"], marker["token"]
    component, variant, gesture, transition, duration_ms = EXPECTED[identifier]
    raw = dest / f"{identifier}.mov"
    before = dest / f"{identifier}-before.png"
    after = dest / f"{identifier}-after.png"
    record_log = scratch / f"{identifier}-record.log"
    command_file = runner_docs / "span-motion-command.json"
    cmd("xcrun", "simctl", "io", udid, "screenshot", str(before), capture_output=True)
    complete = False
    done = None
    started_epoch = None
    with record_log.open("w") as log:
        recorder = subprocess.Popen(["xcrun", "simctl", "io", udid, "recordVideo",
                                     "--codec=h264", "--force", str(raw)],
                                    stdout=log, stderr=subprocess.STDOUT)
        try:
            deadline = time.monotonic() + 25
            while time.monotonic() < deadline:
                if "Recording started" in record_log.read_text(errors="replace"):
                    break
                if recorder.poll() is not None:
                    raise RuntimeError("simctl exited before recording acknowledgment")
                time.sleep(0.08)
            else:
                raise RuntimeError("simctl recording start not acknowledged")
            started_epoch = time.time()
            write_json(command_file, {"token": token, "phase": "perform"})
            done = matching_marker(runner_docs / "span-motion-done.json", token, 45)
            if done["actualBefore"] != marker["expectedBefore"] or done["actualAfter"] != marker["expectedAfter"]:
                raise RuntimeError("Native state assertion mismatch")
            time.sleep(0.2)
            complete = True
        finally:
            if recorder.poll() is None:
                recorder.send_signal(signal.SIGINT)
            try:
                recorder.wait(timeout=25)
            except subprocess.TimeoutExpired:
                recorder.terminate()
                recorder.wait(timeout=10)
            complete = complete and "Wrote video to:" in record_log.read_text(errors="replace")
            if complete:
                try:
                    cmd("xcrun", "simctl", "io", udid, "screenshot", str(after), capture_output=True)
                except subprocess.CalledProcessError:
                    complete = False
            write_json(command_file, {"token": token, "phase": "finished" if complete else "failed"})
    if not complete or not raw.is_file() or not raw.stat().st_size or done is None:
        raise RuntimeError(f"Incomplete native recording boundary: {identifier}")
    probe = json.loads(output("ffprobe", "-v", "error", "-select_streams", "v:0", "-show_streams",
                              "-show_frames", "-show_format", "-of", "json", str(raw)))
    write_json(dest / f"{identifier}-ffprobe.json", probe)
    frames = probe.get("frames", [])
    video = probe["streams"][0]
    timestamps = [float(f["best_effort_timestamp_time"]) for f in frames if "best_effort_timestamp_time" in f]
    if len(timestamps) < 3 or timestamps[-1] <= timestamps[0]:
        raise RuntimeError("Insufficient original video presentation timestamps")
    # Hash actual decoded sample frames. This is evidence, not a modification
    # of the raw recording; neither timestamps nor playback are normalized.
    width, height = int(video["width"]), int(video["height"])
    scale = width / marker["appFrame"]["width"]
    target = bounds(marker["targetFrame"], scale)
    if component == "accordion":
        f1, f2 = bounds(marker["followerFrame"], scale), bounds(done["followerFrameAfter"], scale)
        region = [min(target[0], f1[0], f2[0]), min(target[1], f1[1], f2[1]),
                  max(target[2], f1[2], f2[2]), max(target[3], f1[3], f2[3])]
    else:
        region = target
    left, top, right, bottom = [(v // 2) * 2 for v in region]
    # Measure only the native control/follower ROI; a diagnostic cadence
    # witness outside the ROI must never count toward component motion.
    sample = output("ffmpeg", "-hide_banner", "-loglevel", "error", "-i", str(raw),
                    "-vf", f"crop={right-left}:{bottom-top}:{left}:{top},scale=240:-2:flags=area,format=gray",
                    "-an", "-fps_mode", "passthrough", "-f", "framemd5", "-")
    hashes = {line.rsplit(",",1)[-1].strip() for line in sample.splitlines()
              if line and not line.startswith("#")}
    if len(hashes) < 2:
        raise RuntimeError(f"Native control ROI did not change: {identifier}")
    follower_motion = None
    if component == "accordion":
        # Analysis of actual decoded native frames, not fabricated video.
        # Crop away the cadence witness and detect the known native green
        # follower marker from the original test fixture at every real PTS.
        sample_w = 272
        sample_h = max(2, round((bottom-top)*sample_w/(right-left)/2)*2)
        raw_rgb = subprocess.check_output(["ffmpeg","-hide_banner","-loglevel","error","-i",str(raw),
                     "-vf",f"crop={right-left}:{bottom-top}:{left}:{top},scale={sample_w}:{sample_h}:flags=area,format=rgb24",
                     "-an","-fps_mode","passthrough","-f","rawvideo","-"],stderr=subprocess.DEVNULL)
        size = sample_w*sample_h*3
        if len(raw_rgb)//size != len(timestamps):
            raise RuntimeError(f"Original decoded frame count disagrees with actual PTS: {identifier}")
        centroids=[]
        data=memoryview(raw_rgb)
        for i,pts in enumerate(timestamps):
            image=data[i*size:(i+1)*size]
            count=0;total=0
            for y in range(sample_h):
                row=y*sample_w*3
                for x in range(sample_w):
                    at=row+x*3
                    rr,gg,bb=image[at],image[at+1],image[at+2]
                    if gg>100 and gg-rr>60 and gg-bb>55:
                        count+=1;total+=y+0.5
            centroid=top+(total/count)*(bottom-top)/sample_h if count else None
            centroids.append([pts,centroid])
        first,last=centroids[0][1],centroids[-1][1]
        if first is None or last is None or abs(last-first)<20:
            raise RuntimeError(f"Actual follower endpoint missing or stationary: {identifier}")
        active=[[pts,y] for pts,y in centroids if y is not None and abs(y-first)>3 and abs(y-last)>3]
        follower_motion={"firstY":first,"lastY":last,"intermediateCount":len(active),
                         "intermediateDistinctY":len({round(y) for _,y in active}),
                         "actualIntermediateSamples":active,"actualEveryFrameCentroids":centroids}
        write_json(dest/f"{identifier}-follower-motion.json",follower_motion)
        if len(active)<2 or follower_motion["intermediateDistinctY"]<2:
            raise RuntimeError(f"No adequate true intermediate follower movement in original frames: {identifier}: {len(active)}")
    payload = {
        "componentId": component, "variant": variant, "fixture": "motion-reference-v1-cadence", "captureCadenceMarker": True,
        "theme": "light", "reducedMotion": False, "platform": "ios-simulator",
        "gesture": gesture, "transition": transition, "gestureDurationMs": duration_ms,
        "gestureBoundsPx": bounds(marker["targetFrame"], scale),
        "widthPx": width, "heightPx": height, "density": scale,
        "avgFrameRate": video["avg_frame_rate"], "rFrameRate": video["r_frame_rate"],
        "sdk": device["sdk"], "device": device["name"],
        "sourceCommit": sha, "sourceRun": run, "clip": raw.name,
        "sha256": hashlib.sha256(raw.read_bytes()).hexdigest(),
        "before": before.name, "after": after.name,
        "beforeSha256": hashlib.sha256(before.read_bytes()).hexdigest(),
        "afterSha256": hashlib.sha256(after.read_bytes()).hexdigest(),
        "frameMetadata": f"{identifier}-ffprobe.json", "distinctSampleFrames": len(hashes),
        "nativeFrameCount": len(timestamps), "nativeFirstPts": timestamps[0], "nativeLastPts": timestamps[-1],
        "cadenceWitnessBoundsPx": [round(width-scale*16), round(height-scale*16), round(width-scale*8), round(height-scale*8)],
        "componentSampleBoundsPx": [left,top,right,bottom],
        "cadenceWitnessNote":"Diagnostic native 60Hz 8x8pt binary square outside component and follower ROIs; excluded from component frame hashes and comparison. Not a product preview.",
        "componentDistinctDecodedFrameHashes": len(hashes),
        "accordionFollowerMotion": follower_motion,
        "captureMethod": "simctl H264 original unaltered VFR capture; XCUI token handshake; no crop/retime/held frames",
        "appFramePoints": marker["appFrame"],
        "followerBeforePx": bounds(marker["followerFrame"], scale),
        "followerAfterPx": bounds(done["followerFrameAfter"], scale),
        "checkboxFramePx": bounds(marker["checkboxFrame"], scale),
        "targetAfterPx": bounds(done["targetFrameAfter"], scale),
        "assertedBefore": done["actualBefore"], "assertedAfter": done["actualAfter"],
        "gestureDispatchSecondsAfterHostRecordStart": done["gestureInvokedEpoch"] - started_epoch,
        "gestureDispatchNote": "Approximate XCUI invocation, not native touch onset. Derive onset from raw frames."
    }
    write_json(dest / f"{identifier}.json", payload)
    print(f"Recorded {identifier}, {width}x{height}, {len(timestamps)} actual PTS, {len(hashes)} distinct sampled frames", flush=True)
    return payload

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--device", required=True)
    parser.add_argument("--derived", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--scratch", type=Path, required=True)
    args = parser.parse_args()
    dest, scratch, derived = args.output.resolve(), args.scratch.resolve(), args.derived.resolve()
    dest.mkdir(parents=True, exist_ok=True)
    scratch.mkdir(parents=True, exist_ok=True)
    sha = output("git", "rev-parse", "HEAD")
    run = f"https://github.com/{os.environ['GITHUB_REPOSITORY']}/actions/runs/{os.environ['GITHUB_RUN_ID']}"
    device = device_info(args.device)
    app = derived / "Build" / "Products" / "Debug-iphonesimulator" / "SpanCatalog.app"
    cmd("xcrun", "simctl", "install", args.device, str(app))
    runner_app = derived / "Build" / "Products" / "Debug-iphonesimulator" / "SpanCatalogUITests-Runner.app"
    with (runner_app / "Info.plist").open("rb") as f:
        runner_bundle = plistlib.load(f)["CFBundleIdentifier"]
    xctestrun = configure_xctestrun(derived)
    runner_docs = None
    ready = None
    tokens, seen = set(), set()
    results = []
    code = 1
    with (scratch / "xcode-motion-tests.log").open("w") as log:
        tester = subprocess.Popen(["xcodebuild", "test-without-building", "-xctestrun", str(xctestrun),
                                   "-destination", f"platform=iOS Simulator,id={args.device}",
                                   "-parallel-testing-enabled", "NO",
                                   "-only-testing:SpanCatalogUITests/SpanCatalogUITests/testMotionParityRecording",
                                   "-resultBundlePath", str(scratch / "motion.xcresult"), "CODE_SIGNING_ALLOWED=NO"],
                                  stdout=log, stderr=subprocess.STDOUT)
        deadline = time.monotonic() + 600 # Permit genuine cold XCTest runner startup; strict per-gesture deadline remains 180s.
        try:
            while tester.poll() is None:
                if time.monotonic() > deadline:
                    raise RuntimeError("No new token-specific XCTest marker in 180 seconds")
                if runner_docs is None or ready is None or not ready.exists():
                    try:
                        runner_docs = Path(output("xcrun", "simctl", "get_app_container",
                                                  args.device, runner_bundle, "data")) / "Documents"
                        ready = runner_docs / "span-motion-ready.json"
                    except subprocess.CalledProcessError:
                        pass
                    time.sleep(0.2)
                    continue
                try:
                    marker = json.loads(ready.read_text())
                except (OSError, json.JSONDecodeError):
                    time.sleep(0.1)
                    continue
                identifier, token = marker["id"], marker["token"]
                if token in tokens:
                    time.sleep(0.1)
                    continue
                if identifier not in EXPECTED or identifier in seen:
                    raise RuntimeError(f"Unexpected recording marker: {marker}")
                tokens.add(token)
                results.append(record(args.device, marker, runner_docs, dest, scratch, device, sha, run))
                seen.add(identifier)
                deadline = time.monotonic() + 180
            code = tester.wait()
        finally:
            if tester.poll() is None:
                tester.terminate()
                try:
                    tester.wait(timeout=15)
                except subprocess.TimeoutExpired:
                    tester.kill()
                    tester.wait()
    write_json(dest / "manifest.json", {"schemaVersion": 1, "fixture": "motion-reference-v1-cadence", "videos": results, "xctestExitCode": code,
                                       "missing": sorted(set(EXPECTED) - seen)})
    if code or seen != set(EXPECTED):
        raise RuntimeError(f"XCTest {code}, verified {sorted(seen)} of {sorted(EXPECTED)}")

if __name__ == "__main__":
    main()
