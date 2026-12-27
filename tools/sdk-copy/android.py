"""Standalone Android app + real instrumentation suite for each Compose package pin."""
import argparse
from pathlib import Path
import re
import shutil
import subprocess
import xml.etree.ElementTree as XML

from catalog import examples, fetch, materialize, report


def cited_body(ex, lines):
    if ex.id in ("accordion", "checkbox"):
        return "\n".join(lines).strip()
    label = ex.id.removeprefix("motion-") if ex.family == "motion" else ex.id
    # Match a particular switch arm even for catalog URLs citing the whole file.
    case = next((i for i, line in enumerate(lines)
                 if line.strip().startswith('"') and "->" in line
                 and f'"{label}"' in line.split("->", 1)[0]), None)
    if case is None:
        raise ValueError(f"Wrong Compose case for {ex.id}")
    body = lines[case].split("->", 1)[1].strip()
    if not body.startswith("{"):
        return body
    if not body.endswith("}"):
        indent = len(lines[case]) - len(lines[case].lstrip())
        end = next((i for i in range(case + 1, len(lines))
                    if lines[i].rstrip() == " " * indent + "}"), None)
        if end is None:
            raise ValueError(f"Unclosed Compose case for {ex.id}")
        body = "\n".join([body] + lines[case + 1:end + 1])
    return body[1:-1].strip()


def compact(code):
    # A few copies use line breaks instead of ';' between Kotlin statements.
    # Keep literal text intact, including spaces in user-visible labels.
    return "".join(re.findall(r'"(?:\\.|[^"\\])*"|[^\s;]', code))


def check_source(ex, lines):
    segment = "\n".join(lines)
    if not re.search(r"@Composable\s+fun Example\(\)", ex.code):
        raise ValueError(f"Missing composable entry point for {ex.id}")
    if not re.search(r"^import dev\.span\.ui\.", ex.code, flags=re.MULTILINE):
        raise ValueError(f"Missing Span import for {ex.id}")
    body = cited_body(ex, lines)
    if not body or compact(body) not in compact(ex.code):
        raise ValueError(f"Changed native expression for {ex.id}")
    if ex.id in ("accordion", "checkbox"):
        if f"Hero{ex.id.title()}Variants()" not in ex.code.split("fun Example()")[-1]:
            raise ValueError(f"Missing native entry point for {ex.id}")
    if ex.family in ("advanced", "glass"):
        call = "AdvancedExample" if ex.family == "advanced" else "GlassExample"
        argument = f'"{ex.id}"' if re.search(r"\bid\b", body) else ""
        if f"{call}({argument})" not in ex.code.split("fun Example()")[-1]:
            raise ValueError(f"Wrong native entry point for {ex.id}")
    if ex.id == "chat-attachment":
        picker = "@Composable private fun AttachmentsExample()"
        if picker not in segment or segment[segment.index(picker):].strip() not in ex.code:
            raise ValueError("Chat attachment must include the real Android document picker")


def app_name(revision):
    return "app" + revision[:12]


def prepare(root, groups):
    root.mkdir(parents=True, exist_ok=False)
    settings = None
    includes = []
    for revision, batch in groups.items():
        name = app_name(revision)
        library = "span" + revision[:12]
        checkout = root / revision
        app = root / name
        cases, methods = [], []
        for ex, lines in materialize(checkout, batch):
            check_source(ex, lines)
            package = "dev.span.copies.case_" + ex.symbol
            directory = app / "src/main/kotlin" / ex.symbol
            prefix = f"package {package}\n\n"
            ex.save(directory / ex.setup["fileName"], prefix)
            (directory / "MainActivity.kt").write_text(prefix + ex.setup["steps"][-1]["code"])
            cases.append(f'                        "{ex.id}" -> {package}.Example()')
            methods.append(f'    @Test fun test_{ex.symbol}() = show("{ex.id}", "{ex.family}")')
        kotlin = checkout / "packages/kotlin"
        # Keep the actual pinned plugin versions, repositories, BOM, activity
        # library and min/target SDKs. No catalog source enters the app.
        build = (kotlin / "catalog/build.gradle.kts").read_text()
        for plugin in batch[0].setup["steps"][2]["code"].splitlines():
            if plugin.strip().startswith('id(') and plugin not in (kotlin / "build.gradle.kts").read_text():
                raise ValueError(f"Stale plugin setup for {revision}: {plugin}")
        for config in batch[0].setup["steps"][3]["code"].splitlines():
            if (config.strip().startswith(("implementation(", "id(", "compileSdk ="))
                    and config.strip() not in build):
                raise ValueError(f"Stale app setup for {revision}: {config}")
        base = (kotlin / "settings.gradle.kts").read_text().split('include(":span"')[0]
        if settings is None:
            settings = base
            for file in ("build.gradle.kts", "gradle.properties"):
                shutil.copyfile(kotlin / file, root / file)
        if base != settings or any((kotlin / f).read_bytes() != (root / f).read_bytes()
                                   for f in ("build.gradle.kts", "gradle.properties")):
            raise ValueError(f"Different Android toolchain for {revision}")
        includes.append(f'include(":{library}", ":{name}")\n'
                        f'project(":{library}").projectDir = file("{revision}/packages/kotlin/span")')
        (app / "build.gradle.kts").write_text(
            build.replace('project(":span")', f'project(":{library}")')
                 .replace('applicationId = "dev.span.catalog"', f'applicationId = "dev.span.copies.{name}"'))
        shutil.copyfile(kotlin / "catalog/src/main/AndroidManifest.xml", app / "src/main/AndroidManifest.xml")
        for file, source_set, marker, code in [
            ("MainActivity.kt", "main", "// CASES", cases),
            ("CopyTests.kt", "androidTest", "// TESTS", methods),
        ]:
            dest = app / "src" / source_set / "kotlin" / file
            dest.parent.mkdir(parents=True, exist_ok=True)
            template = Path(__file__).with_name(file).read_text()
            dest.write_text(template.replace(marker, "\n".join(code)))
        print(f"{len(batch)} Compose copies in {name} with {revision}")
    (root / "settings.gradle.kts").write_text(settings + "\n".join(includes) + "\n")


def verify(root, groups):
    for revision, batch in groups.items():
        out = root / app_name(revision) / "build/outputs/androidTest-results/connected"
        tests = []
        for path in out.rglob("TEST-*.xml"):
            for test in XML.parse(path).iter("testcase"):
                if any(test.find(tag) is not None for tag in ("skipped", "failure", "error")):
                    raise ValueError(f"Unsuccessful Android case {test.attrib}")
                tests.append(test.attrib["name"])
        if sorted(tests) != sorted("test_" + ex.symbol for ex in batch):
            raise ValueError(f"Unexpected or missing Android tests for {revision}: {tests}")
        report(batch, "android-emulator-layout")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("mode", choices=["prepare", "assemble", "test"])
    parser.add_argument("root", type=Path)
    parser.add_argument("--fetch", action="store_true")
    args = parser.parse_args()
    groups = examples("kotlin")
    if args.fetch:
        fetch(groups)
    if args.mode == "prepare":
        prepare(args.root, groups)
    else:
        tasks = (["assembleDebug", "assembleDebugAndroidTest"] if args.mode == "assemble"
                 else ["connectedDebugAndroidTest"])
        subprocess.run(["gradle", "--no-daemon", "--max-workers=2", "--continue",
                        *[f":{app_name(rev)}:{task}" for rev in groups for task in tasks]],
                       cwd=args.root, check=True)
        if args.mode == "test":
            verify(args.root, groups)
