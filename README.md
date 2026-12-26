# Span

One developer platform. Native UI code for Flutter, SwiftUI and Kotlin Compose.

[Open the public documentation and component catalog](https://span-ui-gallery.ritesh-shash-9553.chatgpt.site). The website uses the open-source HeroUI React/Next.js documentation source with Span branding. Its React preview is a web reference, not native rendering.

| Implementation | Source | Verified scope |
| --- | --- | --- |
| Flutter | [packages/flutter](packages/flutter) | 106 catalog entries + 62 motion activations each on Android and iOS; 105 widget tests and analysis |
| SwiftUI | [packages/swift](packages/swift) | 106 native iPhone simulator screens and screenshots; 5 package tests, 4 UI tests |
| Kotlin / Jetpack Compose | [packages/kotlin](packages/kotlin) | Android 15 emulator, 106-page catalog navigation, 5 library and 3 catalog tests |
| Documentation website | [packages/docs-web](packages/docs-web) | Next.js static build, 318 source-backed native examples, 212 actual web preview images and browser interactions |

## Use in a real app

The libraries currently ship as source packages in this repository. Registry publication and a component installer CLI are not yet released.

- **Flutter**: add the `packages/flutter` path dependency (or a Git dependency using this repository and that subdirectory) and import `package:span/span.dart`. 
- **SwiftUI**: add the local `packages/swift` Swift Package to the Xcode project, then import `SpanUI`.
- **Kotlin**: include the local `packages/kotlin/span` Gradle library module; import `dev.span.ui.*`.

The [component catalog](catalog/components.json) records exact CI revisions and test scope. Verified rendering, navigation and targeted interaction do not establish pixel-perfect motion parity. 
The catalog contains 44 core families based on HeroUI Native and 62 distinct public beUI Native motion families. All three native platforms implement the 106-family catalog. Individual API variants, native motion fidelity and standalone snippet integration are not yet exhaustively verified.

## License and provenance

Apache License 2.0 with MIT-licensed applicable adaptations. Original licenses and attribution are preserved in [LICENSE](LICENSE) and [NOTICE](NOTICE). Span is independent, not affiliated with or endorsed by the upstream projects.
