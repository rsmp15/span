"""Trace only the four adjacent Core copies around an iOS simulator stall.

Reuse the integration test generator, all expectations, and both pump delays.
Add stage messages in the test file only. Never issue SDK-PASS evidence here.
"""
import json
from pathlib import Path
from queue import Empty, Queue
import subprocess
import sys
import tempfile
from threading import Thread
from time import monotonic

from catalog import examples, fetch
from flutter import prepare

WINDOW = ["slider", "spinner", "sub-menu", "surface"]


def trace(app):
    test = app / "integration_test/copied_test.dart"
    original = test.read_text()
    text = original
    for statement, stage in [
        ("final key = UniqueKey();", "start"),
        ("await tester.pumpWidget(app.consumer", "mount"),
        ("await tester.pump(const Duration(milliseconds: 400));", "settle"),
        ("final size = tester.getSize", "measure"),
        ("await tester.pumpWidget(const SizedBox.shrink());", "unmount"),
        ("await tester.pump(const Duration(milliseconds: 300));", "drain"),
        ("completed.add(id);", "complete"),
    ]:
        if text.count("      " + statement) != 1:
            raise ValueError("Consumer test changed: " + statement)
        text = text.replace("      " + statement,
                            f"      debugPrintSynchronously('IOS-STAGE $id {stage}');\n      " + statement)
    # The stock material.dart exports debugPrint, but may not export its
    # synchronous version. Import that specific function explicitly.
    text = "import 'package:flutter/foundation.dart' as diag;\n" + text.replace(
        "debugPrintSynchronously(", "diag.debugPrintSynchronously(")
    test.write_text(text)
    stripped = "".join(line for line in test.read_text().splitlines(keepends=True)
                       if "diag.debugPrintSynchronously(" not in line and "as diag;" not in line)
    if stripped != original:
        raise ValueError("Diagnostic changed fixture semantics")


def health(device):
    try:
        output = subprocess.check_output(["xcrun", "simctl", "list", "devices", "--json"], timeout=15)
        states = [d["state"] for devices in json.loads(output)["devices"].values()
                  for d in devices if d["udid"] == device]
        print("Simulator state", states)
    except (subprocess.SubprocessError, ValueError) as error:
        print("Simulator check failed", error)
    rows = subprocess.check_output(["ps", "-axo", "pid,state,%cpu,rss,comm"], text=True, timeout=10)
    print("Simulator processes: pid state %cpu rss")
    for row in rows.splitlines():
        if any(k in row for k in ("Runner.app/Runner", "SimulatorTrampoline", "CoreSimulatorService",
                                  "launchd_sim", "SpringBoard.app/SpringBoard")):
            print(*row.split()[:4], Path(row).name)
    print("Simulator probe finished", flush=True)


def run(app, device):
    subprocess.run(["flutter", "pub", "get"], cwd=app, check=True)
    subprocess.run(["flutter", "analyze", "lib", "integration_test"], cwd=app, check=True)
    command = ["flutter", "test", "integration_test/copied_test.dart", "-d", device, "--reporter", "expanded"]
    with subprocess.Popen(command, cwd=app, text=True, stdout=subprocess.PIPE,
                          stderr=subprocess.STDOUT, bufsize=1) as process:
        queue = Queue()

        def stream():
            for line in process.stdout:
                queue.put(line)
            queue.put(None)

        Thread(target=stream, daemon=True).start()
        beginning = monotonic()
        last_stage = None
        probes = 0
        while True:
            try:
                line = queue.get(timeout=5)
                if line is None:
                    break
                print(f"[+{monotonic()-beginning:.1f}s] {line}", end="", flush=True)
                if "IOS-STAGE" in line or "Copied Flutter example" in line:
                    last_stage = monotonic()
                    probes = 0
            except Empty:
                pass
            if last_stage and monotonic() - last_stage > (probes + 1) * 60:
                probes += 1
                print("No test progress for", probes, "minute(s)", flush=True)
                health(device)
                if probes == 4:
                    process.terminate()
                    try:
                        process.wait(timeout=15)
                    except subprocess.TimeoutExpired:
                        process.kill()
                    raise TimeoutError("Stalled iOS lifecycle diagnostic")
        if process.wait() != 0:
            health(device)
            raise RuntimeError("Focused iOS test failed")
    health(device)


if __name__ == "__main__":
    copies = [ex for batch in examples("flutter").values() for ex in batch if ex.family == "core"]
    start = next(index for index, ex in enumerate(copies) if ex.id == WINDOW[0])
    subset = copies[start:start + len(WINDOW)]
    if [ex.id for ex in subset] != WINDOW or len({ex.revision for ex in subset}) != 1:
        raise ValueError("The original adjacent copies changed")
    fetch([subset[0].revision])
    with tempfile.TemporaryDirectory(prefix="span-ios-lifecycle-") as root:
        app = prepare(Path(root) / "Copy", subset)
        for ex in subset:
            print("IOS-INPUT", ex.id, ex.revision, ex.digest, ex.setup_digest, flush=True)
        trace(app)
        run(app, sys.argv[1])
    print("DIAGNOSTIC-PASS iOS lifecycle", *WINDOW)
