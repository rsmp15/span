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
ALL_IDS = ["accordion","alert","avatar","bottom-sheet","button","card","checkbox","chip","close-button","control-field","description","dialog","field-error","glass-view","input","input-group","input-otp","label","link-button","list-group","menu","motion-add-to-cart","motion-agent-activity","motion-alert","motion-animated-badge","motion-approval-card","motion-avatar-group","motion-before-after","motion-bookmark-button","motion-bottom-sheet","motion-bouncy-accordion","motion-button","motion-card","motion-checkbox","motion-citations","motion-code-block","motion-color-picker","motion-confetti","motion-copy-button","motion-donut","motion-expandable-control","motion-file-diff","motion-follow-button","motion-image-generation","motion-image-viewer","motion-input","motion-keypad","motion-like-button","motion-line-chart","motion-loader","motion-loading-states","motion-lock-toggle","motion-menu","motion-message","motion-message-bubble","motion-message-scroller","motion-morphing-modal","motion-multi-select","motion-mute-toggle","motion-notification-bell","motion-number","motion-otp-input","motion-prompt-input","motion-radio","motion-range-slider","motion-select","motion-slide-button","motion-sortable-stack","motion-sparkline","motion-star-rating","motion-streaming-response","motion-swipe-deck","motion-swipeable-list","motion-switch","motion-tabs","motion-text-animation","motion-toast","motion-todo-list","motion-tool-approval","motion-tool-result","motion-upvote-button","motion-voice-orb","motion-wheel-picker","popover","portal","pressable-feedback","radio","radio-group","scroll-shadow","search-field","select","separator","skeleton","skeleton-group","slider","spinner","sub-menu","surface","switch","tabs","tag-group","text","text-area","text-field","theme-background","toast"]
STATIC = ["avatar","chip","text","surface","separator","glass-view","theme-background","spinner"]
TREATMENTS.update({"close-button":"Dismiss message with actual close button","link-button":"Tap Terms and verify selection","pressable-feedback":"Press feedback control and verify press counter","tag-group":"Select Travel and verify tag selection","description":"Enter invalid email and verify description changes","input":"Enter sample email with keyboard hidden","input-group":"Enter sample password and reveal text","input-otp":"Enter six digits and verify completion","label":"Enter sample username in labeled field","control-field":"Toggle control field","field-error":"Toggle live validation error","search-field":"Enter sample query in search field","text-area":"Enter message in native text area","text-field":"Enter sample email into labeled text field","radio":"Toggle radio","radio-group":"Choose express shipping","slider":"Move volume slider and verify output change","tabs":"Switch to appearance tab","card":"Add to cart and verify feedback","list-group":"Tap account item and verify feedback","scroll-shadow":"Scroll list to expose additional rows","skeleton":"Toggle loading state to real content","skeleton-group":"Toggle grouped loading state to real content","alert":"Dismiss alert, restore it, and dismiss again","bottom-sheet":"Open bottom sheet, dismiss with Later, reopen and verify content","dialog":"Open dialog and verify content","menu":"Open menu and choose New file","sub-menu":"Open preferences submenu and select Dark","popover":"Open fact popover","toast":"Show success toast","portal":"Open portal and verify overlay","motion-keypad":"Enter three digits via native keypad","motion-input":"Enter sample text and validate","motion-otp-input":"Enter verification digits and verify success","motion-prompt-input":"Enter prompt and submit","motion-color-picker":"Move native hue slider","motion-range-slider":"Move native range slider","motion-star-rating":"Rate four stars","motion-select":"Expand options then select a value","motion-tabs":"Select second tab","motion-radio":"Select second radio value","motion-multi-select":"Select an option","motion-before-after":"Drag image comparison reveal","motion-slide-button":"Drag thumb to confirm","motion-swipe-deck":"Swipe top card","motion-swipeable-list":"Swipe first list item to dismiss","motion-wheel-picker":"Scroll native wheel picker"})
for name in STATIC:
    TREATMENTS[name] = "Static/idle native render; no interaction asserted"
for name in ALL_IDS:
    TREATMENTS.setdefault(name, "Activate native component; assert semantic state transition")
def run(*cmd, **kwargs):
    return subprocess.run(cmd, check=True, text=True, **kwargs)

def main():
    dest = pathlib.Path(sys.argv[1]).resolve()
    mode = os.environ.get("SPAN_VIDEO_MODE", "pilot")
    index = int(os.environ.get("SPAN_VIDEO_SHARD", "0"))
    count = int(os.environ.get("SPAN_VIDEO_SHARDS", "1"))
    names = PILOT if mode == "pilot" else ALL_IDS
    selected = [name for i, name in enumerate(names) if i % count == index]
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
    run(*adb, "shell", "screenrecord", "--size", "320x640", "--time-limit", "1", "/sdcard/span-warmup.mp4")
    run(*adb, "shell", "rm", "-f", "/sdcard/span-warmup.mp4")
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
            assert component in STATIC or raw_duration >= 1.2, (component, "native recording too short", raw_duration)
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
            assert component in STATIC or len(distinct) > 4, (component, "frozen recording")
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
        if component not in selected:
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
        "-d", serial, "--reporter", "expanded", "--dart-define=SPAN_RECORDING=true", f"--dart-define=SPAN_VIDEO_MODE={mode}", f"--dart-define=SPAN_VIDEO_SHARD={index}", f"--dart-define=SPAN_VIDEO_SHARDS={count}"],
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, bufsize=1)
    try:
        assert test.stdout
        for line in test.stdout:
            print(line, end="", flush=True)
            handle_marker(line)
        status = test.wait()
        if status:
            errors.append(f"Native integration test exit {status}")
        for thread in threads:
            thread.join(timeout=30)
        # Retain only actual captured clips whose native interaction/render
        # assertion completed successfully, even if a later test/device fails.
        valid = [clip for clip in captures if clip["componentId"] in passed]
        ids = {clip["componentId"] for clip in valid}
        for target in output.glob("*.mp4"):
            if target.stem not in ids:
                target.unlink()
        complete = ids == set(selected) and passed == set(selected) and not errors
        for clip in valid:
            clip["interactionVerified"] = clip["componentId"] not in STATIC
        manifest = {"schemaVersion": 1,
            "source": "native Android screenrecord of actual Flutter app",
            "coverage": mode if complete else "partial",
            "shard": index, "shards": count,
            "expected": selected, "missing": sorted(set(selected)-ids),
            "errors": errors,
            "videos": sorted(valid, key=lambda c: c["componentId"])}
        (dest / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
        print(f"MANIFEST_VALIDATED {len(valid)} real native clips; missing {manifest['missing']}", flush=True)
        if not complete:
            raise RuntimeError(f"Partial native video evidence: {manifest['missing']}; {errors}")
    finally:
        if test.poll() is None:
            test.terminate()
        for process in pending.values():
            if process.poll() is None:
                process.terminate()
        subprocess.run([*adb, "shell", "wm", "size", "reset"], check=False)
        subprocess.run([*adb, "shell", "wm", "density", "reset"], check=False)

if __name__ == "__main__":
    main()
