// Used by the React detail page and by the Markdown / offline MCP exporter.
// The snippet's source pin may predate both the docs and the latest catalog.
const repo = "https://github.com/rsmp15/span";
const step = (label, language, code) => ({label, language, code});

export function exampleSetup(framework, id, {source, code}) {
  const sdk = framework === "swiftui" ? "swift" : framework;
  const pin = source.split("/blob/")[1]?.split("/")[0];
  if (!/^[a-f0-9]{40}$/.test(pin ?? "") || !source.startsWith(repo + "/blob/" + pin + "/packages/" + sdk + "/")) {
    throw Error("Invalid Span package revision for " + id + "/" + framework);
  }
  const path = "packages/" + sdk;
  const folder = "../span-" + pin.slice(0, 12);
  const packageSource = repo + "/tree/" + pin + "/" + path;
  const steps = [step("From your app root, once per revision", "bash", [
    "git init " + folder,
    "git -C " + folder + " fetch --depth=1 " + repo + ".git " + pin,
    "git -C " + folder + " checkout --detach " + pin,
  ].join("\n"))];
  const base = {revision: pin, packageSource, steps};
  const requireText = pattern => {
    if (!pattern.test(code)) throw Error("Unexpected source entry for " + id + "/" + framework);
  };

  if (framework === "flutter") {
    requireText(/^import 'package:span\/span\.dart';$/m);
    const core = /^Widget example\(BuildContext context\)/m.test(code);
    if (!core) requireText(/^class Example extends (StatefulWidget|StatelessWidget)/m);
    const entryPoint = core ? "example(context)" : "Example()";
    const picker = code.includes("package:file_selector/file_selector.dart");
    const glass = code.includes("GlassQuality.plain");
    const dependency = [
      "dependencies:",
      "  flutter:",
      "    sdk: flutter",
      "  span:",
      "    path: " + folder + "/packages/flutter",
      ...(picker ? ["  file_selector: 1.1.0"] : []),
    ];
    steps.push(step("Merge into pubspec.yaml", "yaml", dependency.join("\n")));
    steps.push(step("Resolve the app dependencies", "bash", "flutter pub get"));
    if (glass) {
      steps.push(step("Android emulator only, after saving both Dart files", "bash",
        "flutter run --no-enable-impeller"));
    }
    steps.push(step("lib/main.dart", "dart", [
      "import 'package:flutter/material.dart';",
      "import 'package:span/span.dart';",
      "import 'span_example.dart';",
      "",
      ...(glass ? [
        "Future<void> main() async {",
        "  WidgetsFlutterBinding.ensureInitialized();",
        "  await initializeSpanGlass();",
      ] : ["void main() {"]),
      "  runApp(MaterialApp(",
      "    theme: spanTheme(),",
      "    home: Scaffold(",
      "      body: SafeArea(",
      "        child: SingleChildScrollView(",
      "          padding: const EdgeInsets.all(16),",
      "          child: " + (core ? "Builder(builder: example)" : "Example()") + ",",
      "        ),",
      "      ),",
      "    ),",
      "  ));",
      "}",
    ].join("\n")));
    return {...base, entryPoint, fileName: "lib/span_example.dart",
      requirements: "Flutter 3.47.0 and Dart 3.13. Keep uses-material-design enabled in your Flutter app.",
      instruction: "Paste one complete example into lib/span_example.dart. Its imports are included. The app below places the example inside a MaterialApp and Scaffold.",
      note: picker ? "The app needs file_selector 1.1.0 for the system picker. The app owns the file handles."
        : glass ? "Initialize FluidGlass 0.6.1 before runApp as shown. This example starts with the translucent fallback. Use the Skia debug command on Android emulators because the Glass switch could disconnect an emulator with Impeller OpenGLES. On iOS use the normal launch command."
        : code.includes("ValueChanged<String>? onChanged") ? "To read changes in your app, pass an onChanged callback to Example. The widget already displays its status."
        : ""};
  }

  if (framework === "swiftui") {
    requireText(/^import SwiftUI$/m);
    requireText(/^import SpanUI$/m);
    const match = code.match(/^struct (ExampleView|Example): View \{/m);
    if (!match) throw Error("Missing SwiftUI view for " + id);
    const entryPoint = match[1] + "()";
    const glass = code.includes("SpanGlassRuntime.");
    steps.push(step("ContentView.swift", "swift", [
      "import SwiftUI",
      "import SpanUI",
      "",
      "struct ContentView: View {",
      "    var body: some View {",
      "        " + entryPoint,
      "    }",
      "}",
    ].join("\n")));
    return {...base, entryPoint, fileName: "SpanExample.swift",
      requirements: "Xcode with Swift tools 5.9 or later and an iOS 16+ app target.",
      instruction: "After checkout, use File → Add Package Dependencies → Add Local in Xcode. Select " + folder + "/packages/swift and link the SpanUI product to your app target. Add SpanExample.swift to that same target. Paste one complete example there.",
      note: glass ? "This example supplies its own NavigationStack. Use Xcode 26.2 and iOS 26.2 for the tested system Glass path. Older systems use the package fallback."
        : "Use one example with this view name per target. Rename the view and its call site to keep several examples together."};
  }

  if (framework !== "kotlin") throw Error("Unknown Span framework " + framework);
  requireText(/^import dev\.span\.ui\./m);
  requireText(/@Composable\s+fun Example\(\)/);
  steps.push(step("settings.gradle.kts", "kotlin", [
    'include(":span")',
    'project(":span").projectDir = file("' + folder + '/packages/kotlin/span")',
  ].join("\n")));
  steps.push(step("Merge into the root build.gradle.kts", "kotlin", [
    "plugins {",
    '    id("com.android.application") version "8.7.3" apply false',
    '    id("com.android.library") version "8.7.3" apply false',
    '    id("org.jetbrains.kotlin.android") version "2.0.21" apply false',
    '    id("org.jetbrains.kotlin.plugin.compose") version "2.0.21" apply false',
    "}",
  ].join("\n")));
  steps.push(step("Merge into app/build.gradle.kts", "kotlin", [
    "plugins {",
    '    id("com.android.application")',
    '    id("org.jetbrains.kotlin.android")',
    '    id("org.jetbrains.kotlin.plugin.compose")',
    "}",
    "android {",
    "    compileSdk = 35",
    "    defaultConfig { minSdk = 24 }",
    "    compileOptions {",
    "        sourceCompatibility = JavaVersion.VERSION_17",
    "        targetCompatibility = JavaVersion.VERSION_17",
    "    }",
    '    kotlinOptions { jvmTarget = "17" }',
    "    buildFeatures { compose = true }",
    "}",
    "dependencies {",
    '    implementation(project(":span"))',
    '    implementation("androidx.activity:activity-compose:1.10.0")',
    '    implementation(platform("androidx.compose:compose-bom:2024.12.01"))',
    "}",
  ].join("\n")));
  steps.push(step("MainActivity.kt below your package declaration", "kotlin", [
    "import android.os.Bundle",
    "import androidx.activity.ComponentActivity",
    "import androidx.activity.compose.setContent",
    "import androidx.compose.foundation.layout.Box",
    "import androidx.compose.foundation.layout.safeDrawingPadding",
    "import androidx.compose.ui.Modifier",
    "",
    "class MainActivity : ComponentActivity() {",
    "    override fun onCreate(savedInstanceState: Bundle?) {",
    "        super.onCreate(savedInstanceState)",
    "        setContent { Box(Modifier.safeDrawingPadding()) { Example() } }",
    "    }",
    "}",
  ].join("\n")));
  return {...base, entryPoint: "Example()", fileName: "SpanExample.kt",
    requirements: "Use a Compose app with JDK 17, Gradle 8.9, Android SDK 35 and minSdk 24+. Enable Google and Maven Central repositories.",
    instruction: "Keep your existing app ID and namespace. Merge the Gradle entries without duplicating plugins, then sync. Create SpanExample.kt in the same package as MainActivity and paste the full copy below its package line.",
    note: id === "chat-attachment" ? "The activity-compose dependency supplies the launcher for the native document picker."
      : "Use one Example function per package or give each copy a distinct function name."};
}
