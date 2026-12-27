"""Exercise the documented public checkout commands from a fresh app directory."""
from pathlib import Path
import re
import shlex
import subprocess
from tempfile import TemporaryDirectory

from catalog import REPO, examples


def dependency(app, ex):
    setup = ex.setup
    manifest = setup["steps"][1]["code"]
    if ex.sdk == "flutter":
        path = re.search(r"^\s*path: (.+)$", manifest, flags=re.M)[1]
        return app / path / "pubspec.yaml"
    if ex.sdk == "swift":
        path = re.search(r"Select (\.\./span-[a-f0-9]+/packages/swift) ", setup["instruction"])[1]
        return app / path / "Package.swift"
    path = re.search(r'projectDir = file\("([^"]+)"\)', manifest)[1]
    return app / path / "build.gradle.kts"


def exercise(app, revision, batch):
    folder = "../span-" + revision[:12]
    commands = [shlex.split(line) for line in batch[0].setup["steps"][0]["code"].splitlines()]
    # Never run arbitrary shell or an alternate URL from a documentation file.
    if commands != [
        ["git", "init", folder],
        ["git", "-C", folder, "fetch", "--depth=1", REPO + ".git", revision],
        ["git", "-C", folder, "checkout", "--detach", revision],
    ]:
        raise ValueError(f"Unexpected checkout for {revision}")
    for command in commands:
        subprocess.run(command, cwd=app, check=True, stdout=subprocess.DEVNULL, timeout=120)
    package = (app / folder).resolve()
    actual = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=package, text=True).strip()
    if actual != revision:
        raise ValueError(f"Checked out {actual} instead of {revision}")
    for ex in batch:
        config = dependency(app, ex).resolve(strict=True)
        if not config.is_relative_to(package / "packages" / ex.sdk) or not config.is_file():
            raise ValueError(f"Wrong dependency for {ex.id}: {config}")
        if not (package / ex.path).is_file():
            raise ValueError(f"Missing native file for {ex.id}")
    print(f"Checked {len(batch)} {batch[0].sdk} paths at {actual}", flush=True)


if __name__ == "__main__":
    with TemporaryDirectory(prefix="span-install-") as root:
        app = Path(root) / "MyApp"
        app.mkdir()
        for sdk in ("flutter", "swift", "kotlin"):
            for revision, batch in examples(sdk).items():
                exercise(app, revision, batch)
