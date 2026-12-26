#!/usr/bin/env python3
"""Record actual iOS Simulator frames while a dedicated XCUITest drives native views.

No screenshot interpolation, device mock, or external media. The app's only
recording hook is direct navigation and an arm control that disappears before
capture; gestures below are performed by XCUI on the existing component views.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import plistlib
import re
import signal
import shutil
import subprocess
import time
from datetime import datetime, timezone

ROOT = Path(__file__).resolve().parents[3]
BUNDLE = "dev.span.catalog"
PILOT = {
    "button": "Tapped the small native button; interaction count changed to 1.",
    "checkbox": "Tapped Accept terms; accessibility value changed to Checked.",
    "switch": "Tapped the native switch; value changed to On.",
    "accordion": "Tapped What is Span?; expansion revealed the description.",
    "select": "Opened the native menu and selected Travel; selected value changed.",
    "motion-checkbox": "Tapped Accept terms; checkmark drew in and state became selected.",
    "motion-bouncy-accordion": "Tapped What is motion?; row expanded and description appeared.",
    "motion-add-to-cart": "Tapped Add to cart; button morphed into quantity stepper with count 1.",
}

def command(*args, **kwargs):
    return subprocess.run(args, check=True, text=True, **kwargs)

def get_output(*args):
    return command(*args, capture_output=True).stdout.strip()

def verify_device(udid):
    devices = json.loads(get_output("xcrun","simctl","list","devices","available","-j"))["devices"]
    for runtime, items in devices.items():
        for row in items:
            if row["udid"] == udid:
                return {"platform":"ios","name":row["name"],"osVersion":runtime.split(".iOS-")[-1].replace("-","."),"simulator":True}
    raise RuntimeError("Selected simulator not found")

def configure_xctestrun(derived):
    candidates = list((derived / "Build" / "Products").rglob("*.xctestrun"))
    if len(candidates) != 1:
        raise RuntimeError(f"Expected exactly one xctestrun: {candidates}")
    xctestrun = candidates[0]
    with xctestrun.open("rb") as f:
        config = plistlib.load(f)
    matched = 0
    def apply(node):
        nonlocal matched
        if isinstance(node,dict):
            if "TestBundlePath" in node and ("SpanCatalogUITests" in str(node.get("TestBundlePath"))):
                node.setdefault("EnvironmentVariables",{})["SPAN_RECORDING_ENABLED"]="1"
                matched += 1
            for value in node.values():
                apply(value)
        elif isinstance(node,list):
            for value in node:
                apply(value)
    apply(config)
    if not matched:
        raise RuntimeError("Could not locate UI test target in xctestrun")
    with xctestrun.open("wb") as f:
        plistlib.dump(config,f)
    return xctestrun

def write_json(path,data):
    path.parent.mkdir(parents=True,exist_ok=True)
    temporary=path.with_suffix(".tmp")
    temporary.write_text(json.dumps(data))
    os.replace(temporary,path)

def matching_marker(path, token, timeout):
    deadline=time.monotonic()+timeout
    while time.monotonic()<deadline:
        try:
            value=json.loads(path.read_text())
            if value.get("token")==token:
                return value
        except (OSError,json.JSONDecodeError):
            pass
        time.sleep(.08)
    raise RuntimeError(f"Missing token-specific acknowledgment: {path.name}")

def record(udid, component, token, runner_docs, app_docs, scratch, output):
    raw=scratch/f"{component}.mov"
    log=scratch/f"{component}-record.log"
    evidence=output/"evidence"
    evidence.mkdir(parents=True,exist_ok=True)
    runner_command=runner_docs/"span-capture-command.json"
    app_command=app_docs/"span-capture-present.json"
    before=evidence/f"{component}-before.png"
    after=evidence/f"{component}-after.png"
    # The test is already paused on the exact requested native detail. Capture
    # its initial image before starting video; screenshot latency never eats
    # into the actual recording window.
    command("xcrun","simctl","io",udid,"screenshot",str(before),capture_output=True)
    with log.open("w") as f:
        process=subprocess.Popen(["xcrun","simctl","io",udid,"recordVideo","--codec=h264","--force",str(raw)],stdout=f,stderr=subprocess.STDOUT)
        action_started=False
        completed=False
        try:
            deadline=time.monotonic()+25
            while time.monotonic()<deadline:
                if "Recording started" in log.read_text(errors="replace"):
                    break
                if process.poll() is not None:
                    raise RuntimeError("simctl recordVideo exited before acknowledgment")
                time.sleep(.1)
            else:
                raise RuntimeError("simctl did not acknowledge recording start")
            # Force a real native presentation frame (not synthetic pixels).
            write_json(app_command,{"id":component,"token":token})
            matching_marker(app_docs/"span-capture-presented.json",token,20)
            # The test is still in the initial state and the recorder is active.
            write_json(runner_command,{"token":token,"phase":"perform"})
            action_started=True
            matching_marker(runner_docs/"span-capture-done.json",token,30)
            # Test has asserted its state and still waits in the exact screen.
            time.sleep(.6)
            completed=True
        finally:
            if process.poll() is None:
                process.send_signal(signal.SIGINT)
            try:
                process.wait(timeout=20)
            except subprocess.TimeoutExpired:
                process.terminate()
                process.wait(timeout=10)
            # Do not release the XCTest runner until simctl has fully exited.
            wrote="Wrote video to:" in log.read_text(errors="replace")
            if completed and wrote:
                try:
                    # After screenshot is outside video time but the test is
                    # still blocked, so it proves the actual final native state.
                    command("xcrun","simctl","io",udid,"screenshot",str(after),capture_output=True)
                except subprocess.CalledProcessError:
                    completed=False
            write_json(runner_command,{"token":token,"phase":"finished" if completed and wrote else "failed"})
        if not completed or not wrote or not action_started:
            raise RuntimeError(f"Recorder handshake incomplete: {component}")
    if not raw.exists() or raw.stat().st_size==0:
        raise RuntimeError(f"No simulator video {component}; {log.read_text()}")
    raw_probe=json.loads(get_output("ffprobe","-v","error","-show_streams","-show_format","-of","json",str(raw)))
    captured_ms=round(float(raw_probe["format"]["duration"])*1000)
    sample_md5=get_output("ffmpeg","-hide_banner","-loglevel","error","-i",str(raw),"-vf","fps=10,scale=180:-2:flags=area,format=gray","-an","-f","framemd5","-")
    distinct_frames=len({line.rsplit(",",1)[-1].strip() for line in sample_md5.splitlines() if line and not line.startswith("#")})
    if captured_ms<250 or distinct_frames<2:
        raise RuntimeError(f"Insufficient actual simulator frames: {component} {captured_ms}ms {distinct_frames} distinct")
    mp4=output/"swiftui"/f"{component}.mp4"
    # Native footage stays at original playback speed. A final actual frame
    # may be held when simctl omitted the unchanged tail. If the run takes
    # longer than the intended clip, reject rather than cut off an interaction.
    if captured_ms>7500:
        raise RuntimeError(f"Native action recording exceeded 7.5 seconds: {component} {captured_ms}ms")
    display_seconds=max(5.0,captured_ms/1000)
    command("ffmpeg","-hide_banner","-loglevel","error","-y","-i",str(raw),"-t",str(display_seconds),"-vf","scale=720:-2:flags=lanczos,fps=30,tpad=stop_mode=clone:stop_duration=5.0","-an","-c:v","libx264","-pix_fmt","yuv420p","-crf","22","-preset","fast","-movflags","+faststart",str(mp4))
    probe=json.loads(get_output("ffprobe","-v","error","-show_streams","-show_format","-of","json",str(mp4)))
    streams=probe["streams"]
    videos=[v for v in streams if v["codec_type"]=="video"]
    if len(videos)!=1 or any(v["codec_type"]=="audio" for v in streams):
        raise RuntimeError("Expected exactly one silent video stream")
    v=videos[0]; duration=round(float(probe["format"]["duration"])*1000)
    if not 2000<=duration<=7534 or v["codec_name"]!="h264" or v["pix_fmt"]!="yuv420p" or v["height"]<=v["width"]:
        raise RuntimeError(f"Invalid video metadata {component}: {probe}")
    contact=evidence/f"{component}-contact.jpg"
    command("ffmpeg","-hide_banner","-loglevel","error","-y","-i",str(mp4),"-vf","fps=1,scale=180:-2,tile=5x1","-frames:v","1",str(contact))
    digest=hashlib.sha256(mp4.read_bytes()).hexdigest()
    return {"componentId":component,"framework":"swiftui","file":f"swiftui/{component}.mp4",
            "interaction":PILOT.get(component,"Native example presentation; no component gesture performed."),
            "durationMs":duration,"width":v["width"],"height":v["height"],"bytes":mp4.stat().st_size,"sha256":digest,
            "theme":"light","capturedAt":datetime.now(timezone.utc).isoformat(),
            "presentation":"native capture-route settle (not component animation)",
            "sourceDurationMs":captured_ms,"heldLastFrameMs":max(0,duration-captured_ms),"distinctSampleFrames":distinct_frames,
            "recordingBoundary":"token-specific host/XCTest and actual native before/after screenshots",
            "evidence":{"before":f"evidence/{component}-before.png","after":f"evidence/{component}-after.png","contact":f"evidence/{component}-contact.jpg"}}

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--mode",choices=["pilot","all"],required=True)
    parser.add_argument("--device",required=True)
    parser.add_argument("--derived",type=Path,required=True)
    parser.add_argument("--output",type=Path,required=True)
    parser.add_argument("--scratch",type=Path,required=True)
    args=parser.parse_args()
    output=args.output.resolve()
    scratch=args.scratch.resolve()
    derived=args.derived.resolve()
    (output/"swiftui").mkdir(parents=True,exist_ok=True)
    scratch.mkdir(parents=True,exist_ok=True)
    candidates=scratch/"candidate-videos"
    (candidates/"swiftui").mkdir(parents=True,exist_ok=True)
    expected = list(PILOT) if args.mode=="pilot" else [x["id"] for x in json.loads((ROOT/"catalog"/"components.json").read_text())["components"]]
    expected_set=set(expected)
    if len(expected_set)!=len(expected) or (args.mode=="all" and len(expected)!=106):
        raise RuntimeError("Unexpected component inventory")
    device=verify_device(args.device)
    sha=get_output("git","rev-parse","HEAD")
    run_url=f"https://github.com/{os.environ['GITHUB_REPOSITORY']}/actions/runs/{os.environ['GITHUB_RUN_ID']}"
    app=derived/"Build"/"Products"/"Debug-iphonesimulator"/"SpanCatalog.app"
    command("xcrun","simctl","install",args.device,str(app))
    app_docs=Path(get_output("xcrun","simctl","get_app_container",args.device,BUNDLE,"data"))/"Documents"
    for name in ["span-capture-present.json","span-capture-presented.json"]:
        (app_docs/name).unlink(missing_ok=True)
    runner_app=derived/"Build"/"Products"/"Debug-iphonesimulator"/"SpanCatalogUITests-Runner.app"
    with (runner_app/"Info.plist").open("rb") as runner_info:
        runner_bundle=plistlib.load(runner_info)["CFBundleIdentifier"]
    runner_docs=None
    ready=None
    xctestrun=configure_xctestrun(derived)
    test="testRecordPilot" if args.mode=="pilot" else "testRecordAll"
    logfile=scratch/"xcode-recording-tests.log"
    records=[]
    errors={}
    code=1
    seen=set()
    tokens=set()
    with logfile.open("w") as log:
        tester=subprocess.Popen(["xcodebuild","test-without-building","-xctestrun",str(xctestrun),"-destination",f"platform=iOS Simulator,id={args.device}","-parallel-testing-enabled","NO",f"-only-testing:SpanCatalogUITests/SpanCatalogUITests/{test}","-resultBundlePath",str(scratch/"recording.xcresult"),"CODE_SIGNING_ALLOWED=NO"],stdout=log,stderr=subprocess.STDOUT)
        last_ready=time.monotonic()
        try:
            while tester.poll() is None:
                if time.monotonic()-last_ready>180:
                    raise RuntimeError("No recording arm marker received for 180 seconds")
                if runner_docs is None or ready is None or not ready.exists():
                    try:
                        runner_docs=Path(get_output("xcrun","simctl","get_app_container",args.device,runner_bundle,"data"))/"Documents"
                        ready=runner_docs/"span-capture-ready.json"
                    except subprocess.CalledProcessError:
                        pass
                    time.sleep(.2)
                    continue
                try:
                    marker=json.loads(ready.read_text())
                except (OSError,json.JSONDecodeError):
                    time.sleep(.1)
                    continue
                component=marker["id"]
                token=marker["token"]
                if token in tokens:
                    time.sleep(.1)
                    continue
                if component not in expected_set or component in seen:
                    raise RuntimeError(f"Unexpected/duplicate capture marker: {marker}")
                tokens.add(token)
                last_ready=time.monotonic()
                print(f"Recording {component} on {device['name']}",flush=True)
                try:
                    # Both sandboxes are selected explicitly by installed bundle ID.
                    app_docs=Path(get_output("xcrun","simctl","get_app_container",args.device,BUNDLE,"data"))/"Documents"
                    meta=record(args.device,component,token,runner_docs,app_docs,scratch,candidates)
                    meta.update({"device":device,"sourceCommit":sha,"sourceRun":run_url})
                    records.append(meta)
                except (RuntimeError,subprocess.CalledProcessError) as error:
                    errors[component]=str(error)
                    print(f"Capture failed for {component}: {error}",flush=True)
                seen.add(component)
                last_ready=time.monotonic()
            code=tester.wait()
            if code:
                print(f"XCUITest capture failed with exit {code}; preserving completed independent captures only",flush=True)
        finally:
            if tester.poll() is None:
                tester.terminate()
                try: tester.wait(timeout=15)
                except subprocess.TimeoutExpired: tester.kill();tester.wait()
    # Optional controls are only reported if XCTest actually tapped them.
    # Their exact state changes are not asserted like the interactive pilot.
    test_log = logfile.read_text()
    tapped = dict(re.findall(r"SPAN_CAPTURE_TAP\|([a-z0-9-]+)\|([^\r\n]+)", test_log))
    completed = set(re.findall(r"SPAN_CAPTURE_DONE\|([a-z0-9-]+)",test_log))
    if code == 0:
        completed=seen
    records = [meta for meta in records if meta["componentId"] in completed]
    for meta in records:
        component = meta["componentId"]
        if component in tapped and component not in PILOT:
            label = tapped[component].strip()
            meta["interaction"] = f"Native example presentation plus tapped control {label}; specific resulting state was not asserted."
        shutil.copy2(candidates / meta["file"], output / meta["file"])
        (output/"evidence").mkdir(exist_ok=True)
        for path in meta["evidence"].values():
            shutil.copy2(candidates / path, output / path)
    (output/"manifest.json").write_text(json.dumps({"schemaVersion":1,"videos":sorted(records,key=lambda x:x["componentId"])},indent=2)+"\n")
    missing=sorted(expected_set-{meta["componentId"] for meta in records})
    (output/"capture-report.json").write_text(json.dumps({"expected":len(expected),"verified":len(records),"missing":missing,"captureErrors":errors,"xctestExitCode":code},indent=2)+"\n")
    print(f"Verified {len(records)} native simulator recordings",flush=True)
    if missing or code:
        raise RuntimeError(f"Full recording gate incomplete: {len(records)}/{len(expected)}; missing {missing}; XCTest {code}")

if __name__=="__main__":
    main()
