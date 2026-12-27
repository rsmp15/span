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

## Source-specific actual native recording gate

The 12 native iOS26 Glass families were independently verified exact
`be21082fcac0b236d76fd8718e3a8f8776a8e91d` run 52019258301 with actual iPhone
16 Pro iOS26.2 system glass and three actual native XCTest suites. This
recording harness changes no implementation source; the workflow checks
the exact source diff, reruns the actual native controls, and records
12 actual state transitions on the same native system renderer.
The standard free macOS runner outputs original simctl MOV, native state
assertions and real before/after screenshot hashes. A separate standard free
Ubuntu media job only inspects those original MOV PTS/decoded frames and
makes H264 MP4 presentations. No synthetic control movement, route-settle
effect, cadence witness, retime or frame interpolation is added. CFR may
repeat/drop original frames and a final actual frame hold is labeled only
when needed. Each public video row retains both verified implementation
and actual capture commit/run, original raw hashes and renderer identity.
This is a separate Glass-only capture, not an aggregate release.

### Bounded morph-only actual terminal capture correction

The completed native + Ubuntu source-specific run 52024403814 retained 12
genuine native state assertions and original raw videos, but independent
actual frame review found only 11 usable end-to-end recordings. The morphing
controls' real after screenshot visibly showed Expanded, while the original
raw and presentation video still ended Collapsed. Those original raw files
remain immutable diagnostic evidence; no replacement frame is inserted.
This bounded morph-only recapture retains the exact unchanged native source
and source test gate, allows actual native animation settling, and takes the
actual after screenshot while the original recorder is still active. Its
media job verifies the last real raw and last MP4 decoded frame against the
actual before/after changed ROI (previous failed morph rejects this gate).
The MP4 is a native H264 stream-copy VFR remux with the same actual decoded
frame count and exact original PTS, no re-encode, CFR, interpolation or
inserted/held frames. Any native MOV versus MP4 container tail padding
duration difference is recorded separately. The other 11 genuine capture
rows retain their original source-specific capture identity.
