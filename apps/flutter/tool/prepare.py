#!/usr/bin/env python3
"""Build the gallery from existing, source-backed Span demos/snippets."""
import json
import re
from pathlib import Path
app = Path(__file__).resolve().parents[1]
root = app.parents[1]
source = root / "packages/flutter/example/lib"
assets = app / "assets"
generated = app / "lib/generated"
assets.mkdir(exist_ok=True)
generated.mkdir(exist_ok=True)
snips = json.loads((root / "packages/docs-web/src/snippets.json").read_text(encoding="utf8"))
(assets / "snippets.json").write_text(json.dumps(snips), encoding="utf8")
# Copy the actual existing Dart demos, not manually duplicated examples.
# Only section-based demo helpers can be split into true usage variants.
variant_names = {}
for group in ["actions", "fields", "controls", "containers", "overlays"]:
    name = group + "_demo.dart"
    code = (source / name).read_text(encoding="utf8")
    if group in ["actions", "fields"]:
        a = code.index("Widget _section(")
        arrow = code.index("=>", a) + 2
        end = code.index(";", arrow)
        code = code[:arrow] + " SpanVariantGate(title: title, child: " + code[arrow:end].strip() + ")" + code[end:]
        code = "import '../variant_gate.dart';\n" + code
        supported = set(re.findall(r"'([a-z0-9-]+)'\s*:\s*\([^\n]+", code))
        for slug in supported:
            dart = snips.get(slug, {}).get("flutter", {}).get("code", "")
            labels = list(dict.fromkeys(re.findall(r"_section\s*\(\s*(?:context\s*,\s*)?'([^']+)'", dart)))
            if labels:
                variant_names[slug] = labels
    (generated / name).write_text(code, encoding="utf8")
(assets / "variants.json").write_text(json.dumps(variant_names), encoding="utf8")
recordings = assets / "recordings.json"
if not recordings.exists():
    recordings.write_text("{}\n", encoding="utf8")
