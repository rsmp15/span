# Span: Kotlin / Jetpack Compose
Independent Android-native design system using Compose Foundation and Material 3.
No React Native runtime or Java implementation is required. The library is
`:span`; `:catalog` is the Android application with individually navigable,
interactive examples for the 44 component families in Span's catalog.

## Build and test
Use JDK 17, Android SDK 35 and Gradle 8.9 (the GitHub workflow installs
a version-pinned Gradle distribution via setup-gradle). From this directory:
```sh
gradle :span:testDebugUnitTest :span:assembleDebug :catalog:assembleDebug
gradle :span:connectedDebugAndroidTest :catalog:connectedDebugAndroidTest
```
The second command needs an available Android emulator or device.
`kotlin-ci.yml` compiles the library, exercises interactions, opens all 44
catalog examples on API 35, and uploads the debug APK on success.

## Use
```kotlin
SpanTheme {
    var checked by remember { mutableStateOf(false) }
    SpanCheckbox(checked, { checked = it })
}
```
The components accept Compose modifiers, expose native semantics, and use
semantic colors adapted from HeroUI Native v1.1.2 (commit 13a45304).
Original upstream components and their compound APIs are not embedded.
See LICENSE and NOTICE.

Status: all 44 family entry points and examples implemented; compile and Android
runtime verification pending CI. Match is adaptation, not pixel-perfect parity:
Material sliders and native overlay presentation/animation differ from the
reference; glass uses a translucent fallback rather than native optical blur.
Custom compound slots and every RN example variation are not ported.
