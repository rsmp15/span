# SpanUI for SwiftUI

Native SwiftUI adaptation of the Span component catalog for iOS 16+ (and a
macOS 13+ package-test target). No React Native runtime is required.
The upstream design and semantic tokens reference HeroUI Native v1.1.2,
commit `13a45304e1996711ab0dc15f700d24d2027a5b6a`.
This is an independent adaptation, not an official HeroUI package; see the
root LICENSE and NOTICE. The original upstream Apache 2.0 attribution is retained.

## Installation
In Xcode, add the local package at `packages/swift` or link the Swift package
product `SpanUI`. Use `import SpanUI`.

```swift
import SwiftUI
import SpanUI

struct ExampleView: View {
    @State private var enabled = true
    var body: some View {
        VStack {
            SpanButton("Continue") { print("Pressed") }
            SpanSwitch("Notifications", value: $enabled)
        }
    }
}
```

## Native catalog
Open `Example/SpanCatalog.xcodeproj`, choose the shared SpanCatalog scheme
and an available iPhone simulator, and Run. Alternatively use `SpanCatalog()`
in a host app. Each of the 44 stable IDs from the root catalog has an individual
screen. Device-level screenshots and real interaction tests are collected by
the native iOS GitHub Actions workflow.

```sh
swift test --package-path packages/swift
xcodebuild test -project packages/swift/Example/SpanCatalog.xcodeproj \
  -scheme SpanCatalog -destination 'platform=iOS Simulator,name=iPhone 16' \
  CODE_SIGNING_ALLOWED=NO
```

## Coverage and limitations
The package covers all 44 named component families in the catalog, with reusable
native abstractions and interactive examples. This is a first implementation,
not a line-by-line React Native API clone: compound slots become SwiftUI view
builders, menu and popover behavior are delegated to native presentation,
system fonts and system progress/slider/toggle controls can diverge visually,
glass uses the system material, the portal is scoped to a view rather than the
application-global overlay system, and ripple, animation, soft-color OKLab
blending, and accessibility details are not yet pixel-identical upstream.
The iOS simulator UI test opens all 44 screens and tests specific control
interactions; package tests exercise shared sizes, typography, catalog ids,
selection transitions, and OTP sanitization. Coverage does not establish
full variant-by-variant parity, device hardware compatibility or App Store
release readiness. No local macOS/Xcode runner was available at implementation
time; consult the GitHub Actions build result and test evidence.

An unsigned simulator artifact is for the simulator only, not an installable
iPhone IPA.

## beUI-inspired motion catalog (expansion)

This branch preserves the original 44 HeroUI-inspired families and introduces 62 distinct `motion-*` families using SwiftUI and native gesture/state mechanisms. The public upstream is [beUI Native](https://github.com/starc007/beui-native/tree/2398ef944a08417486b57e2882cb7d887a8b1c3e) at commit `2398ef944a08417486b57e2882cb7d887a8b1c3e`, MIT © 2026 beUI and Saurabh. The exact MIT notice is in [LICENSE-beui-MIT.txt](LICENSE-beui-MIT.txt); the original Span Apache license and attribution remain unchanged.

```swift
import SwiftUI
import SpanUI

struct CartSnippet: View {
    @State private var quantity = 0
    var body: some View {
        SpanMotionAddToCart(quantity: $quantity)
    }
}
```

Open the existing SpanCatalog Xcode example and search `motion-` to see the independent examples. The design uses shared physical spring constants from upstream `src/styles/motion.ts` (press, swap, layout and glide); the catalog contains native controls, drag/press behaviors, stateful transitions, Canvas drawings and SF Symbols. Reduce Motion is respected by the moving SwiftUI effects where explicitly implemented. No React Native runtime, private Pro code or assets are used. Approval examples only update local UI state and do not execute tools.

**Scope:** these are native adaptations of all public upstream families, not a line-by-line React Native or visual-pixel-identical port. In particular, the native wheel/sheet/menu controls, static symbol-based action icons, sampled/illustrative image and voice surfaces, 17 upstream-named loader styles recreated with native Canvas and text patterns, and chart curves and animation details are approximations. The full upstream prop matrix, accessibility and reduced-motion behavior, per-variant timings, and pixel-by-pixel motion parity still need independent comparison. UI catalog tests open all 106 pages with real iPhone simulator screenshots and check representative actions, not every interaction of every component. No physical-device claim is made.
