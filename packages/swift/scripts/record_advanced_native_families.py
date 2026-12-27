#!/usr/bin/env python3
"""Native iOS raw capture tooling for the 15 independently verified original Advanced families.

Requires the independently verified Advanced source and
SpanCatalogUITests.testRecordAdvancedNativeFamilies. Never creates mock component
states, cadence markers, synthetic keyframes, or route-settle animations.
Raw simctl MOV and paired actual state evidence are retained; media analysis is separate.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import plistlib
import signal
import subprocess
import struct
import shutil
import time
from datetime import datetime, timezone

BUNDLE = "dev.span.catalog"
ADVANCED = ["autocomplete", "combo-box", "morph-tabs", "number-stepper",
            "progress-bar", "progress-circle", "date-picker", "flip-card", "timeline",
            "model-selector", "chat-attachment", "motion-parallax-carousel",
            "motion-stack-carousel", "motion-swipe-actions", "motion-draggable-card"]
ALL = ADVANCED
IMPLEMENTATION_SOURCE_COMMIT = "2836604256980b4cde8aea6b16beffbd0b08e052"

def command(*args, **kwargs):
    return subprocess.run(args, check=True, text=True, **kwargs)

def read_output(*args):
    return command(*args, capture_output=True).stdout.strip()

def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def write_json(path, payload):
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_suffix(".tmp")
    temporary.write_text(json.dumps(payload, indent=2) + "\n")
    os.replace(temporary, path)

def matching_marker(path, token, timeout):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        try:
            value = json.loads(path.read_text())
            if value.get("token") == token:
                return value
        except (OSError, json.JSONDecodeError):
            pass
        time.sleep(0.08)
    raise RuntimeError(f"Missing native token-specific acknowledgement: {path}")

def configure_xctestrun(derived, components):
    files = list((derived / "Build" / "Products").rglob("*.xctestrun"))
    if len(files) != 1:
        raise RuntimeError(f"Expected one native xctestrun, got {files}")
    path = files[0]
    with path.open("rb") as file:
        data = plistlib.load(file)
    matched = 0

    def visit(node):
        nonlocal matched
        if isinstance(node, dict):
            if "TestBundlePath" in node and "SpanCatalogUITests" in str(node["TestBundlePath"]):
                env = node.setdefault("EnvironmentVariables", {})
                env["SPAN_RECORDING_ENABLED"] = "1"
                env["SPAN_RECORD_ADVANCED_COMPONENTS"] = ",".join(components)
                matched += 1
            for child in node.values():
                visit(child)
        elif isinstance(node, list):
            for child in node:
                visit(child)

    visit(data)
    if not matched:
        raise RuntimeError("Native UI test target absent from xctestrun")
    with path.open("wb") as file:
        plistlib.dump(data, file)
    return path

def native_device(udid):
    devices = json.loads(read_output("xcrun", "simctl", "list", "devices", "available", "-j"))["devices"]
    for runtime, rows in devices.items():
        for row in rows:
            if row["udid"] == udid:
                return {"platform": "ios", "name": row["name"],
                        "osVersion": runtime.split(".iOS-")[-1].replace("-", "."),
                        "simulator": True}
    raise RuntimeError("Native simulator unavailable")

def convert_bounds(frame, scale):
    if not frame:
        return None
    return [round(frame["x"]*scale), round(frame["y"]*scale),
            round((frame["x"]+frame["width"])*scale), round((frame["y"]+frame["height"])*scale)]

def record(udid, marker, runner_docs, scratch, output, device, sha, run_url, theme):
    component, token = marker["id"], marker["token"]
    if marker.get("renderer") != "Original native SwiftUI component":
        raise RuntimeError("Actual original native SwiftUI Advanced route was not observed")
    raw = output / "raw" / f"{component}.mov"
    evidence = output / "evidence"
    before = evidence / f"{component}-before.png"
    after = evidence / f"{component}-after.png"
    log_file = scratch / f"{component}-record.log"
    command_file = runner_docs / "span-advanced-capture-command.json"
    complete = False
    done = None

    actual_appearance = read_output("xcrun", "simctl", "ui", udid, "appearance")
    app_docs=Path(read_output("xcrun","simctl","get_app_container",udid,BUNDLE,"data"))/"Documents"
    proof=matching_marker(app_docs/"span-native-theme-proof.json",marker["themeProbeToken"],20)
    if not marker["themeProbeToken"] or proof.get("theme")!=theme or actual_appearance.strip()!=theme:
        raise RuntimeError(f"Actual native app/system theme mismatch: {theme} {proof} {actual_appearance}")
    command("xcrun", "simctl", "io", udid, "screenshot", str(before), capture_output=True)
    with log_file.open("w") as log:
        recorder = subprocess.Popen(["xcrun", "simctl", "io", udid, "recordVideo",
                                     "--codec=h264", "--force", str(raw)],
                                    stdout=log, stderr=subprocess.STDOUT)
        try:
            deadline = time.monotonic() + 25
            while time.monotonic() < deadline:
                if "Recording started" in log_file.read_text(errors="replace"):
                    break
                if recorder.poll() is not None:
                    raise RuntimeError("simctl exited before recording acknowledgement")
                time.sleep(0.08)
            else:
                raise RuntimeError("Native recording start not acknowledged")
            recorded_at = time.time()
            # Let the original native recorder observe the actual initial view before the gesture.
            time.sleep(0.45)
            # The native app remains still; only the actual XCTest gesture
            # drives a component state. No artificial render or cadence hook.
            write_json(command_file, {"token": token, "phase": "perform"})
            done = matching_marker(runner_docs / "span-advanced-capture-done.json", token, 60 if component=="chat-attachment" else 45)
            if (done.get("id") != component or done.get("actualBefore") != marker["expectedBefore"]
                    or done.get("actualAfter") not in marker["expectedAfterAny"]):
                raise RuntimeError(f"Actual native state mismatch: {component}")
            # Actual after PNG during the recorder's original timeline,
            # with natural native display settling, no injected frames.
            time.sleep(0.5)
            command("xcrun","simctl","io",udid,"screenshot",str(after),capture_output=True)
            if component=="date-picker":
                if done.get("actualIntermediate")!="Date: 2027-01-18" or done.get("intermediateFile")!="span-advanced-date-intermediate.png":
                    raise RuntimeError("Actual native Jan18 state screenshot not acknowledged")
                middle=runner_docs/"span-advanced-date-intermediate.png"
                if not middle.is_file():raise RuntimeError("Actual native intermediate PNG missing")
                shutil.copyfile(middle,evidence/"date-picker-intermediate.png")
            time.sleep(0.8)
            complete = True
        finally:
            if recorder.poll() is None:
                recorder.send_signal(signal.SIGINT)
            try:
                recorder.wait(timeout=60)
            except subprocess.TimeoutExpired:
                recorder.terminate()
                recorder.wait(timeout=10)
            complete = complete and "Wrote video to:" in log_file.read_text(errors="replace")
            complete = complete and after.is_file() and after.stat().st_size>0
            write_json(command_file, {"token": token, "phase": "finished" if complete else "failed"})
    if not complete or not raw.is_file() or not raw.stat().st_size or not done:
        raise RuntimeError(f"Failed genuine recording boundary: {component}")

    # Native runner captures original MOV and actual before/after evidence
    # only. Unmodified source PTS and MP4 encode are independently assessed
    # on the standard free Ubuntu media job after this native gate succeeds.
    width,height=struct.unpack(">II",before.read_bytes()[16:24])
    if struct.unpack(">II",after.read_bytes()[16:24])!=(width,height):
        raise RuntimeError("Native before/after screenshot resolution changed")
    scale=width/marker["appFrame"]["width"]
    metadata={
        "componentId":component,"framework":"swiftui","theme":theme,
        "actualAppColorScheme":proof["theme"],"actualSimulatorAppearance":actual_appearance,
        "themeProofToken":proof["token"],
        "interaction":marker["interaction"],"assertedBefore":done["actualBefore"],
        "assertedAfter":done["actualAfter"],"capturedAt":datetime.now(timezone.utc).isoformat(),
        "sourceRenderer":marker["renderer"],"device":device,
        "sourceCommit":sha,"captureCommit":sha,"sourceRun":run_url,
        "implementationSourceCommit":IMPLEMENTATION_SOURCE_COMMIT,
        "sourceScreenshotWidth":width,"sourceScreenshotHeight":height,
        "gestureBoundsSourcePx":convert_bounds(marker.get("targetFrame"),scale),
        "gestureDispatchSecondsAfterHostRecordStart":done["gestureInvokedEpoch"]-recorded_at,
        "gestureDispatchNote":"Approximate XCTest invocation; actual touch onset and response must be read from native PTS.",
        "recordingBoundary":"Actual native XCTest token-specific state, before/after screenshots and original simctl video; raw state gate before media analysis.",
        "evidence":{"before":str(before.relative_to(output)),"after":str(after.relative_to(output)),
                    "beforeSha256":digest(before),"afterSha256":digest(after),
                    "raw":str(raw.relative_to(output)),"rawSha256":digest(raw)}
    }
    if component=="date-picker":
        middle=evidence/"date-picker-intermediate.png"
        if struct.unpack(">II",middle.read_bytes()[16:24])!=(width,height):
            raise RuntimeError("Actual middle screenshot dimensions changed")
        metadata["assertedIntermediate"]=done["actualIntermediate"]
        metadata["evidence"]["intermediate"]=str(middle.relative_to(output))
        metadata["evidence"]["intermediateSha256"]=digest(middle)
    write_json(output/"raw"/f"{component}-native.json",metadata)
    print(f"Verified actual native Advanced state {component}: {done['actualBefore']} → {done['actualAfter']}; raw media retained",flush=True)
    return metadata

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--theme",choices=["light","dark"],required=True)
    parser.add_argument("--components",help="Comma-separated exact subset for a bounded retry")
    parser.add_argument("--device",required=True)
    parser.add_argument("--derived",type=Path,required=True)
    parser.add_argument("--output",type=Path,required=True)
    parser.add_argument("--scratch",type=Path,required=True)
    args=parser.parse_args()
    output,scratch,derived=args.output.resolve(),args.scratch.resolve(),args.derived.resolve()
    for path in [output/"raw",output/"evidence",scratch]:
        path.mkdir(parents=True,exist_ok=True)
    components=args.components.split(",") if args.components else ALL
    expected=set(components)
    if not expected or len(components)!=len(expected) or not expected.issubset(ALL):
        raise RuntimeError("Unexpected native new-family inventory or repeated component")
    device=native_device(args.device)
    if device["osVersion"]!="26.2" or device["name"]!="iPhone 16 Pro":
        raise RuntimeError("Exact native iPhone 16 Pro iOS26.2 simulator required")
    sha=read_output("git","rev-parse","HEAD")
    command("git","diff","--exit-code",IMPLEMENTATION_SOURCE_COMMIT,sha,"--",
            "packages/swift/Sources/SpanUI","packages/swift/Package.swift",capture_output=True)
    run_url=f"https://github.com/{os.environ['GITHUB_REPOSITORY']}/actions/runs/{os.environ['GITHUB_RUN_ID']}"
    app=derived/"Build"/"Products"/"Debug-iphonesimulator"/"SpanCatalog.app"
    command("xcrun","simctl","install",args.device,str(app))
    runner_app=derived/"Build"/"Products"/"Debug-iphonesimulator"/"SpanCatalogUITests-Runner.app"
    with (runner_app/"Info.plist").open("rb") as f:
        runner_bundle=plistlib.load(f)["CFBundleIdentifier"]
    xctestrun=configure_xctestrun(derived,components)
    runner_docs=None
    ready=None
    tokens,seen=set(),set()
    videos,errors=[],{}
    code=1
    logfile=scratch/"xcode-advanced-native-recordings.log"
    with logfile.open("w") as log:
        tester=subprocess.Popen(["xcodebuild","test-without-building","-xctestrun",str(xctestrun),
                                "-destination",f"platform=iOS Simulator,id={args.device}",
                                "-parallel-testing-enabled","NO",
                                "-only-testing:SpanCatalogUITests/SpanCatalogUITests/testRecordAdvancedNativeFamilies",
                                "-resultBundlePath",str(scratch/"recording.xcresult"),"CODE_SIGNING_ALLOWED=NO"],
                                stdout=log,stderr=subprocess.STDOUT)
        deadline=time.monotonic()+600
        try:
            while tester.poll() is None:
                if time.monotonic()>deadline:
                    raise RuntimeError("Native test arm marker timed out")
                if runner_docs is None or ready is None or not ready.exists():
                    try:
                        runner_docs=Path(read_output("xcrun","simctl","get_app_container",
                                                    args.device,runner_bundle,"data"))/"Documents"
                        ready=runner_docs/"span-advanced-capture-ready.json"
                    except subprocess.CalledProcessError:
                        pass
                    time.sleep(0.2)
                    continue
                try:
                    marker=json.loads(ready.read_text())
                except (OSError,json.JSONDecodeError):
                    time.sleep(0.1)
                    continue
                component,token=marker["id"],marker["token"]
                if token in tokens:
                    time.sleep(0.1)
                    continue
                if component not in expected or component in seen:
                    raise RuntimeError(f"Unexpected/duplicate native capture marker: {component}")
                tokens.add(token);seen.add(component)
                try:
                    videos.append(record(args.device,marker,runner_docs,scratch,output,device,sha,run_url,args.theme))
                except (RuntimeError,subprocess.CalledProcessError) as error:
                    errors[component]=str(error)
                    print(f"Failed native recording for {component}: {error}",flush=True)
                deadline=time.monotonic()+180
            code=tester.wait()
        finally:
            if tester.poll() is None:
                tester.terminate()
                try:tester.wait(timeout=15)
                except subprocess.TimeoutExpired:
                    tester.kill();tester.wait()
    # Completed independently asserted rows remain diagnostic artifacts if the
    # total gate fails; only a complete exact-source gate is called verified.
    completed=set()
    for line in logfile.read_text().splitlines():
        if "SPAN_ADVANCED_CAPTURE_DONE|" in line:
            completed.add(line.split("SPAN_ADVANCED_CAPTURE_DONE|",1)[1].strip())
    if code==0:
        completed=seen
    videos=[v for v in videos if v["componentId"] in completed]
    missing=sorted(expected-{v["componentId"] for v in videos})
    write_json(output/"native-capture-manifest.json",{"schemaVersion":1,"phase":"actual native state and raw MOV only; media verification pending","captures":sorted(videos,key=lambda row:row["componentId"])})
    write_json(output/"capture-report.json",{"sourceCommit":sha,"captureCommit":sha,"implementationSourceCommit":IMPLEMENTATION_SOURCE_COMMIT,"expected":len(expected),"nativeStateVerified":len(videos),"theme":args.theme,"phase":"actual native capture; MP4 verification separate",
                                             "missing":missing,"captureErrors":errors,"xctestExitCode":code})
    if missing or code:
        raise RuntimeError(f"Incomplete exact Advanced native state capture: {len(videos)}/{len(expected)}, missing {missing}, XCTest {code}")

if __name__=="__main__":
    main()
