#!/usr/bin/env python3
"""Capture nine single-gesture, unaltered native iOS simulator v2 clips.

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
    "button-press": ("button", "primary", "hold", "press", 350),
    "switch-select": ("switch", "default", "hold", "select", 350),
    "switch-deselect": ("switch", "default", "hold", "deselect", 350),
    "slider-increase": ("slider", "horizontal", "drag", "increase", 400),
    "slider-decrease": ("slider", "horizontal", "drag", "decrease", 400),
    "tabs-long": ("tabs", "primary", "tap", "long", 0),
    "tabs-short": ("tabs", "primary", "tap", "short", 0),
    "select-open": ("select", "popover", "tap", "open", 0),
    "select-choose": ("select", "popover", "tap", "choose", 0),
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
            if done["actualBefore"] != marker["expectedBefore"] or done["actualAfter"] not in marker["expectedAfterAny"]:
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
    sample = output("ffmpeg", "-hide_banner", "-loglevel", "error", "-i", str(raw),
                    "-vf", "fps=12,scale=240:-2:flags=area,format=gray", "-an", "-f", "framemd5", "-")
    hashes = {line.rsplit(",", 1)[-1].strip() for line in sample.splitlines()
              if line and not line.startswith("#")}
    if len(hashes) < 3:
        raise RuntimeError(f"Expected at least three distinct real video frames: {identifier}")
    width, height = int(video["width"]), int(video["height"])
    scale = width / marker["appFrame"]["width"]
    release_evidence = None
    if identifier == "button-press":
        initial = bounds(marker["targetFrame"], scale)
        final = bounds(done["targetFrameAfter"], scale)
        x = round(initial[0] + (initial[2]-initial[0])*0.25)
        y = round((initial[1]+initial[3])/2)
        # Actual screenshot pixels and actual decoded native frame samples.
        # This gate catches a frozen pressed overlay/scale even if the action
        # callback increments the bound count correctly.
        def rgb_samples(path):
            values = subprocess.check_output([
                "ffmpeg","-hide_banner","-loglevel","error","-i",str(path),
                "-vf",f"format=rgb24,crop=1:1:{x}:{y}",
                "-an","-fps_mode","passthrough","-pix_fmt","rgb24","-f","rawvideo","-"
            ])
            return [list(values[i:i+3]) for i in range(0,len(values),3)]
        orig = rgb_samples(before)[0]
        released = rgb_samples(after)[0]
        press_samples = rgb_samples(raw)
        target = [53,146,249]
        def distance(a,b):
            return sum(abs(i-j) for i,j in zip(a,b))
        released_width_error = abs((initial[2]-initial[0])-(final[2]-final[0]))
        release_evidence = {
            "samplePx": [x,y], "beforeRGB": orig, "releasedRGB": released,
            "closestRecordedPressRGB": min(press_samples,key=lambda rgb: distance(rgb,target)),
            "widthErrorPx": released_width_error,
            "sourceNormalRGB": [4,133,247], "sourcePressedRGB": target,
            "decodedOriginalFrames": len(press_samples)
        }
        write_json(dest / "button-press-release-evidence.json", release_evidence)
        if (distance(orig,[4,133,247])>6 or distance(orig,released)>6
                or released_width_error>3
                or min(distance(rgb,target) for rgb in press_samples)>22):
            raise RuntimeError(f"Native button failed actual visual press/release: {release_evidence}")
    payload = {
        "componentId": component, "variant": variant, "fixture": "motion-reference-v2",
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
        "captureMethod": "simctl H264 original unaltered VFR capture; XCUI token handshake; no crop/retime/held frames",
        "appFramePoints": marker["appFrame"],

        "gestureStartPx": [round(marker["gestureStart"]["x"]*scale),round(marker["gestureStart"]["y"]*scale)],
        "gestureEndPx": [round(marker["gestureEnd"]["x"]*scale),round(marker["gestureEnd"]["y"]*scale)],
        "sliderTrackBoundsPx": bounds(marker["trackFrame"], scale) if marker["trackFrame"] else None,
        "targetAfterPx": bounds(done["targetFrameAfter"], scale),
        "targetAfterKind": done["targetAfterKind"],
        "geometryBasis": "Actual XCUI target bounds; slider thumb 28x20 source geometry within observed track bounds",
        "gestureDurationNote": "XCUI drag configured distance divided by 400ms velocity, with 50ms initial hold; duration is nominal, measure actual onset and final PTS",

        "assertedBefore": done["actualBefore"], "assertedAfter": done["actualAfter"],
        "gestureDispatchSecondsAfterHostRecordStart": done["gestureInvokedEpoch"] - started_epoch,
        "gestureDispatchNote": "Approximate XCUI invocation, not native touch onset. Derive onset from raw frames.",
        "buttonReleaseEvidence": release_evidence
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
                                   "-only-testing:SpanCatalogUITests/SpanCatalogUITests/testMotionParityV2Recording",
                                   "-resultBundlePath", str(scratch / "motion.xcresult"), "CODE_SIGNING_ALLOWED=NO"],
                                  stdout=log, stderr=subprocess.STDOUT)
        deadline = time.monotonic() + 600  # Cold XCTest runner launch on a shared simulator may exceed 3 minutes.
        try:
            while tester.poll() is None:
                if time.monotonic() > deadline:
                    raise RuntimeError("No token-specific XCTest marker before the permitted initial launch or per-gesture deadline")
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
    write_json(dest / "manifest.json", {"schemaVersion": 1, "fixture":"motion-reference-v2", "videos": results, "xctestExitCode": code,
                                       "missing": sorted(set(EXPECTED) - seen)})
    if code or seen != set(EXPECTED):
        raise RuntimeError(f"XCTest {code}, verified {sorted(seen)} of {sorted(EXPECTED)}")

if __name__ == "__main__":
    main()
