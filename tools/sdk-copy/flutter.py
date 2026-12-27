"""Run the actual Flutter clipboard entries on Android or iOS outside the gallery."""
import argparse
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

from catalog import COUNTS, examples, fetch, materialize, report


def check_source(ex, lines):
    source = "\n".join(lines)
    if "import 'package:span/span.dart';" not in ex.code:
        raise ValueError(f"Missing public Span import in {ex.id}")
    if ex.family == "motion":
        widget = re.search(r"class (SpanMotion\w+) extends", source)
        if not widget or widget.group(1) + "(" not in ex.code:
            raise ValueError(f"Missing motion class in {ex.id}")
        if ex.id not in ("motion-before-after", "motion-number") and "onChanged: onChanged" not in ex.code:
            raise ValueError(f"Missing motion callback in {ex.id}")
    else:
        name = ex.id.removeprefix("glass-") if ex.family == "glass" else ex.id
        label, arrow, expression = source.partition("=>")
        if not arrow or f"'{name}'" not in label:
            raise ValueError(f"Wrong Flutter source for {ex.id}")
        expression = expression.strip().removesuffix(",")
        if ex.id == "separator":
            expression = expression.replace("A modern React Native component library.",
                                            "A native Flutter component library.")
        if ex.id in ("progress-bar", "progress-circle"):
            # The two copies select one arm of the catalog's conditional.
            bar, circle = expression.splitlines()[1:3]
            selected = bar.split(") ", 1)[1] + "," if ex.id == "progress-bar" else circle.split("else ")[1]
            expression = expression.replace(bar + "\n" + circle, "      " + selected)
        entry = {"core": "Widget example(BuildContext context)",
                 "glass": "Widget _control(Backdrop backdrop)",
                 "advanced": "Widget _content()"}[ex.family]
        if f"{entry} => {expression};" not in ex.code:
            raise ValueError(f"Missing cited Flutter expression for {ex.id}")
    if ex.family != "core" and "class Example extends " not in ex.code:
        raise ValueError(f"Missing Flutter entry in {ex.id}")


def prepare(root, batch):
    app = root / "consumer"
    imports, tests = [], []
    for ex, lines in materialize(root, batch):
        check_source(ex, lines)
        name = "copy_" + ex.symbol
        directory = app / "lib" / name
        ex.save(directory / Path(ex.setup["fileName"]).name)
        (directory / "main.dart").write_text(ex.setup["steps"][-1]["code"])
        imports.append(f"import 'package:consumer/{name}/span_example.dart' as {name};")
        if ex.family == "core":
            builder = name + ".example"
        elif ex.family == "motion" and ex.id not in ("motion-before-after", "motion-number"):
            builder = f"(_) => {name}.Example(onChanged: (value) => received = value)"
        else:
            builder = f"(_) => {name}.Example()"
        tests.append(f"    '{ex.id}': {builder},")
    # Only native project scaffolding is reused. No gallery Dart, helpers,
    # analysis exclusions or transitive imports are available to the consumer.
    for platform in ("android", "ios"):
        shutil.copytree(root / "packages/flutter/example" / platform, app / platform)
    shutil.copyfile(root / "packages/flutter/example/.metadata", app / ".metadata")
    # Use the documented dependencies, resolving the pin inside the test tree.
    manifests = {ex.setup["steps"][1]["code"] for ex in batch}
    dependencies = max(manifests, key=len)
    if not all(dependencies.startswith(manifest) for manifest in manifests):
        raise ValueError("Incompatible dependencies in a Flutter consumer batch")
    dependencies = dependencies.replace("../span-" + batch[0].revision[:12] + "/", "../")
    (app / "pubspec.yaml").write_text(f"""name: consumer
publish_to: none
version: 1.0.0+1
environment:
  sdk: ^3.13.0
{dependencies}
dev_dependencies:
  flutter_test:
    sdk: flutter
  integration_test:
    sdk: flutter
flutter:
  uses-material-design: true
""")
    main = Path(__file__).with_name("consumer.dart").read_text()
    first = batch[0]
    builder = "first.example" if first.family == "core" else "(_) => first.Example()"
    main = main.replace("FIRST_FILE", "copy_" + first.symbol + "/span_example")
    main = main.replace("FIRST_BUILDER", builder)
    if first.family == "glass":
        main = main.replace("// INITIALIZE", "await initializeSpanGlass();")
    (app / "lib/main.dart").write_text(main)
    template = Path(__file__).with_name("consumer_test.dart").read_text()
    family = batch[0].family
    if any(ex.family != family for ex in batch):
        raise ValueError("Split tests by package revision and family")
    interaction = Path(__file__).with_name(f"{family}.dart.inc").read_text()
    template = template.replace("// IMPORTS", "\n".join(imports)).replace("// COPIES", "\n".join(tests))
    template = template.replace("// CHECK INTERACTION", interaction)
    if family == "glass":
        template = template.replace("// INITIALIZE", "setUpAll(initializeSpanGlass);")
    if family == "core":
        template = template.replace("import 'package:span/span.dart';", "")
    if family == "motion":
        template = template.replace("// CALLBACK", "String? received;").replace("// RESET", "received = null;")
    (app / "integration_test").mkdir()
    (app / "integration_test/copied_test.dart").write_text(template)
    return app


def run(app, batch, device):
    subprocess.run(["flutter", "pub", "get"], check=True, cwd=app)
    subprocess.run(["flutter", "analyze", "lib", "integration_test"], check=True, cwd=app)
    android = device.startswith("emulator-")
    # Use the exact documented Android debug renderer for the Glass batch.
    args = []
    if android and batch[0].family == "glass":
        for ex in batch:
            if ex.setup["steps"][-2]["code"] != "flutter run --no-enable-impeller":
                raise ValueError(f"Missing Android Glass renderer instructions in {ex.id}")
        args.append("--no-enable-impeller")
        print("Flutter Glass on Android with --no-enable-impeller", flush=True)
    with tempfile.TemporaryFile() as log:
        tools = ["adb", "-s", device]
        logcat = subprocess.Popen([*tools, "logcat", "-T", "1", "-v", "brief", "-s",
                                   "flutter:I", "AndroidRuntime:E", "libc:F", "DEBUG:E", "lmkd:I"],
                                  stdout=log, stderr=subprocess.STDOUT) if android else None
        try:
            subprocess.run(["flutter", "test", *args, "integration_test/copied_test.dart",
                            "-d", device, "--reporter", "expanded"], check=True, cwd=app)
        except subprocess.CalledProcessError:
            if logcat:
                log.seek(0)
                print(log.read().decode(errors="replace")[-5000:], flush=True)
                for counter in ("memory.events", "memory.current", "memory.max"):
                    file = Path("/sys/fs/cgroup") / counter
                    if file.exists():
                        print(counter, file.read_text(), flush=True)
                subprocess.run(["adb", "devices"], timeout=20)
            raise
        finally:
            if logcat:
                logcat.terminate()
                logcat.wait(timeout=20)
        if args:
            log.seek(0)
            messages = log.read().decode(errors="replace").splitlines()
            for line in messages:
                if "rendering backend" in line or "Impeller opt-out" in line:
                    print(line)
            if any("Using the Impeller rendering backend" in line for line in messages):
                raise ValueError("The Glass test did not apply the documented debug renderer")
    report(batch, "flutter-analyze-device")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--fetch", action="store_true")
    parser.add_argument("--device", help="Android/iOS device ID. Omit for source checks only.")
    parser.add_argument("--families", nargs="+", choices=list(COUNTS), default=list(COUNTS))
    args = parser.parse_args()
    groups = {rev: batch for rev, batch in examples("flutter").items()
              if batch[0].family in args.families}
    if sum(map(len, groups.values())) != sum(COUNTS[f] for f in args.families):
        raise ValueError("Incorrect Flutter batch size")
    if args.fetch:
        fetch(groups)
    failed = []
    for revision, batch in sorted(groups.items(), key=lambda item: args.families.index(item[1][0].family)):
        # Check the toggle first to distinguish a cold mount from accumulated device state.
        batch = sorted(batch, key=lambda entry: entry.id != "glass-switch")
        with tempfile.TemporaryDirectory(prefix="span-flutter-") as tmp:
            app = prepare(Path(tmp) / "Copy", batch)
            print(f"{len(batch)} standalone Dart libraries at {revision}", flush=True)
            if args.device:
                try:
                    run(app, batch, args.device)
                except subprocess.CalledProcessError as error:
                    print(error, flush=True)
                    failed.append(revision)
    if failed:
        raise SystemExit(f"Failed Flutter batches: {failed}")
