# Span — Kotlin / Jetpack Compose

Independent Android-native design system built with Compose Foundation and
Material 3. No React Native runtime or Java implementation is bundled.
`:span` is the source library; `:catalog` is the interactive Android gallery
with **133** individually navigable families: 44 core, 62 motion, 12 glass,
and 15 advanced components.

## Requirements and local source usage

- JDK 17, Gradle 8.9, Android Gradle Plugin 8.7.3
- Kotlin 2.0.21, Compose BOM 2024.12.01
- Android min SDK 24, compile/target SDK 35

The package is currently available as source, not as a published Maven
artifact. In a compatible Gradle multi-module Android project, include the
`:span` module from this directory and depend on it with
`implementation(project(":span"))`. Enable Compose in the host application.

```kotlin
import androidx.compose.runtime.*
import dev.span.ui.*
import dev.span.ui.motion.*

@Composable
fun Example() {
    SpanTheme {
        var checked by remember { mutableStateOf(false) }
        SpanCheckbox(checked, { checked = it })
    }
}

@Composable
fun MotionExample() {
    MotionTheme {
        var saved by remember { mutableStateOf(false) }
        MotionBookmarkButton(saved, { saved = it })
    }
}
```

The UI APIs preserve native Compose modifiers and accessibility semantics.
Core controls accept controlled state; motion controls expose native callbacks
rather than replaying animations. The typed gesture APIs support rendered
deck card content, swipe actions, measured sortable items, and undo.
For native modal content use `SpanDialogSurface(open, onDismiss)`; for a
controlled toast stack use `rememberSpanToastState()` with
`SpanToastLayer(state)` or `SpanToastHost(state)`. Ordinary toast duration is
4 seconds; pass `durationMillis = null` for a persistent notification.
The legacy string gesture adapters and SnackbarHostState toast adapter remain.

## Build and actual Android checks

From this directory, with Android SDK installed:

```sh
gradle :span:testDebugUnitTest :span:assembleDebug :catalog:assembleDebug
gradle :span:connectedDebugAndroidTest :catalog:connectedDebugAndroidTest
```

The connected checks need an available emulator or Android device.
The repository's Kotlin CI builds the library and gallery, runs real native
Compose interaction tests on API 35, visits the 133 catalog entry points, and
uploads a debug APK and genuine emulator screenshots on success. Native
capture workflows in the corresponding development revisions record real
Android interactions, original variable presentation timestamps, and actual
before/after UI states. Sparse emulator captures do not certify animation
timing or visual equivalence.

## Glass and reference scope

Glass controls use real Android RenderEffect backdrop blur on API 31+ and
an AGSL RuntimeShader refraction path on API 33+; API 24–30 uses a transparent
tinted fallback without optical blur. These are Android-native optics, not
Apple's proprietary Liquid Glass implementation.

Semantic design and motion specifications are adapted from Apache-2.0
HeroUI Native v1.1.2 (exact source commit
`13a45304e1996711ab0dc15f700d24d2027a5b6a`) and public MIT beUI Native
(exact source commit `2398ef944a08417486b57e2882cb7d887a8b1c3e`).
See the repository-root LICENSE and NOTICE, plus this package's
LICENSE.beui-MIT, for attribution. This is an
independent Compose translation; upstream React Native compound APIs and
every reference variant are not embedded. Native platform measurement,
window/gesture behavior and spring solvers differ. Do not claim measured
frame-by-frame parity without genuine reference comparisons.
