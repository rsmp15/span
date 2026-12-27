"""Build and verify a new source-only ZIP of all 399 examples and launchers."""
import argparse
from hashlib import sha256
import json
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

from catalog import ROOT, REPO, SNIPPETS
from evidence import copies, verify

TARGETS = {
    "flutter": ("Flutter", "flutter", "lib/main.dart"),
    "swift": ("SwiftUI", "swiftui", "ContentView.swift"),
    "kotlin": ("Kotlin Compose", "kotlin", "MainActivity.kt"),
}


def notices():
    # Reuse the license inventory of the Markdown and MCP exports.
    with TemporaryDirectory() as tmp:
        subprocess.run(["node", str(ROOT / "packages/span-mcp/scripts/export-docs.mjs"),
                        "--out", tmp], check=True, stdout=subprocess.DEVNULL)
        docs = Path(tmp) / "docs"
        manifest = json.loads((docs / "manifest.json").read_bytes())
        for item in manifest["licenseFiles"]:
            name = item["path"].removeprefix("/docs/")
            if name not in ("LICENSE", "NOTICE") and not name.startswith("licenses/"):
                raise ValueError(f"Unexpected license path {name}")
            raw = (docs / name).read_bytes()
            if sha256(raw).hexdigest() != item["sha256"] or raw != (ROOT / item["sourcePath"]).read_bytes():
                raise ValueError(f"License mismatch for {name}")
            yield name, raw


def guide(title, name, ex, item, launcher):
    setup = ex.setup
    proof = item["copyValidation"]
    lines = [f"# {title} · {name}", setup["requirements"], setup["instruction"],
             f"Use [the example]({setup['fileName']}) and [the launcher]({launcher}) in your app. "
             f"The entry point is `{setup['entryPoint']}`."]
    if setup["note"]:
        lines.append(setup["note"])
    if ex.sdk == "flutter" and ex.family == "glass":
        lines.append("**Android emulator limitation.** Flutter 3.47.0 reports this opt-out as deprecated. "
                     "Use it for this debug session only. Keep production manifests unchanged.")
    if ex.id == "chat-attachment":
        lines.append({
            "kotlin": "The sample creates a text file in the app cache. The picker reads local metadata.",
            "swift": "The sample action writes a local text file in the app’s temporary directory.",
            "flutter": "The test passed metadata through the caller’s picker callback. Test the system picker in your app.",
        }[ex.sdk])
    for step in setup["steps"][:-1]:
        lines.extend(["## " + step["label"], "```" + step["language"] + "\n" + step["code"] + "\n```"])
    lines.extend(["## Source and checks",
                  f"[Pinned native package]({setup['packageSource']}) · [Catalog source]({item['source']})",
                  proof["status"], f"[SDK test job]({proof['job']})" +
                  (f" · [iOS test job]({proof['iosJob']})" if proof.get("iosJob") else ""),
                  f"Example SHA-256 `{ex.digest}`",
                  "[Apache 2.0](../../LICENSE) · [Attribution](../../NOTICE) · [SDK notices](../../licenses/)"])
    return ("\n\n".join(lines) + "\n").encode()


def build(path):
    data = json.loads(SNIPPETS.read_bytes())
    verify(data)
    revision = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip()
    catalog = json.loads((ROOT / "catalog/components.json").read_bytes())["components"]
    titles = {c["id"]: c.get("title") or c["id"].replace("-", " ").title() for c in catalog}
    files = dict(notices())
    if len(files) < 12 or not {"LICENSE", "NOTICE"} <= files.keys():
        raise ValueError("Incomplete license inventory")
    index = [
        "# Span native examples", "",
        "Choose a component and one SDK below. Each folder contains a source file, a matching launcher "
        "and setup instructions for that example’s exact Span package revision.", "",
        "Use one example at a time in an existing app. To combine examples, give their entry points "
        "distinct names and check that the chosen package revision supports every control.", "",
        "- **Flutter** — Merge the dependency entries, run `flutter pub get` and use both Dart files in `lib/`.",
        "- **SwiftUI** — Add the local package in Xcode, link `SpanUI` and include both files in the app target.",
        "- **Kotlin Compose** — Merge the Gradle entries and paste both Kotlin files below matching package lines.", "",
        f"[Source revision {revision[:12]}]({REPO}/tree/{revision}) · [License](LICENSE) · [Attribution](NOTICE) · "
        "[SDK notices](licenses/) · [Checksums](SHA256SUMS)", "",
        "Package checkouts require network access. The ZIP contains no installed SDKs, binaries or media. "
        "Simulator checks cover the documented configurations and selected actions. Test other OS releases, "
        "devices and states in your application.", "",
        "| Component | Flutter | SwiftUI | Kotlin Compose |", "| --- | --- | --- | --- |",
    ]
    for component, title in sorted(titles.items(), key=lambda pair: pair[1].casefold()):
        links = [f"[{name}]({folder}/{component}/README.md)" for name, folder, _ in TARGETS.values()]
        index.append("| " + " | ".join([title, *links]) + " |")
    files["README.md"] = ("\n".join(index) + "\n").encode()
    for sdk, (name, folder, launcher) in TARGETS.items():
        for ex in copies(sdk):
            base = f"{folder}/{ex.id}/"
            files[base + ex.setup["fileName"]] = ex.code.encode()
            files[base + launcher] = ex.setup["steps"][-1]["code"].encode()
            files[base + "README.md"] = guide(titles[ex.id], name, ex, data[ex.id][sdk], launcher)
    files["SHA256SUMS"] = "".join(f"{sha256(files[n]).hexdigest()}  {n}\n" for n in sorted(files)).encode()
    with ZipFile(path, "x") as archive:
        for name, content in sorted(files.items()):
            if Path(name).is_absolute() or ".." in Path(name).parts:
                raise ValueError(f"Invalid ZIP entry {name}")
            archive.writestr(ZipInfo(name), content, compress_type=ZIP_DEFLATED)
    with ZipFile(path) as saved:
        if saved.testzip() is not None or sorted(saved.namelist()) != sorted(files):
            raise ValueError("Corrupt or incomplete ZIP")
        for filename, raw in files.items():
            if saved.read(filename) != raw:
                raise ValueError(f"Archive changed {filename}")
        for sdk, (_, folder, launcher) in TARGETS.items():
            for ex in copies(sdk):
                base = f"{folder}/{ex.id}/"
                digest = sha256(saved.read(base + ex.setup["fileName"])).hexdigest()
                if digest != data[ex.id][sdk]["copyValidation"]["sourceSha256"]:
                    raise ValueError(f"Wrong copy for {base}")
                if saved.read(base + launcher).decode() != ex.setup["steps"][-1]["code"]:
                    raise ValueError(f"Wrong launcher for {base}")
    print("Verified 399 native files, 399 launchers, installation guides and notices:", path)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("destination", type=Path, help="New .zip output path")
    build(parser.parse_args().destination)
