# SpanKit

One design system. Multiple native frameworks.

SpanKit is an independent cross-platform UI component project providing
framework-specific code and consistent semantic styling. Each component is
intended to have individually inspectable examples and device checks.

| Implementation | Status |
| --- | --- |
| [Flutter](packages/flutter) | First implementation with component gallery and tests; CI pending |
| [React Native](packages/react-native) | Next implementation; pending integration |
| [Kotlin / Jetpack Compose](packages/kotlin) | Planned |

The component catalog lives in `catalog/components.json`.
GitHub Actions runs Flutter analysis, widget tests, and Android/iOS simulator
integration tests. Device results are reported by Actions; a green build
does not itself establish pixel-perfect visual parity.

The project uses the Apache License 2.0; see [LICENSE](LICENSE) and [NOTICE](NOTICE).
