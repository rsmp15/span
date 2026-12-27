"""Compile each copied Swift file unchanged in its own module, then lay it out on iOS."""
import argparse
import json
from pathlib import Path
import shutil
import subprocess
import tempfile

from catalog import examples, fetch, materialize, report


def check_source(ex, lines):
    # The two glass navigation examples also include the enclosing navigation
    # logic. Match their actual case body within the longer cited range.
    label = ex.id.removeprefix("motion-").removeprefix("glass-") if ex.family != "core" else ex.id
    case = next((i for i, line in enumerate(lines)
                 if line.strip().lower() == f"case .{label.replace('-', '')}:"), None)
    if case is None:
        raise ValueError(f"{ex.id} is not the cited switch case")
    body = [line.strip() for line in lines[case + 1:] if line.strip()]
    copied = [line.strip() for line in ex.code.splitlines() if line.strip()]
    if not body or "\n".join(body) not in "\n".join(copied):
        raise ValueError(f"{ex.id} does not contain its exact catalog body")
    entry = "ExampleView" if ex.family in ("core", "motion") else "Example"
    if not {"import SwiftUI", "import SpanUI", f"struct {entry}: View {{"}.issubset(copied):
        raise ValueError(f"Missing SwiftUI imports or public example entry for {ex.id}")
    if entry == "ExampleView" and "count += 1" in ex.code and "Interaction count:" not in ex.code:
        raise ValueError(f"Missing native action feedback for {ex.id}")
    return entry


def prepare(root, batch):
    modules = []
    imports = []
    factories = []
    methods = []
    for ex, lines in materialize(root, batch):
        entry = check_source(ex, lines)
        module = "Copy_" + ex.symbol
        directory = root / "Sources" / module
        if ex.setup["entryPoint"] != entry + "()":
            raise ValueError(f"Stale call site for {ex.id}")
        ex.save(directory / ex.setup["fileName"])
        (directory / "ContentView.swift").write_text(ex.setup["steps"][-1]["code"])
        # This file is separate so the clipboard text has neither injected
        # imports nor access to other snippets or the internals of SpanUI.
        (directory / "Entry.swift").write_text(
            "import SwiftUI\n@MainActor public func makeView() -> some View { ContentView() }\n")
        modules.append(module)
        imports.append(f"import {module}")
        factories.append(f"    @MainActor public static func show_{ex.symbol}() -> some View "
                         f"{{ {module}.makeView() }}")
        methods.append(f"    @MainActor func test_{ex.symbol}() async throws {{\n"
                       f"        try check(Copies.show_{ex.symbol}())\n    }}")
    product = root / "Sources/SpanCopies"
    product.mkdir()
    (product / "Copies.swift").write_text(
        "import SwiftUI\n" + "\n".join(imports) + "\npublic enum Copies {\n"
        + "\n".join(factories) + "\n}\n")
    tests = root / "Tests/SpanCopiesTests"
    tests.mkdir(parents=True)
    template = Path(__file__).with_name("LayoutTests.swift").read_text()
    (tests / "LayoutTests.swift").write_text(
        template.replace("// CASES", "\n".join(methods)))
    (root / "Package.swift").write_text(f"""// swift-tools-version: 5.9
import PackageDescription
let modules = {json.dumps(modules)}
let package = Package(
    name: "SpanCopies",
    platforms: [.iOS(.v16), .macOS(.v13)],
    products: [.library(name: "SpanCopies", targets: ["SpanCopies"])],
    dependencies: [.package(path: "packages/swift")],
    targets: modules.map {{ Target.target(name: $0, dependencies: [
        .product(name: "SpanUI", package: "swift")
    ]) }} + [
        .target(name: "SpanCopies", dependencies: modules.map {{ .target(name: $0) }}),
        .testTarget(name: "SpanCopiesTests", dependencies: ["SpanCopies"])
    ]
)
""")


def prepare_interaction(root, batch):
    targets = {
        "button": ("sm", "interaction-count", "Interaction count: 0", "Interaction count: 1"),
        "motion-button": ("Secondary", "motion-interaction-count", "Interaction count: 0", "Interaction count: 1"),
        "glass-button": ("Regular glass action", "interaction-count", "Interaction count: 0", "Interaction count: 1"),
        "number-stepper": ("Increase value", "advanced-state", "Quantity: 2", "Quantity: 3"),
    }
    ex, = [ex for ex in batch if ex.id in targets]
    button, status, before, after = targets[ex.id]
    # Reuse just the Xcode project settings. Link the consumer module, without
    # running any gallery tests or importing a catalog view into the app.
    project = root / "Example"
    original = root / "packages/swift/Example"
    shutil.copytree(original / "SpanCatalog.xcodeproj", project / "SpanCatalog.xcodeproj")
    config = project / "SpanCatalog.xcodeproj/project.pbxproj"
    config.write_text(config.read_text().replace("productName = SpanUI;", "productName = SpanCopies;"))
    (project / "SpanCatalog").mkdir()
    (project / "SpanCatalog/SpanCatalogApp.swift").write_text(
        "import SwiftUI\nimport SpanCopies\n@main struct CopyApp: App {\n"
        f"    var body: some Scene {{ WindowGroup {{ Copies.show_{ex.symbol}() }} }}\n}}\n")
    tests = project / "SpanCatalogUITests"
    tests.mkdir()
    for source in (original / "SpanCatalogUITests").glob("*.swift"):
        (tests / source.name).write_text("// No gallery tests in the standalone app.\n")
    test = Path(__file__).with_name("InteractionTests.swift").read_text()
    (tests / "SpanCatalogUITests.swift").write_text(
        test.replace("ACTION", ex.symbol).replace("BUTTON", button).replace("STATUS", status)
            .replace("BEFORE", before).replace("AFTER", after))
    return ex


def check_results(report_json, batch):
    def cases(node):
        if node.get("nodeType") == "Test Case":
            yield node["name"].removesuffix("()"), node["result"]
        for child in node.get("children", []):
            yield from cases(child)
    results = [item for node in report_json["testNodes"] for item in cases(node)]
    expected = sorted(("test_" + ex.symbol, "Passed") for ex in batch)
    if sorted(results) != expected:
        raise ValueError(f"Missing, duplicate, skipped or failed SwiftUI cases: {results}")


def run(root, batch, device):
    bundle = root / "Layout.xcresult"
    subprocess.run(["xcodebuild", "-quiet", "-scheme", "SpanCopies",
                    "-destination", f"platform=iOS Simulator,id={device}",
                    "-derivedDataPath", str(root / "DerivedData"),
                    "-resultBundlePath", str(bundle), "-parallel-testing-enabled", "NO",
                    "CODE_SIGNING_ALLOWED=NO", "ONLY_ACTIVE_ARCH=YES", "test"],
                   cwd=root, check=True)
    results = subprocess.check_output(["xcrun", "xcresulttool", "get", "test-results",
                                       "tests", "--path", str(bundle)])
    check_results(json.loads(results), batch)
    report(batch, "ios-simulator-layout")
    interaction = prepare_interaction(root, batch)
    bundle = root / "Interaction.xcresult"
    subprocess.run(["xcodebuild", "-quiet", "-project", "SpanCatalog.xcodeproj",
                    "-scheme", "SpanCatalog", "-destination", f"platform=iOS Simulator,id={device}",
                    "-derivedDataPath", str(root / "DerivedData"),
                    "-resultBundlePath", str(bundle), "-parallel-testing-enabled", "NO",
                    "-only-testing:SpanCatalogUITests/CopyInteractionTests",
                    "CODE_SIGNING_ALLOWED=NO", "ONLY_ACTIVE_ARCH=YES", "test"],
                   cwd=root / "Example", check=True)
    results = subprocess.check_output(["xcrun", "xcresulttool", "get", "test-results",
                                       "tests", "--path", str(bundle)])
    check_results(json.loads(results), [interaction])
    print(f"UI-PASS swift {interaction.id} {interaction.digest}", flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--fetch", action="store_true")
    parser.add_argument("--device", help="Available iOS simulator UDID. Omit for source checks only.")
    args = parser.parse_args()
    groups = examples("swift")
    if args.fetch:
        fetch(groups)
    for revision, batch in groups.items():
        with tempfile.TemporaryDirectory(prefix="span-swift-") as tmp:
            path = Path(tmp) / "Consumer"
            prepare(path, batch)
            print(f"{len(batch)} isolated SwiftUI consumers at {revision}", flush=True)
            if args.device:
                run(path, batch, args.device)
