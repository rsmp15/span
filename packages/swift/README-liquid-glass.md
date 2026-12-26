# Span native Liquid Glass pack (SwiftUI)

Shared component IDs:

`glass-button`, `glass-toolbar`, `glass-tab-bar`, `glass-navigation-bar`,
`glass-morphing-controls`, `glass-sheet`, `glass-search-bar`,
`glass-segmented-control`, `glass-slider`, `glass-switch`, `glass-menu`, `glass-card`.

The existing `glass-view` remains the older independent Material component.
This pack adopts Apple's **public** SwiftUI APIs instead of attempting to clone
the native material:

- `glassEffect(_:in:)` regular/clear, tint and interactive effects.
- `GlassEffectContainer` and `glassEffectID(_:in:)` for actual morphing.
- Native `.glass` and `.glassProminent` buttons.
- System `NavigationStack`, toolbar items, `TabView` (with optional
  `.tabBarMinimizeBehavior(.onScrollDown)` on supported iPhones), partial-height
  sheets, `.searchable`, segmented Picker, Slider, Toggle and Menu.
- A custom rounded card uses a native glass effect over real underlying color.

Public glass surface rendering requires both a modern SDK (Swift compiler
6.2+) and iOS/macOS 26 or later. The runtime label says **Native system Liquid
Glass** only on those supported SDK/runtime combinations. On older versions
it says **Standard controls and Material fallback** instead; the latter is not
a Liquid Glass shader. The same native control behavior remains available.
The native effect follows platform accessibility settings.

Reference:
[Applying Liquid Glass to custom views](https://developer.apple.com/documentation/swiftui/applying-liquid-glass-to-custom-views)
and [Adopting Liquid Glass](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass).

The shared IDs are intentionally separate from the 106 existing HeroUI/beUI
families. Native iOS 26+/SDK CI and actual simulator screenshots/interaction
assertions are required before publishing this pack as verified. Newer iOS
versions and physical-device behavior are not assumed from source alone.

**Embedding in an existing native navigation hierarchy:** Pass
`usesExistingNavigationStack: true` to `SpanGlassNavigationBar` or
`SpanGlassSearchBar` when the surrounding application already owns its
NavigationStack. This mounts the real system toolbar/navigation/search
on that stack; the default standalone initializer continues to create
one native stack. Avoid competing nested stacks in an active route.
The catalog uses this mode to preserve real back navigation and search
focus across all pages.
