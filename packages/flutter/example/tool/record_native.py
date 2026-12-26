#!/usr/bin/env python3
"""Record real Flutter app via adb, validate individual H264 clips."""
import hashlib
import json
import pathlib
import re
import subprocess
import sys
import threading
import time
import os

PILOT = ["button", "checkbox", "switch", "accordion", "select",
         "motion-checkbox", "motion-bouncy-accordion", "motion-add-to-cart"]
TREATMENTS = {
    "button": "hold and press two buttons; count advances",
    "checkbox": "toggle two independent checkboxes",
    "switch": "toggle two independent switches",
    "accordion": "expand Returns and verify content",
    "select": "open selection and choose California",
    "motion-add-to-cart": "expand cart and increment quantity",
    "motion-checkbox": "activate checkbox and verify changed state",
    "motion-bouncy-accordion": "expand accordion and verify changed state",
}
def run(*cmd, **kwargs):
    return subprocess.run(cmd, check=True, text=True, **kwargs)

def main():
    dest = pathlib.Path(sys.argv[1]).resolve()
    output = dest / "flutter"
    output.mkdir(parents=True, exist_ok=True)
    serial = os.environ.get("ANDROID_SERIAL", "emulator-5554")
    adb = ["adb", "-s", serial]
    run(*adb, "shell", "wm", "size", "480x960")
    run(*adb, "shell", "wm", "density", "200")
    run(*adb, "shell", "settings", "put", "global", "window_animation_scale", "1")
    run(*adb, "shell", "settings", "put", "global", "transition_animation_scale", "1")
    run(*adb, "shell", "settings", "put", "global", "animator_duration_scale", "1")
    run(*adb, "shell", "settings", "put", "secure", "immersive_mode_confirmations", "confirmed")
    run(*adb, "shell", "settings", "put", "system", "show_touches", "0")
    run(*adb, "shell", "settings", "put", "system", "pointer_location", "0")
    run(*adb, "logcat", "-c")
    device = run(*adb, "shell", "getprop", "ro.product.model", capture_output=True).stdout.strip()
    android = run(*adb, "shell", "getprop", "ro.build.version.release", capture_output=True).stdout.strip()
    pending = {}
    passed = set()
    errors = []
    captures = []
    def capture(component, remote, process):
        try:
            rc = process.wait(timeout=22)
            if rc:
                raise RuntimeError(f"screenrecord exit {rc} for {component}")
            raw = dest / f".{component}.raw.mp4"
            run(*adb, "pull", remote, str(raw))
            run(*adb, "shell", "rm", "-f", remote)
            target = output / f"{component}.mp4"
            raw_meta = json.loads(run("ffprobe", "-v", "error", "-show_format", "-of", "json", str(raw), capture_output=True).stdout)
            raw_duration = float(raw_meta["format"]["duration"])
            assert raw_duration >= 1.2, (component, "native recording too short", raw_duration)
            run("ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", str(raw),
                "-an", "-vf", "scale=320:640:flags=lanczos,setsar=1,fps=30,tpad=stop_mode=clone:stop_duration=6,trim=duration=6",
                "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "23",
                "-preset", "fast", "-movflags", "+faststart", str(target))
            raw.unlink()
            meta = json.loads(run("ffprobe", "-v", "error", "-show_streams",
                "-show_format", "-of", "json", str(target), capture_output=True).stdout)
            streams = meta["streams"]
            assert len(streams) == 1 and streams[0]["codec_name"] == "h264", (component, "video codec or stream count", streams)
            video = streams[0]
            assert video["pix_fmt"] == "yuv420p" and (video["width"], video["height"]) == (320, 640), (component, "format", video)
            duration = float(meta["format"]["duration"])
            assert 5 <= duration <= 7.5, (component, duration)
            assert int(video.get("nb_frames", 0)) >= 30, (component, "frame count", video.get("nb_frames"))
            # Verify full decode and ensure recording is not a frozen frame.
            run("ffmpeg", "-v", "error", "-i", str(target), "-f", "null", "-")
            hashes = run("ffmpeg", "-v", "error", "-i", str(target), "-f", "framemd5", "-",
                capture_output=True).stdout.splitlines()
            distinct = {line.rsplit(",", 1)[-1].strip() for line in hashes if not line.startswith("#")}
            assert len(distinct) > 4, (component, "frozen recording")
            captures.append({"componentId": component, "framework": "flutter",
                "device": {"platform": "Android", "name": device, "osVersion": android, "simulator": True},
                "sourceCommit": os.environ["GITHUB_SHA"], "sourceRun": f"https://github.com/{os.environ['GITHUB_REPOSITORY']}/actions/runs/{os.environ['GITHUB_RUN_ID']}",
                "file": f"flutter/{component}.mp4", "interaction": TREATMENTS[component],
                "durationMs": round(duration * 1000), "nativeRecordedDurationMs": round(raw_duration * 1000),
                "presentation": "native screen recording, final idle frame held when Android omits duplicate frames", "sha256": hashlib.sha256(target.read_bytes()).hexdigest(),
                "bytes": target.stat().st_size, "codec": "h264", "width": 320, "height": 640,
                "pixel_format": "yuv420p", "silent": True})
            print(f"CAPTURE_VALIDATED {component} {duration:.3f}s {target.stat().st_size} bytes", flush=True)
        except Exception as exc:
            errors.append(f"{component}: {type(exc).__name__}: {exc}")
    threads = []
    def handle_marker(line):
        match = re.search(r"SPAN_VIDEO_(READY|PASS):([a-z0-9-]+)", line)
        if not match:
            return
        event, component = match.groups()
        if component not in PILOT:
            errors.append(f"Unexpected marker {component}")
            return
        if event == "PASS":
            passed.add(component)
            return
        if component in pending:
            return
        remote = f"/sdcard/span-{component}.mp4"
        record = subprocess.Popen([*adb, "shell", "screenrecord", "--size", "320x640",
            "--bit-rate", "1500000", "--time-limit", "6", remote])
        pending[component] = record
        thread = threading.Thread(target=capture, args=(component, remote, record), daemon=True)
        thread.start()
        threads.append(thread)
        print(f"CAPTURE_STARTED {component}", flush=True)
    test = subprocess.Popen(["flutter", "test", "integration_test/video_capture_test.dart",
        "-d", serial, "--reporter", "expanded", "--dart-define=SPAN_RECORDING=true"],
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, bufsize=1)
    try:
        assert test.stdout
        for line in test.stdout:
            print(line, end="", flush=True)
            handle_marker(line)
        if test.wait():
            raise RuntimeError("Native integration test failed")
        for thread in threads:
            thread.join(timeout=30)
        assert not errors, errors
        assert passed == set(PILOT), ("interaction markers", passed)
        assert {c["componentId"] for c in captures} == set(PILOT), ("capture IDs", captures)
        for clip in captures:
            clip["interactionVerified"] = True
        manifest = {"schemaVersion": 1, "source": "native Android screenrecord of actual Flutter app",
            "coverage": "pilot", "videos": sorted(captures, key=lambda c: c["componentId"])}
        (dest / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
        print(f"MANIFEST_VALIDATED {len(captures)} real native clips", flush=True)
    finally:
        if test.poll() is None:
            test.terminate()
        for process in pending.values():
            if process.poll() is None:
                process.terminate()
        run(*adb, "shell", "wm", "size", "reset")
        run(*adb, "shell", "wm", "density", "reset")

if __name__ == "__main__":
    main()
