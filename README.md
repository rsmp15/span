# Span

One developer platform. Native UI code for Flutter, SwiftUI and Kotlin Compose.

[Open the public documentation and component catalog](https://span-ui-gallery.ritesh-shash-9553.chatgpt.site). The website uses the open-source HeroUI React/Next.js documentation source with Span branding. Its React preview is a web reference, not native rendering.

| Implementation | Source | Verified scope |
| --- | --- | --- |
| Flutter | [packages/flutter](packages/flutter) | 44 rendering/scroll checks each on Android and iOS; widget and analysis checks |
| SwiftUI | [packages/swift](packages/swift) | 44 native iPhone simulator screens, unit and UI tests |
| Kotlin / Jetpack Compose | [packages/kotlin](packages/kotlin) | Android 15 emulator, 44-page catalog navigation and interaction tests |
| Documentation website | [packages/docs-web](packages/docs-web) | Next.js static build, 132 source-backed native examples and browser interactions |

## Use in a real app

The libraries currently ship as source packages in this repository. Registry publication and a component installer CLI are not yet released.

- **Flutter**: add the `packages/flutter` path dependency (or a Git dependency using this repository and that subdirectory) and import `package:span/span.dart`. 
- **SwiftUI**: add the local `packages/swift` Swift Package to the Xcode project, then import `SpanUI`.
- **Kotlin**: include the local `packages/kotlin/span` Gradle library module; import `dev.span.ui.*`.

The [component catalog](catalog/components.json) records exact CI revisions and test scope. Verified rendering, navigation and targeted interaction do not establish pixel-perfect motion parity. 
The additional publicly licensed beUI Native motion families are under development in separate branches.

## License and provenance

Apache License 2.0. Original license and attribution are preserved in [LICENSE](LICENSE) and [NOTICE](NOTICE). Span is independent, not affiliated with or endorsed by the upstream projects.
