#!/usr/bin/env python3
"""Record the real Span Android APK on a disposable CI emulator.

No generated motion or picture sequences are used: each file comes from Android
screenrecord and is normalized with FFmpeg. The app's debug route only opens
an existing detail page. The pilot is strict; unresolved non-pilot controls
are clearly recorded as static previews rather than claimed as interactions.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import tempfile
import threading
import time
import xml.etree.ElementTree as ET
from datetime import datetime, timezone
from pathlib import Path

PILOT = ("button", "checkbox", "switch", "accordion", "select",
         "motion-checkbox", "motion-bouncy-accordion", "motion-add-to-cart")
PACKAGE = "dev.span.catalog"
SCREEN = (720, 1280)
SECONDS = 5
OUTPUT_SECONDS = 3.8
# Each intended tap targets actual accessibility text/content descriptions.
# "drag" plans use the actual bounds of an accessible native element.
TAPS = {
    "button": ("Primary", "Press primary button", "Clicks: 1"),
    "checkbox": ("Checkbox", "Toggle checkbox", "checked"),
    "switch": ("Switch", "Toggle airplane mode", "checked"),
    "accordion": ("What is Span?", "Expand accordion", "One design system across native frameworks."),
    "select": ("Select an option", "Open the option menu and select Express", "Express", "Express"),
    "motion-checkbox": ("Accept terms", "Toggle checkbox", "checked"),
    "motion-bouncy-accordion": ("What is Span?", "Expand spring accordion", "A native, reusable component library."),
    "motion-add-to-cart": ("Add to cart", "Add item, morph into quantity stepper", "Remove from cart"),
    "alert": ("×", "Dismiss an alert"),
    "bottom-sheet": ("Open bottom sheet", "Open bottom sheet"),
    "card": ("Action 0", "Activate card action"),
    "chip": ("×", "Remove a chip"),
    "close-button": ("×", "Dismiss close button example"),
    "control-field": ("Switch", "Toggle notification control"),
    "dialog": ("Open dialog", "Open confirmation dialog"),
    "link-button": ("Open resource", "Activate link"),
    "list-group": ("Express", "Select a list item"),
    "menu": ("Open menu", "Open menu"),
    "popover": ("Show details", "Open popover"),
    "portal": ("Open portal", "Open portal"),
    "pressable-feedback": ("Press me", "Press animated surface"),
    "radio": ("Radio", "Toggle radio choice"),
    "radio-group": ("Express", "Select radio option"),
    "skeleton": ("Toggle animation", "Toggle skeleton animation"),
    "sub-menu": ("Share", "Expand submenu"),
    "tabs": ("Appearance", "Switch tabs"),
    "tag-group": ("Add tag", "Add a tag"),
    "toast": ("Show toast", "Show toast"),
    "motion-agent-activity": ("Finish", "Complete activity log"),
    "motion-alert": ("×", "Dismiss animated alert"),
    "motion-animated-badge": ("Change status", "Change badge status"),
    "motion-approval-card": ("Approve", "Approve decision"),
    "motion-avatar-group": ("Maya Chen", "Reveal member name"),
    "motion-bookmark-button": ("Save", "Toggle bookmark"),
    "motion-bottom-sheet": ("Open sheet", "Open bottom sheet"),
    "motion-button": ("Primary", "Press motion button"),
    "motion-card": ("Project", "Select animated card"),
    "motion-citations": ("Sources · 2", "Expand source list"),
    "motion-code-block": ("Copy", "Copy code"),
    "motion-confetti": ("Celebrate", "Trigger confetti"),
    "motion-copy-button": ("▣ Copy", "Copy content"),
    "motion-expandable-control": ("Share", "Expand action control"),
    "motion-follow-button": ("Follow", "Toggle following"),
    "motion-image-generation": ("Toggle result", "Change generation UI to completed"),
    "motion-image-viewer": ("View images", "Open image viewer"),
    "motion-keypad": ("1", "Press numeric key"),
    "motion-like-button": ("Like", "Toggle like"),
    "motion-loading-states": ("Pause", "Pause agent progress"),
    "motion-lock-toggle": ("Lock", "Toggle lock"),
    "motion-menu": ("Actions", "Open option menu"),
    "motion-message-scroller": ("Add message", "Append message"),
    "motion-morphing-modal": ("Open details", "Open modal"),
    "motion-multi-select": ("Choose options", "Open multiple choices"),
    "motion-mute-toggle": ("Mute", "Toggle mute"),
    "motion-notification-bell": ("New notification", "Add unread notification"),
    "motion-number": ("Increase", "Increase animated count"),
    "motion-radio": ("flutter", "Select radio option"),
    "motion-select": ("Expo", "Open select"),
    "motion-star-rating": ("☆", "Choose star rating"),
    "motion-streaming-response": ("Finish", "Complete streaming response"),
    "motion-switch": ("Notifications", "Toggle notifications"),
    "motion-tabs": ("flutter", "Switch tabs"),
    "motion-text-animation": ("Change text", "Change animation text"),
    "motion-toast": ("Show toast", "Add toast"),
    "motion-todo-list": ("Complete build", "Complete build task and collapse checklist", "Tasks · 2 of 3", "Tasks · 2 of 3"),
    "motion-tool-approval": ("Deny", "Deny tool approval"),
    "motion-tool-result": ("Complete", "Complete tool output"),
    "motion-upvote-button": ("Upvote", "Toggle vote"),
    "motion-wheel-picker": ("flutter", "Select wheel option"),
}
AUTONOMOUS = {
    "spinner": "Observe live native progress indicators",
    "skeleton-group": "Observe live skeleton pulse",
    "motion-loader": "Observe live native loader animation",
    "motion-voice-orb": "Observe native voice orb animation",
}
DRAGS = {
    "slider": ("slider", "Adjust native slider"),
    "motion-range-slider": ("slider", "Adjust stepped slider"),
    "motion-before-after": ("Before and after", "Drag comparison divider"),
    "motion-slide-button": ("Slide to confirm", "Drag confirmation thumb"),
    "motion-swipe-deck": ("First", "Swipe first deck card"),
    "motion-swipeable-list": ("First", "Swipe list item"),
    "motion-sortable-stack": ("First", "Long-press and reorder first item"),
    "scroll-shadow": ("Row 1", "Scroll native list"),
}
INPUTS = {
    "field-error": ("Required", "Span", "Enter a value and dismiss keyboard"),
    "input": ("Enter text", "Span", "Enter text and dismiss keyboard"),
    "input-group": ("Your username", "span", "Enter username and dismiss keyboard"),
    "input-otp": ("EditText", "123456", "Enter verification code and dismiss keyboard"),
    "label": ("Full name", "Span", "Enter name and dismiss keyboard"),
    "search-field": ("Search", "Express", "Enter search query and dismiss keyboard"),
    "text-area": ("Write a message", "Hello", "Enter message and dismiss keyboard"),
    "text-field": ("name@example.com", "span@example.com", "Enter email and dismiss keyboard"),
    "motion-input": ("Email", "span@example.com", "Enter email and dismiss keyboard"),
    "motion-otp-input": ("EditText", "123456", "Enter verification code and dismiss keyboard"),
    "motion-prompt-input": ("Ask anything…", "Hello", "Enter prompt and dismiss keyboard"),
}
def run(command, *, timeout=30, check=True, **kwargs):
    return subprocess.run(command, timeout=timeout, check=check, text=True,
                          stdout=subprocess.PIPE, stderr=subprocess.PIPE, **kwargs)


def adb(*args, timeout=35, check=True):
    return run(["adb", *map(str, args)], timeout=timeout, check=check)


def shell(*args, **kwargs):
    return adb("shell", *args, **kwargs)


def launch(component):
    shell("am", "force-stop", PACKAGE)
    result = shell("am", "start", "-W", "-n", f"{PACKAGE}/.MainActivity",
                   "--es", "span_capture_component", component)
    if "Error:" in result.stdout or "Exception" in result.stdout:
        raise RuntimeError(result.stdout)
    time.sleep(1)


def hierarchy():
    path = "/sdcard/Download/span-capture-hierarchy.xml"
    shell("uiautomator", "dump", "--compressed", path, timeout=14)
    xml = adb("exec-out", "cat", path, timeout=10).stdout
    return ET.fromstring(xml)


def bounds(node):
    values = [int(v) for v in re.findall(r"\d+", node.attrib.get("bounds", ""))]
    if len(values) != 4 or values[2] <= values[0] or values[3] <= values[1]:
        return None
    return values


def find(root, label):
    label_lower = label.lower()
    candidates = []
    parents = {child: parent for parent in root.iter() for child in parent}
    for node in root.iter("node"):
        if node.attrib.get("enabled") == "false" or not bounds(node):
            continue
        text = node.attrib.get("text", "")
        desc = node.attrib.get("content-desc", "")
        class_name = node.attrib.get("class", "")
        resource_id = node.attrib.get("resource-id", "")
        state = node.attrib.get("state-desc", "")
        fields = [text, desc, class_name, resource_id, state]
        rank = None
        if label == "EditText" and class_name.endswith("EditText"):
            rank = 0
        elif label == "slider" and class_name.endswith("SeekBar"):
            rank = 0
        elif any(label == field for field in fields):
            rank = 1
        elif any(label_lower == field.lower() for field in fields):
            rank = 2
        elif any(label_lower in field.lower() for field in [text, desc] if field):
            rank = 3
        if rank is None:
            continue
        # Compose may expose children separately from their actionable parent.
        target = node
        actionable = False
        ancestor = node
        while ancestor is not None and ancestor.tag == "node":
            if ancestor.attrib.get("clickable") == "true" or ancestor.attrib.get("checkable") == "true":
                if bounds(ancestor):
                    target = ancestor
                    actionable = True
                break
            ancestor = parents.get(ancestor)
        candidates.append((0 if actionable else 1, rank, target, node))
    if not candidates:
        raise ValueError(f"Visible accessibility target not found: {label!r}")
    candidates.sort(key=lambda candidate: candidate[:2])
    _,_,target,node = candidates[0]
    print(f"Touch target {label!r}: match={node.attrib.get('text')!r}/{node.attrib.get('content-desc')!r}, target={target.attrib.get('class')!r} bounds={bounds(target)}", flush=True)
    return target

def tap_box(box):
    x1, y1, x2, y2 = box
    shell("input", "tap", (x1 + x2) // 2, (y1 + y2) // 2)


def gesture_for(root, label):
    node = find(root, label)
    box = bounds(node)
    if box is None:
        raise ValueError(f"No visible bounds for {label}")
    return box


def text_present(root, expected):
    for node in root.iter("node"):
        if any(expected.lower() in node.attrib.get(field, "").lower()
               for field in ("text", "content-desc", "state-desc")):
            return True
    return False


def checked_present(root):
    return any(node.attrib.get("checked") == "true" and node.attrib.get("enabled") != "false" for node in root.iter("node"))


def record(device_file, action):
    shell("rm", "-f", device_file)
    proc = subprocess.Popen(["adb", "shell", "screenrecord", "--size",
                             f"{SCREEN[0]}x{SCREEN[1]}", "--bit-rate", "3000000",
                             "--time-limit", str(SECONDS), device_file],
                            stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    try:
        time.sleep(1.0)
        if proc.poll() is not None:
            raise RuntimeError("screenrecord exited before gesture: " + str(proc.communicate()))
        action()
        stdout, stderr = proc.communicate(timeout=15)
        if proc.returncode != 0:
            raise RuntimeError(f"screenrecord failed: {stdout} {stderr}")
    finally:
        if proc.poll() is None:
            proc.terminate()
            proc.wait(timeout=5)


def record_sampled_frames(destination, tmp, action, interacted):
    """Fallback native capture using real device screen frames with measured times.

    A recorder that misses presentation timestamps on a headless emulator can
    return an empty MP4. Sampling actual framebuffer screenshots maintains
    the real before/after state. No generated or interpolated frames are used.
    """
    frames = []
    errors = []
    start_action = threading.Event()
    def gesture():
        try:
            if not start_action.wait(5):
                raise RuntimeError("No initial video frame")
            time.sleep(.7)
            action()
        except Exception as exc:
            errors.append(exc)
    worker = threading.Thread(target=gesture, daemon=True)
    worker.start()
    start = time.monotonic()
    while time.monotonic() - start < 4.5:
        before = time.monotonic()
        captured = subprocess.run(["adb", "exec-out", "screencap", "-p"], check=True,
                                  stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=8).stdout
        instant = (before + time.monotonic()) / 2
        if not captured.startswith(b"\x89PNG\r\n\x1a\n"):
            raise RuntimeError("Native screenshot frame was invalid")
        path = Path(tmp)/f"frame-{len(frames):04d}.png"
        path.write_bytes(captured)
        frames.append((instant, path))
        if len(frames) == 2:
            start_action.set()
    worker.join(timeout=5)
    if worker.is_alive() or errors:
        raise RuntimeError(f"Native frame capture gesture failed: {errors}")
    if len(frames)<(15 if interacted else 5):
        raise RuntimeError(f"Native frame sampling too slow ({len(frames)} samples)")
    distinct = len({hashlib.sha256(path.read_bytes()).hexdigest() for _,path in frames})
    if interacted and distinct<3:
        raise RuntimeError(f"Native frame sampling captured only {distinct} distinct frames")
    timeline = Path(tmp)/"timeline.txt"
    with timeline.open("w") as file:
        for i,(instant,path) in enumerate(frames):
            duration = (frames[i+1][0]-instant) if i+1<len(frames) else max(.05,time.monotonic()-instant)
            file.write(f"file '{path}'\nduration {duration:.6f}\n")
        file.write(f"file '{frames[-1][1]}'\n")
    run(["ffmpeg", "-y", "-v", "error", "-f", "concat", "-safe", "0", "-i", str(timeline),
         "-an", "-vsync", "vfr", "-c:v", "libx264", "-preset", "fast", "-crf", "18",
         "-pix_fmt", "yuv420p", "-movflags", "+faststart", str(destination)], timeout=120)
    return {"sampleCount": len(frames), "distinctSourceFrames": distinct,
            "captureElapsedMs": round((frames[-1][0]-frames[0][0])*1000)}

def prepare(component, strict):
    """Resolve targets before the capture, never interrupt its timeline with UI dump."""
    route_ok = False
    try:
        root = hierarchy()
        route_ok = text_present(root, "Live preview")
        if not route_ok:
            raise RuntimeError("Debug route did not open live preview")
        if component in TAPS:
            plan = TAPS[component]
            box = gesture_for(root, plan[0])
            expected = plan[2] if len(plan) >= 3 else None
            second = None
            if len(plan) == 4:
                tap_box(box)
                time.sleep(.4)
                second = gesture_for(hierarchy(), plan[3])
                launch(component)
            def action():
                tap_box(box)
                if second is not None:
                    time.sleep(.7)
                    tap_box(second)
            return action, plan[1], expected, True
        if component in INPUTS:
            label, value, description = INPUTS[component]
            box = gesture_for(root, label)
            def action():
                tap_box(box)
                time.sleep(.45)
                shell("input", "text", value)
                shell("input", "keyevent", 4)
            return action, description, None, True
        if component in DRAGS:
            label, description = DRAGS[component]
            x1,y1,x2,y2 = gesture_for(root, label)
            x,y=(x1+x2)//2,(y1+y2)//2
            def action():
                if component == "motion-slide-button":
                    shell("input", "swipe", x1+35,y,x2-20,y,650)
                elif component == "motion-swipe-deck":
                    shell("input", "swipe", x,y,min(SCREEN[0]-20,x+260),y,450)
                elif component == "motion-swipeable-list":
                    shell("input", "swipe", x,y,max(10,x-260),y,450)
                elif component == "motion-sortable-stack":
                    # Gesture detector requires a stationary long press before
                    # moving past touch slop; a slow swipe is not equivalent.
                    target=min(SCREEN[1]-40,y+200)
                    commands=[f"input motionevent DOWN {x} {y}","sleep 0.8"]
                    for step in range(1,9):
                        pos=round(y+(target-y)*step/8)
                        commands.extend([f"input motionevent MOVE {x} {pos}","sleep 0.06"])
                    commands.append(f"input motionevent UP {x} {target}")
                    shell("; ".join(commands),timeout=10)
                elif component == "scroll-shadow":
                    shell("input", "swipe", x,y+100,x,y-110,500)
                else:
                    shell("input", "swipe", x,y,max(x1+5,x2-12),y,550)
            return action, description, "reordered" if component=="motion-sortable-stack" else None, True
        return lambda: None, AUTONOMOUS.get(component, "Static native view"), None, False
    except (subprocess.SubprocessError, ET.ParseError, ValueError, RuntimeError) as exc:
        if strict or not route_ok:
            raise RuntimeError(f"{component} preparation failed: {exc}") from exc
        print(f"{component}: target not resolved; recording static preview ({exc})", flush=True)
        # Preparation may have opened a menu; reset the same native route.
        launch(component)
        return lambda: None, "Static native preview; planned gesture could not be resolved", None, False


def probe(path):
    data = json.loads(run(["ffprobe", "-v", "error", "-show_streams", "-show_format",
                           "-of", "json", str(path)]).stdout)
    video = [s for s in data["streams"] if s["codec_type"] == "video"]
    assert len(video) == 1 and not any(s["codec_type"] == "audio" for s in data["streams"]), f"Unexpected stream layout {data['streams']}"
    stream = video[0]
    duration = round(float(data["format"]["duration"]) * 1000)
    assert stream["codec_name"] == "h264" and stream["pix_fmt"] == "yuv420p", f"Unexpected codec or pixel format {stream}"
    assert 2000 <= duration <= 5000, f"Invalid duration: {duration}"
    assert stream["width"] == SCREEN[0] and stream["height"] == SCREEN[1], f"Unexpected size {stream['width']}×{stream['height']}"
    return duration, stream["width"], stream["height"]


def capture(component, output, strict, sampled=False):
    launch(component)
    action, description, expected, interacted = prepare(component, strict)
    if strict:
        diagnostics = output / "diagnostics"
        diagnostics.mkdir(exist_ok=True)
        try:
            (diagnostics / f"{component}-before.xml").write_text(ET.tostring(hierarchy(),encoding="unicode"))
        except Exception as exc:
            print(f"Before hierarchy diagnostic failed: {exc!r}",flush=True)
    device_file = f"/sdcard/Download/span-{component}.mp4"
    with tempfile.TemporaryDirectory() as tmp:
        source = Path(tmp) / "capture.mp4"
        sampling = None
        if sampled:
            try:
                sampling = record_sampled_frames(source, tmp, action, interacted)
            finally:
                if strict:
                    try:
                        (diagnostics / f"{component}-after.xml").write_text(ET.tostring(hierarchy(),encoding="unicode"))
                        frames=sorted(Path(tmp).glob("frame-*.png"))
                        if frames:
                            shutil.copyfile(frames[0],diagnostics/f"{component}-first.png")
                            shutil.copyfile(frames[-1],diagnostics/f"{component}-last.png")
                    except Exception as exc:
                        print(f"Native frame diagnostic failed: {exc!r}",flush=True)
        else:
            record(device_file, action)
            adb("pull", device_file, str(source))
            shell("rm", "-f", device_file)
        destination = output / "kotlin" / f"{component}.mp4"
        if strict:
            diagnostics = output / "diagnostics"
            diagnostics.mkdir(exist_ok=True)
            shutil.copyfile(source, diagnostics / f"{component}-device.mp4")
        raw_probe = json.loads(run(["ffprobe", "-v", "error", "-show_streams",
                                    "-show_format", "-of", "json", str(source)]).stdout)
        try:
            raw_duration = float(raw_probe["format"]["duration"])
            raw_stream = next(v for v in raw_probe["streams"] if v["codec_type"] == "video")
        except (KeyError, StopIteration, ValueError) as exc:
            raise RuntimeError("Native recorder returned no valid video duration/stream") from exc
        print(f"{component}: native {'frame sampling' if sampled else 'screenrecord'} {raw_duration:.3f}s {raw_stream['width']}x{raw_stream['height']}", flush=True)
        if interacted and raw_duration<1.25:
            raise RuntimeError(f"Native interactive capture was too short: {raw_duration:.3f}s")
        # Preserve device timestamps and native playback speed. Only trim the
        # tail or hold the actual final captured frame to settle the result.
        # No synthetic animation, interpolation or speed adjustment.
        speed = 1.0
        filters = (f"setpts=PTS-STARTPTS,fps=30,"
                   f"scale={SCREEN[0]}:{SCREEN[1]}:force_original_aspect_ratio=decrease,"
                   f"pad={SCREEN[0]}:{SCREEN[1]}:(ow-iw)/2:(oh-ih)/2,tpad=stop_mode=clone:stop_duration=5")
        run(["ffmpeg", "-y", "-v", "error", "-i", str(source), "-an",
             "-vf", filters, "-t", str(OUTPUT_SECONDS), "-c:v", "libx264", "-preset", "fast", "-crf", "21",
             "-pix_fmt", "yuv420p", "-movflags", "+faststart", str(destination)], timeout=120)
        duration, width, height = probe(destination)
        # Decode all frames and confirm meaningful frame changes on interactive clips.
        frame_md5 = run(["ffmpeg", "-v", "error", "-i", str(destination),
                         "-f", "framemd5", "-"], timeout=45).stdout
        unique = len({line.rsplit(",", 1)[-1].strip() for line in frame_md5.splitlines()
                      if line and not line.startswith("#")})
        if interacted and unique < 4:
            raise RuntimeError(f"No frame change observed for {component}")
        # Record only expected semantic outcomes that were observed on the actual device.
        if expected:
            root = hierarchy()
            if strict:
                (output / "diagnostics" / f"{component}-after.xml").write_text(ET.tostring(root, encoding="unicode"))
            if expected=="reordered":
                first=bounds(find(root,"First"))
                second=bounds(find(root,"Second"))
                outcome=first[1]>second[1]
            else:
                outcome = checked_present(root) if expected == "checked" else text_present(root, expected)
            if not outcome:
                raise RuntimeError(f"Expected state {expected!r} not observed for {component}")
            description += f"; verified {'checked state' if expected == 'checked' else expected}"
        elif interacted:
            description += "; native touch and frame change observed (semantic outcome not separately asserted)"
        elif component in AUTONOMOUS:
            if unique >= 2:
                description += "; frame change observed"
            else:
                description = "Static native preview; no frame change observed"
        data = destination.read_bytes()
        return {
            "componentId": component,
            "framework": "kotlin",
            "file": f"kotlin/{component}.mp4",
            "sourceCommit": os.environ["GITHUB_SHA"],
            "sourceRun": f"https://github.com/{os.environ['GITHUB_REPOSITORY']}/actions/runs/{os.environ['GITHUB_RUN_ID']}",
            "device": {"platform": "android", "name": shell("getprop", "ro.product.model").stdout.strip(),
                       "osVersion": shell("getprop", "ro.build.version.release").stdout.strip(), "simulator": True},
            "interaction": description,
            "durationMs": duration, "width": width, "height": height,
            "bytes": len(data), "sha256": hashlib.sha256(data).hexdigest(),
            "capturedAt": datetime.now(timezone.utc).isoformat(), "theme": "light",
            "recording": {"nativeSourceDurationMs": round(raw_duration*1000),
                          "timelineScale": speed, "normalizedDurationMs": duration, "finalFrameHoldMs": max(0, duration-round(raw_duration*1000)),
                          "method": ("Android framebuffer screen captures at measured real timestamps"
                                     if sampled else "Android screenrecord") + ", unchanged native playback speed; optional final-frame hold",
                          **(sampling or {})},
        }


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--catalog", type=Path, default=Path("catalog/components.json"))
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--mode", choices=["pilot", "shard", "repair"], required=True)
    parser.add_argument("--repair", nargs="+", default=[])
    parser.add_argument("--shards", type=int, default=4)
    parser.add_argument("--shard", type=int, default=0)
    args = parser.parse_args()
    ids = [x["id"] for x in json.loads(args.catalog.read_text())["components"]]
    assert len(ids) == len(set(ids)) == 106
    selected = list(PILOT) if args.mode == "pilot" else args.repair if args.mode == "repair" else [
        x for n, x in enumerate([i for i in ids if i not in PILOT]) if n % args.shards == args.shard]
    assert all(i in ids for i in selected)
    args.output.mkdir(parents=True, exist_ok=True)
    (args.output / "kotlin").mkdir(exist_ok=True)
    shell("wm", "size", f"{SCREEN[0]}x{SCREEN[1]}")
    shell("wm", "density", "200")
    shell("settings", "put", "global", "window_animation_scale", "1")
    shell("settings", "put", "global", "transition_animation_scale", "1")
    shell("settings", "put", "global", "animator_duration_scale", "1")
    shell("settings", "put", "system", "show_touches", "1")
    shell("settings", "put", "global", "sysui_demo_allowed", "1")
    shell("am", "broadcast", "-a", "com.android.systemui.demo", "-e", "command", "clock", "-e", "hhmm", "0941", check=False)
    time.sleep(1)
    entries = []
    errors = {}
    for component in selected:
        try:
            failures=[]
            for attempt in range(1,4):
                try:
                    entry = capture(component, args.output, args.mode in ("pilot","repair") or component in ("motion-sortable-stack","motion-todo-list"),
                                    sampled=(attempt>1 or component in ("button","motion-add-to-cart","motion-sortable-stack","motion-todo-list")))
                    break
                except Exception as exc:
                    failures.append(repr(exc))
                    (args.output / "kotlin" / f"{component}.mp4").unlink(missing_ok=True)
                    print(f"{component} attempt {attempt}/3 rejected: {exc!r}", flush=True)
                    time.sleep(.5)
            else:
                raise RuntimeError("; ".join(failures))
            entries.append(entry)
            print(f"Recorded {component}: {entry['durationMs']}ms, {entry['interaction']}", flush=True)
        except Exception as exc:
            errors[component] = repr(exc)
            print(f"ERROR {component}: {exc!r}", flush=True)
            (args.output / "kotlin" / f"{component}.mp4").unlink(missing_ok=True)
        (args.output / "manifest.json").write_text(json.dumps({"schemaVersion": 1, "videos": entries}, indent=2)+"\n")
    if errors:
        (args.output / "errors.json").write_text(json.dumps(errors, indent=2)+"\n")
    assert len(entries) == len(selected), f"{len(entries)}/{len(selected)} recordings succeeded: {errors}"


if __name__ == "__main__":
    main()
