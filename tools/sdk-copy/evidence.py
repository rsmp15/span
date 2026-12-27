"""Verify every source and launcher digest, or refresh from successful device jobs."""
import argparse
from collections import Counter
import json
from pathlib import Path
import re
import subprocess

from catalog import REPO, SNIPPETS, examples

ACTIONS = REPO + "/actions/runs/"
KINDS = {"swift": "ios-sdk-compile", "kotlin": "android-compose-compile", "flutter": "flutter-analyze"}
JOBS = {
    "swift": ("swift", "SwiftUI · isolated iOS consumers", "ios-simulator-layout"),
    "kotlin": ("kotlin", "Compose · 133 Android API 35 consumer tests", "android-emulator-layout"),
    "android": ("flutter", "Flutter · 133 Android consumer tests", "flutter-analyze-device"),
    "ios": ("flutter", "Flutter · 133 iOS consumer tests", "flutter-analyze-device"),
}
SWIFT_TAPS = {"button", "motion-button", "glass-button", "number-stepper"}


def copies(sdk):
    return [ex for batch in examples(sdk).values() for ex in batch]


def job_files(job_id, directory):
    if directory:
        return (json.loads((directory / f"{job_id}.json").read_bytes()),
                (directory / f"{job_id}.log").read_text())
    endpoint = f"repos/rsmp15/span/actions/jobs/{job_id}"
    job = json.loads(subprocess.check_output(["gh", "api", endpoint]))
    # Actions runner logs contain ANSI styling. Keep raw output in a pipe
    # exclusively for the parser. Never forward terminal escapes to the console.
    cmd = ["gh", "api", endpoint + "/logs"]
    result = subprocess.run(cmd, capture_output=True)
    if result.returncode and b"--allow-escape-sequences" in result.stderr:
        result = subprocess.run([*cmd, "--allow-escape-sequences"], capture_output=True)
    result.check_returncode()
    return job, result.stdout.decode("utf-8-sig", errors="replace")


def verify_job(key, job_id, metadata, raw_log, entries):
    sdk, name, scope = JOBS[key]
    if (metadata["id"] != job_id or metadata["status"] != "completed" or
            metadata["conclusion"] != "success" or metadata["name"] != name or
            not isinstance(metadata["run_id"], int) or metadata["run_id"] <= 0):
        raise ValueError(f"Job {job_id} is not a successful {name} run")
    expected = [f"SDK-PASS {sdk} {ex.id} {ex.revision} {ex.digest} {scope} {ex.setup_digest}"
                for ex in entries]
    if sdk == "swift":
        expected += [f"UI-PASS swift {ex.id} {ex.digest}" for ex in entries if ex.id in SWIFT_TAPS]
    actual = []
    for line in raw_log.splitlines():
        match = re.fullmatch(r"(?:\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d+)?Z )?((?:SDK|UI)-PASS .+)", line)
        if match:
            actual.append(match[1])
    if Counter(actual) != Counter(expected):
        missing = Counter(expected) - Counter(actual)
        extra = Counter(actual) - Counter(expected)
        raise ValueError(f"{name} has missing, extra or stale results: "
                         f"{list(missing)[:2]!a} / {list(extra)[:2]!a}")
    link = f"{ACTIONS}{metadata['run_id']}/job/{job_id}"
    print(f"Verified {len(entries)} exact {key} copies from {link}")
    return link


def scope_description(ex):
    if ex.sdk == "swift":
        status = ("Xcode 26.2 compiled this file and ContentView in their own module. "
                  "The iOS 26.2 simulator measured a nonempty view.")
        if ex.id in SWIFT_TAPS:
            status += " A UI test tapped the control and verified the new value."
    elif ex.sdk == "kotlin":
        status = ("Gradle compiled this copy with its package declaration and the documented activity. "
                  "The Android API 35 emulator displayed the result.")
        if ex.family in {"advanced", "glass"} or ex.id in {"link-button", "motion-notification-bell", "toast"}:
            status += " Interaction and feedback checked."
    else:
        level = 36 if ex.family in {"core", "motion"} else 35
        status = ("Flutter 3.47.0 analyzed this file and its launcher. The widget rendered on "
                  f"Android API {level} and the iOS 26.2 simulator.")
        if ex.family == "glass":
            status += (" Android used the deprecated --no-enable-impeller debug flag for the translucent"
                       " fallback. This check covers neither the default Android renderer nor production builds.")
        if ex.id == "chat-attachment":
            status += " Tested with a caller-supplied picker callback."
        elif ex.family != "core" or ex.id in {"button", "skeleton"}:
            status += " Interaction checked on both platforms."
    return status


def checkout_revision(raw_log):
    """Read the actual checkout, even when a recovery job pins an earlier ref."""
    lines = [re.sub(r"^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d+)?Z ", "", line)
             for line in raw_log.splitlines()]
    heads = [lines[i+1].strip() for i, line in enumerate(lines[:-1])
             if line.startswith("[command]") and line.endswith("git log -1 --format=%H")]
    if len(heads) != 1 or not re.fullmatch("[0-9a-f]{40}", heads[0]):
        raise ValueError("Missing or ambiguous source checkout in the SDK job log")
    return heads[0]


def refresh(data, ids, directory=None):
    links, revisions = {}, {}
    for key, job_id in ids.items():
        metadata, log = job_files(job_id, directory)
        links[key] = verify_job(key, job_id, metadata, log, copies(JOBS[key][0]))
        revisions[key] = checkout_revision(log)
    if revisions["android"] != revisions["ios"]:
        raise ValueError("Flutter jobs must test the same source checkout")
    for sdk, kind in KINDS.items():
        key = "android" if sdk == "flutter" else sdk
        job = links[key]
        for ex in copies(sdk):
            data[ex.id][sdk]["copyValidation"] = {
                "kind": kind, "run": job.split("/job/")[0], "job": job,
                **({"iosJob": links["ios"]} if sdk == "flutter" else {}),
                "consumerCommit": revisions[key],
                "sourceCommit": ex.revision, "sourceSha256": ex.digest,
                "setupSha256": ex.setup_digest, "status": scope_description(ex),
            }


def verify(data):
    ids = {}
    original = json.loads(SNIPPETS.read_bytes())
    if set(data) != set(original) or any(set(row) != set(KINDS) for row in data.values()):
        raise ValueError("Proof catalog does not cover all three SDKs")
    for key, (sdk, _, _) in JOBS.items():
        jobs = set()
        for ex in copies(sdk):
            item = data[ex.id][sdk]
            if item.get("code") != ex.code or item.get("source") != original[ex.id][sdk]["source"]:
                raise ValueError(f"Stale source for {ex.id}/{sdk}")
            proof = item.get("copyValidation", {})
            job = proof.get("iosJob" if key == "ios" else "job", "")
            match = re.fullmatch(r"(" + re.escape(ACTIONS) + r"[1-9]\d*)/job/([1-9]\d*)", job)
            revision = proof.get("consumerCommit", "")
            if (not match or (key != "ios" and match[1] != proof.get("run"))
                    or not re.fullmatch("[0-9a-f]{40}", revision) or proof.get("kind") != KINDS[sdk]
                    or proof.get("sourceCommit") != ex.revision or proof.get("sourceSha256") != ex.digest
                    or proof.get("setupSha256") != ex.setup_digest or proof.get("status") != scope_description(ex)):
                raise ValueError(f"Missing or stale {key} proof for {ex.id}")
            jobs.add((match[1], revision, int(match[2])))
        if len(jobs) != 1:
            raise ValueError(f"Expected one complete {key} job, got {jobs}")
        _, _, ids[key] = jobs.pop()
    if len(set(ids.values())) != len(JOBS):
        raise ValueError("Each platform needs its own successful job")
    return ids


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--jobs", nargs=4, type=int, metavar=("SWIFT", "KOTLIN", "DART_ANDROID", "DART_IOS"))
    mode.add_argument("--check-jobs", action="store_true", help="Validate current successful GitHub logs")
    parser.add_argument("--input", type=Path, help="Directory containing GitHub JOB_ID.json and JOB_ID.log")
    args = parser.parse_args()
    data = json.loads(SNIPPETS.read_bytes())
    if args.jobs:
        refresh(data, dict(zip(JOBS, args.jobs)), args.input)
    verified = verify(data)
    if args.check_jobs:
        refreshed = json.loads(SNIPPETS.read_bytes())
        refresh(refreshed, verified, args.input)
        if refreshed != data:
            raise ValueError("Checked-in proofs differ from GitHub results")
    if args.jobs:
        SNIPPETS.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n")
    print(f"Checked {len(data) * len(KINDS)} source and installation digests across {len(verified)} SDK jobs")
