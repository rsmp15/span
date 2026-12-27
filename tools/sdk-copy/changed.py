"""Select SDK tests by executable text and source pin, not previous CI metadata."""
import json
import os
import subprocess

from catalog import ROOT, SNIPPETS


def copies(data, sdk):
    return {key: (row[sdk]["source"], row[sdk]["code"]) for key, row in data.items()}


if __name__ == "__main__":
    previous = os.environ["PREVIOUS"]
    force = os.environ["GITHUB_EVENT_NAME"] != "push" or previous == "0" * 40
    if not force and subprocess.run(["git", "cat-file", "-e", previous], cwd=ROOT).returncode:
        force = True  # A multi-commit push can exceed the shallow checkout.
    if not force:
        changed = set(subprocess.check_output(
            ["git", "diff", "--name-only", previous, "HEAD"], cwd=ROOT, text=True).splitlines())
        before = json.loads(subprocess.check_output(
            ["git", "show", previous + ":" + str(SNIPPETS.relative_to(ROOT))], cwd=ROOT))
        after = json.loads(SNIPPETS.read_bytes())
    common = {".github/workflows/span-sdk-copy.yml", "catalog/components.json",
              "tools/sdk-copy/catalog.py", "tools/sdk-copy/test_setup.py",
              "tools/sdk-copy/setup.mjs", "packages/docs-web/src/example-setup.mjs"}
    for sdk, files in {
        "swift": ["swift.py", "LayoutTests.swift", "InteractionTests.swift", "test_swift.py"],
        "flutter": ["flutter.py", "test_flutter.py", "consumer.dart", "consumer_test.dart",
                    "core.dart.inc", "motion.dart.inc", "advanced.dart.inc", "glass.dart.inc"],
        "kotlin": ["android.py", "test_android.py", "CopyTests.kt", "MainActivity.kt"],
    }.items():
        relevant = common | {"tools/sdk-copy/" + f for f in files}
        run = force or bool(relevant & changed) or copies(before, sdk) != copies(after, sdk)
        print(f"{sdk}={str(run).lower()}")
