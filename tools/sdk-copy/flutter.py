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
    if ex.family == "core":
        expression = lines[0].split("=> ", 1)[1].rstrip(",")
        if f"'{ex.id}':" not in lines[0] or f"Widget example(BuildContext context) => {expression}" not in ex.code:
            raise ValueError(f"Missing gallery expression in {ex.id}")
    elif ex.family == "motion":
        widget = re.search(r"class (SpanMotion\w+) extends", source)
        if not widget or widget.group(1) + "(" not in ex.code:
            raise ValueError(f"Missing motion class in {ex.id}")
    else:
        api = re.compile(r"\bSpan[A-Z]\w+")
        name = ex.id.removeprefix("glass-") if ex.family == "glass" else ex.id
        if f"'{name}'" not in source or not set(api.findall(source)) & set(api.findall(ex.code)):
            raise ValueError(f"Wrong native source for {ex.id}")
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
    if family not in ("glass", "motion"):
        template = template.replace("import 'package:span/span.dart';", "")
    if family == "motion":
        template = template.replace("// CALLBACK", "String? received;").replace("// RESET", "received = null;")
    (app / "integration_test").mkdir()
    (app / "integration_test/copied_test.dart").write_text(template)
    return app


def run(app, batch, device):
    subprocess.run(["flutter", "pub", "get"], check=True, cwd=app)
    subprocess.run(["flutter", "analyze", "lib", "integration_test"], check=True, cwd=app)
    subprocess.run(["flutter", "test", "integration_test/copied_test.dart",
                    "-d", device, "--reporter", "expanded"], check=True, cwd=app)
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
    for revision, batch in groups.items():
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
