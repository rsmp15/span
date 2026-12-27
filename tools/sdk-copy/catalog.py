"""Read the same native text as the docs Copy button. No fixture copies in git."""
from collections import defaultdict
from dataclasses import dataclass
from functools import lru_cache
from hashlib import sha256
import json
from pathlib import Path
import re
import subprocess

ROOT = Path(__file__).resolve().parents[2]
SNIPPETS = ROOT / "packages/docs-web/src/snippets.json"
REPO = "https://github.com/rsmp15/span"
COUNTS = {"core": 44, "motion": 62, "glass": 12, "advanced": 15}


@dataclass(frozen=True)
class Example:
    id: str
    family: str
    sdk: str
    revision: str
    path: str
    start: int
    end: int
    code: str

    @property
    def symbol(self):
        return self.id.replace("-", "_")

    @property
    def digest(self):
        return sha256(self.code.encode()).hexdigest()

    @property
    def setup(self):
        instructions = installations(self.sdk)[self.id]
        if instructions["revision"] != self.revision:
            raise ValueError(f"Installation pin does not match {self.id}")
        return instructions

    @property
    def setup_digest(self):
        raw = json.dumps(self.setup, ensure_ascii=False, separators=(",", ":"))
        return sha256(raw.encode()).hexdigest()

    def save(self, path, prefix=""):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes((prefix + self.code).encode())
        if path.read_bytes()[len(prefix.encode()):] != self.code.encode():
            raise ValueError(f"Copy text changed for {self.id}")


@lru_cache(maxsize=3)
def installations(sdk):
    # Exercise the same launcher code, file names and dependencies as the docs.
    return json.loads(subprocess.check_output(
        ["node", str(Path(__file__).with_name("setup.mjs")), sdk], cwd=ROOT))


def examples(sdk):
    components = json.loads((ROOT / "catalog/components.json").read_bytes())["components"]
    data = json.loads(SNIPPETS.read_bytes())
    if len(data) != len(components) or set(data) != {c["id"] for c in components}:
        raise ValueError("Catalog and snippet identifiers differ")
    counts = defaultdict(int)
    groups = defaultdict(list)
    for component in components:
        name, family = component["id"], component["family"]
        if not re.fullmatch(r"[a-z0-9]+(?:-[a-z0-9]+)*", name):
            raise ValueError(f"Invalid component identifier {name}")
        counts[family] += 1
        row = data[name][sdk]
        source = re.fullmatch(re.escape(REPO) + r"/blob/([0-9a-f]{40})/"
                              rf"(packages/{sdk}/[\w./-]+)#L(\d+)(?:-L(\d+))?", row["source"])
        if not source or not row["code"].strip():
            raise ValueError(f"Missing {sdk} source for {name}")
        revision, path, start, end = source.groups()
        if ".." in Path(path).parts:
            raise ValueError(f"Invalid source path {path}")
        ex = Example(name, family, sdk, revision, path, int(start), int(end or start), row["code"])
        proof = row.get("copyValidation")
        if proof and (proof["sourceCommit"] != revision or proof["sourceSha256"] != ex.digest):
            raise ValueError(f"Stale SDK evidence for {name}/{sdk}")
        if proof and proof.get("setupSha256") and proof["setupSha256"] != ex.setup_digest:
            raise ValueError(f"Stale app setup for {name}/{sdk}")
        groups[revision].append(ex)
    if counts != COUNTS:
        raise ValueError(f"Unexpected catalog counts {counts}")
    return groups


def fetch(groups):
    # Only immutable commits in the public Span repository, no checkout token.
    subprocess.run(["git", "fetch", "--no-tags", "--depth=1", REPO + ".git", *groups],
                   cwd=ROOT, check=True)


def materialize(root, batch):
    """Export only the pinned native package and check every cited line range."""
    first = batch[0]
    root.mkdir(parents=True, exist_ok=False)
    package = "packages/" + first.sdk
    archive = subprocess.check_output(["git", "archive", first.revision, package], cwd=ROOT)
    subprocess.run(["tar", "-xf", "-", "-C", str(root)], input=archive, check=True)
    for ex in batch:
        lines = (root / ex.path).read_text().splitlines()
        if not (1 <= ex.start <= ex.end <= len(lines)):
            raise ValueError(f"Bad source line range for {ex.id}")
        yield ex, lines[ex.start - 1:ex.end]


def report(batch, scope):
    for ex in batch:
        print(f"SDK-PASS {ex.sdk} {ex.id} {ex.revision} {ex.digest} {scope} {ex.setup_digest}", flush=True)
