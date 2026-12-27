"""Package the exact SDK-copy site. Verify bytes against the v19 Actions ZIP."""
import argparse
from collections import Counter
from hashlib import sha256
import json
import os
from pathlib import Path
import subprocess
from zipfile import ZipFile

BASE = "91e6b2e8d8aca20a90a5f790b7e62d392a59e968"
SOURCE = "39a9ab307a0d1995abfeeb9c56df4996decb1c82"
BASE_ZIP = "ed992dcb56d6cb7196ff211f43485b5954017e61d07101c2ea7b27f84fefc9fd"
BEZEL = "frames/user-iphone-bezel.png"
BEZEL_HASH = "58e2ab0318adbf6dc5bed2e234383ed2bb2fa257ce0c93cea20a86c595fb5f16"
FOLDERS = ("frames/", "fonts/", "native-stills/", "native-videos/", "previews/")
CANDIDATE = Path("candidate")
DOCS = CANDIDATE / "packages/docs-web"
OUT = DOCS / "out"
TEMP = Path(os.environ["RUNNER_TEMP"])
EVIDENCE = TEMP / "evidence"
REFERENCE = TEMP / "v19.zip"


def digest(raw):
    return sha256(raw).hexdigest()


def check(value, reason):
    if not value:
        raise ValueError(reason)


def inventory(archive):
    names = [i.filename for i in archive.infolist() if not i.is_dir()]
    check(len(names) == len(set(names)), "Duplicate paths in artifact")
    for name in names:
        path = Path(name)
        check(path.as_posix() == name and not path.is_absolute() and ".." not in path.parts
              and "\\" not in name and "\n" not in name, f"Unexpected ZIP path {name!a}")
    return {name: digest(archive.read(name)) for name in names}


def compare(expected, actual, label):
    changed = [p for p in sorted(set(expected) | set(actual)) if expected.get(p) != actual.get(p)]
    check(not changed, f"{label} differs at {len(changed)} paths: {changed[:8]}")
    print(f"PASS {label}: {len(actual)} identical files")


def sums(file, entries):
    raw = "".join(f"{entries[k]}  {k}\n" for k in sorted(entries)).encode()
    (EVIDENCE / file).write_bytes(raw)
    return digest(raw)


def prepare():
    check(subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=CANDIDATE, text=True).strip() == SOURCE,
          "Unexpected site source")
    check(digest(REFERENCE.read_bytes()) == BASE_ZIP, "Wrong v19 artifact")
    EVIDENCE.mkdir()
    with ZipFile(REFERENCE) as z:
        original = inventory(z)
        check(original[BEZEL] == BEZEL_HASH, "Original bezel digest")
        # v19's importer serializes this manifest using json.dumps ASCII
        # escaping. Require identical records before using those original bytes.
        manifest = "native-videos/manifest.json"
        tracked_manifest = DOCS / "public" / manifest
        raw = z.read(manifest)
        check(json.loads(raw) == json.loads(tracked_manifest.read_bytes()),
              "The v19 recording catalog differs from the source checkout")
        print("Identical v19 recording metadata", digest(tracked_manifest.read_bytes()), digest(raw))
        tracked_manifest.write_bytes(raw)
        previews = [p for p in original if p.startswith("previews/")]
        check(len(previews) == 212 and all(p.endswith(".png") and len(Path(p).parts) == 2 for p in previews),
              "Unexpected v19 web preview set")
        target = DOCS / "public/previews"
        target.mkdir()
        for name in previews:
            (target / Path(name).name).write_bytes(z.read(name))
    tracked = {p.relative_to(DOCS / "public").as_posix(): digest(p.read_bytes())
               for p in (DOCS / "public").rglob("*") if p.is_file()}
    compare({p: original.get(p) for p in tracked}, tracked, "v19 public source and web previews")
    print("Reused the v19 previews without making new screenshots or recordings")


def verify():
    with ZipFile(REFERENCE) as z:
        original = inventory(z)
    files = {}
    for path in OUT.rglob("*"):
        check(not path.is_symlink(), "Symlink in static build")
        if path.is_file():
            check(not path.name.startswith(".env") and ".git" not in path.parts, "Unexpected build file")
            files[path.relative_to(OUT).as_posix()] = digest(path.read_bytes())
    baseline = {p: h for p, h in original.items() if p.startswith(FOLDERS)}
    media = {p: h for p, h in files.items() if p.startswith(FOLDERS)}
    # Only the runner and source identifier in the benchmark report change.
    meta = "native-videos/format-benchmark-current-meta.json"
    with ZipFile(REFERENCE) as z:
        expected = json.loads(z.read(meta))
    actual = json.loads((OUT / meta).read_bytes())
    expected.update(buildRun=os.environ["GITHUB_RUN_ID"], buildSourceCommit=SOURCE)
    check(actual == expected, "Unexpected change in benchmark evidence")
    baseline.pop(meta)
    media.pop(meta)
    compare(baseline, media, "v19 native media, manifests, fonts, frames and web previews")
    check(files[BEZEL] == BEZEL_HASH, "Bezel bytes changed")
    for name in ("index.html", "LICENSE", "NOTICE", "MOTION-LICENSE", "mcp/span-mcp.zip",
                 "docs/manifest.json", "native-coverage.json"):
        check(name in files, f"Missing {name}")
    for name in ("LICENSE", "NOTICE", "MOTION-LICENSE", "native-coverage.schema.json"):
        check(files[name] == original[name], f"Changed {name}")
    check(json.loads((OUT / "docs/manifest.json").read_bytes())["docsRevision"] == SOURCE,
          "Wrong source revision in documentation")
    coverage = json.loads((OUT / "native-coverage.json").read_bytes())
    counts = coverage["totals"]
    check(coverage["catalogFamilies"] == 133 and counts["copySdkValidatedPairs"] == 399 and
          counts["noCopySdkProofPairs"] == 0 and counts["sourceBacked"] == 399 and
          counts["recordingPairs"] == 367 and counts["stillOnlyPairs"] == 32, "Coverage mismatch")
    snippets = digest((DOCS / "src/snippets.json").read_bytes())
    check(coverage["provenance"]["snippetsSha256"] == snippets, "Stale coverage")
    report = dict(sourceCommit=SOURCE, workflowCommit=os.environ["GITHUB_SHA"],
                  runId=int(os.environ["GITHUB_RUN_ID"]), v19Commit=BASE, v19Run=52066313009,
                  v19Artifact=17958813295, v19ArtifactSha256=BASE_ZIP, bezelSha256=BEZEL_HASH,
                  sourceSnippetSha256=snippets, indexSha256=files["index.html"], totals=counts,
                  mediaFilesByFolder=dict(Counter(p.split("/")[0] for p in media)),
                  identicalV19Files=len(media), files=len(files),
                  mediaInventorySha256=sums("V19-SHA256SUMS", media),
                  fullInventorySha256=sums("SHA256SUMS", files))
    (EVIDENCE / "provenance.json").write_text(json.dumps(report, indent=2) + "\n")
    print(json.dumps(report, sort_keys=True))


def receipt():
    archive = TEMP / "candidate.zip"
    checksum = digest(archive.read_bytes())
    check(checksum == os.environ["DIGEST"].removeprefix("sha256:"), "Actions ZIP digest mismatch")
    with ZipFile(archive) as z:
        contents = inventory(z)
    expected = {s[66:]: s[:64] for s in (EVIDENCE / "SHA256SUMS").read_text().splitlines()}
    compare(expected, contents, "downloaded Actions site ZIP")
    file = EVIDENCE / "provenance.json"
    report = json.loads(file.read_bytes())
    report.update(artifactId=int(os.environ["ARTIFACT_ID"]), artifactSha256=checksum,
                  zipBytes=archive.stat().st_size)
    file.write_text(json.dumps(report, indent=2) + "\n")
    print(json.dumps(report, sort_keys=True))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=("prepare", "verify", "receipt"))
    {"prepare": prepare, "verify": verify, "receipt": receipt}[parser.parse_args().mode]()
