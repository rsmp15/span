"""One unchanged Glass Switch on Android using Flutter's default renderer.

This diagnostic cannot generate catalog-wide evidence.
"""
from pathlib import Path
import re
import subprocess
import sys
import tempfile

from catalog import examples, fetch
from flutter import prepare


def adb(device, *args):
    try:
        result = subprocess.run(["adb", "-s", device, *args], text=True, timeout=30,
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        return result.stdout.strip()
    except subprocess.TimeoutExpired:
        return "adb timed out"


def emulator_pids():
    found = []
    for name in Path("/proc").glob("[0-9]*/comm"):
        try:
            if name.read_text().strip().startswith("qemu-system"):
                found.append(int(name.parent.name))
        except (FileNotFoundError, ProcessLookupError, PermissionError):
            continue
    return sorted(found)


def guest(device):
    print("Android hardware:", adb(device, "shell", "getprop", "ro.hardware"))
    print("Product model:", adb(device, "shell", "getprop", "ro.product.model"))
    features = adb(device, "shell", "pm", "list", "features")
    print("Vulkan features:", [s for s in features.splitlines() if "vulkan" in s])
    # Check the guest's driver. Host startup messages do not establish availability.
    response = adb(device, "shell", "cmd", "gpu", "vkjson")
    names = re.findall(r'"deviceName"\s*:\s*"([^"]+)"', response)
    print("Android Vulkan devices:", names, flush=True)
    if not names:
        raise RuntimeError("Guest Vulkan device unavailable: " + response[:260])


def check(device, app):
    subprocess.run(["flutter", "pub", "get"], check=True, cwd=app)
    subprocess.run(["flutter", "analyze", "lib", "integration_test"], check=True, cwd=app)
    before = emulator_pids()
    print("Before test:", adb(device, "get-state"), "emulator processes", before, flush=True)
    args = ["flutter", "test", "integration_test/copied_test.dart", "-d", device,
            "--reporter", "expanded"]
    with tempfile.TemporaryFile() as log:
        capture = subprocess.Popen(
            ["adb", "-s", device, "logcat", "-b", "all", "-T", "1", "-v", "brief", "-s",
             "flutter:I", "AndroidRuntime:E", "libc:F", "DEBUG:E", "lmkd:I", "am_crash:I",
             "am_anr:I", "ActivityManager:I"], stdout=log, stderr=subprocess.STDOUT)
        try:
            result = subprocess.run(args, cwd=app, timeout=960)
        finally:
            state = adb(device, "get-state")
            after = emulator_pids()
            print("After test:", state, "emulator processes", after)
            capture.terminate()
            capture.wait(timeout=20)
            log.seek(0)
            lines = log.read().decode(errors="replace").splitlines()
            for line in lines:
                if re.search(r"rendering backend|Impeller opt-out|Fatal signal|FATAL EXCEPTION|"
                             r"am_crash|am_anr|com\.example\.span_example|Unhandled Exception|"
                             r"back to OpenGLES|DEBUG\s*\(|lmkd", line):
                    print(line[:450])
            if state != "device":
                print("ADB transport lost. Emulator process exited:",
                      bool(before) and set(before).isdisjoint(after))
                print("Transport loss alone does not establish an application crash.")
            print("Flutter backends:", [line for line in lines if "rendering backend" in line], flush=True)
        result.check_returncode()
        if state != "device":
            raise RuntimeError("Emulator disconnected")
        if not any("Using the Impeller rendering backend" in line for line in lines):
            raise RuntimeError("No confirmed Impeller backend")


if __name__ == "__main__":
    device = sys.argv[1]
    guest(device)
    switch, = [ex for batch in examples("flutter").values() for ex in batch if ex.id == "glass-switch"]
    fetch([switch.revision])
    with tempfile.TemporaryDirectory(prefix="span-switch-") as root:
        print("Testing only", switch.id, switch.revision, switch.digest, flush=True)
        check(device, prepare(Path(root) / "Copy", [switch]))
    print("DIAGNOSTIC-PASS", switch.id, switch.digest)
