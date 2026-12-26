# Span Expo showcase host
Built from the actual Apache-2.0 HeroUI Native OSS example at 13a45304e1996711ab0dc15f700d24d2027a5b6a, with its Home, Themes, Showcase, component routes, navigation, source variants, settings, and original React Native behaviors retained. The build's deterministic source assembly only changes Span identity, removes upstream OTA/store checks and remote artwork, and adds source-backed Flutter/Kotlin/Swift tabs. The live Flutter engine and Jetpack Compose surfaces run their original family examples; SwiftUI is represented by real iOS recording or source only. No EAS, Play Store publish, remote account, or PC builds. Family-level native visual/behavior parity is not claimed.

Run the branch Android showcase cloud workflow. It produces a standalone debug-signed release APK plus exact assembled source and device evidence. Original upstream Apache and Span motion MIT notices are retained.

## Focused native usage coverage

The shared reference inventory is pinned in `catalog/showcase-reference.json`. The host routes ten distinct reference usages to dedicated Flutter and Compose native implementations: button sizes, styles, disabled state, width/alignment, with-icons and icon-only; checkbox basic usage and states; switch default and states. Other variants intentionally retain their family preview and the original RN reference. The label "focused example" denotes a dedicated implementation, not a frame-perfect parity guarantee. The native emulator job exercises actual controls and verifies state or counter changes instead of accepting a rendered screen alone.

The Android workflow additionally exports `Span-Showcase-arm64.apk` for supported 64-bit ARM phones. It is a separate build from the emulator-tested universal APK; CI verifies arm64-only native libraries, not physical ARM64 execution.

## Dynamic catalog integrity

The host build no longer assumes a fixed family count: it requires one Flutter, Kotlin, and Swift source snippet per documented family and retains all original reference routes. A Flutter test exports the actual `componentDemos` registry used by the embedded build; the Android native bridge reports the actual compiled Compose registry at runtime. A language is labelled **Live native** only when its registry contains that ID. An implementation not registered in the current native package is explicitly shown as unavailable, with source still accessible. The device run exports the compiled Kotlin registry as evidence. Coverage counts describe registered native families, not complete screenshot, behavior, frame or 197-variant parity. The main-branch workflow runs this same gate on integration.
