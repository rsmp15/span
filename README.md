# Span

Span provides native UI examples for Flutter, SwiftUI and Kotlin Compose. Its [public documentation](https://span-ui-gallery.ritesh-shash-9553.chatgpt.site) uses the licensed HeroUI React and Next.js documentation code. The interactive web previews run React.

This [catalog](catalog/components.json) contains **133 component families** and **399 source examples** across 44 core, 62 motion, 12 Glass and 15 Advanced families. Changes on this branch reach the website through a separate release.

## Use an example

1. Open a component and select Flutter, SwiftUI or Kotlin. Under **Usage**, expand **Install this example**. The same steps are in the Markdown document and the `span_get_component` MCP result.
2. Check out the exact package revision shown there. The SDK folders in the docs checkout represent an earlier catalog. The examples use [19 pinned package revisions](tools/sdk-copy/README.md). Keep a sibling checkout per revision.
3. Copy the complete source block to the named file and use its launcher in an existing app. Examples share entry-point names. To combine them, rename each declaration and its call sites.

| SDK | Dependencies | Files and entry points |
| --- | --- | --- |
| Flutter | Add `span` as a path dependency to `packages/flutter`. Import `package:span/span.dart`. | `lib/span_example.dart` provides `example(context)` or `Example()`. Use the accompanying `lib/main.dart`. |
| SwiftUI | Add `packages/swift` as a local Swift package in Xcode. Link and import `SpanUI`. | Add `SpanExample.swift` and `ContentView.swift` to the same app target. Use `ExampleView()` or `Example()`. |
| Kotlin Compose | Include `packages/kotlin/span` as `:span` and merge the documented Compose and Activity dependencies. | Paste `SpanExample.kt` and `MainActivity.kt` below matching package declarations. Call `Example()` in `setContent`. |

The Flutter attachment example needs `file_selector`. The Glass examples initialize FluidGlass before Flutter’s `runApp`. To reproduce the Android Glass emulator checks, use `flutter run --no-enable-impeller` after saving both Dart files. Flutter 3.47.0 reports this [debug opt-out](https://docs.flutter.dev/perf/impeller#android) as deprecated. Keep production manifests unchanged.

## Standalone SDK checks

The [test harness](tools/sdk-copy/README.md) reads the [exact clipboard text](packages/docs-web/src/snippets.json). It checks the pinned source, compiles or analyzes each copy with its launcher and measures the rendered content on a simulator or emulator.

| Platform | Evidence | Scope |
| --- | --- | --- |
| Flutter | [Android API 35/36](https://github.com/rsmp15/span/actions/runs/52076846033/job/161108628539) and [iOS 26.2](https://github.com/rsmp15/span/actions/runs/52076846033/job/161146117298) | 133 files per platform, strict analysis, layouts and 91 targeted interaction cases |
| SwiftUI | [iOS 26.2](https://github.com/rsmp15/span/actions/runs/52106775040/job/161120322496) | 133 separate modules and layouts, four UI interactions |
| Kotlin Compose | [Android API 35](https://github.com/rsmp15/span/actions/runs/52076846033/job/161108629771) | 133 layouts in 11 consumer apps, 30 interaction cases |

The [additional API 36 check](https://github.com/rsmp15/span/actions/runs/52076846033/job/161024193570) runs all 12 Flutter Glass controls with the same debug opt-out. In the [default-renderer Switch diagnostic](https://github.com/rsmp15/span/actions/runs/52114951438/job/161146291870), Android exposed a Vulkan device, Flutter selected OpenGLES and the emulator exited before the test finished. The default path remains unverified.

The [Next.js checks](.github/workflows/span-copy-docs.yml) compare each of the 399 browser clipboard results to the SDK input. They also exercise installation steps, Markdown files, offline MCP and the existing typography and phone frame behavior.

These checks cover the named configurations. Physical devices, production builds, visual parity and other interactions need separate validation. Native recordings retain their original provenance.

## License and provenance

Apache License 2.0 with MIT-licensed applicable adaptations. Original licenses and attribution are preserved in [LICENSE](LICENSE) and [NOTICE](NOTICE). Span is independent, not affiliated with or endorsed by the upstream projects.
