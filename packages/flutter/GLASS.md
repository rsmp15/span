# Span Liquid Glass (Flutter)

Twelve separately usable controls: button, toolbar, tab bar, navigation bar,
morphing controls, sheet, search bar, segmented control, slider, switch, menu,
and card. Existing glass-view remains unchanged.

These implementations use Flutter's native input, accessibility and route
semantics, with the pinned Apache-2.0 FluidGlass 0.6.1 dependency for real
backdrop refraction and interactive glass effects unavailable in stock Flutter.
No Apple artwork or native Apple APIs are reused. FluidGlass uses Impeller when
available and automatically falls back to a composited Gaussian blur on devices
where runtime shader effects are unavailable or too expensive.

Use `SpanGlassStage(background: ..., builder: (context, backdrop) => ...)`
when sampled optical refraction is required. Pass the backdrop handle to the
component. The stage owns its source separately from its foreground. Modal
routes can instead use the compositor default with live blur; that default is
not a refractive lens. `GlassQuality.plain` explicitly enables the fallback.

New family gallery: `packages/flutter/example/lib/glass_demo.dart`. Actual
Android captures are independently produced with ADB screenshots and screen
recording. Captures report the selected renderer tier. Neither compilation nor
fallback recording proves pixel-identical Apple Liquid Glass optics.

Flutter >=3.47.0 / Dart 3.13.0. Package source and exact release license notices
are retained as separate files. Dependency resolutions also include upstream
Cupertino and Material Flutter SDK support packages via FluidGlass.

## Theme, accessibility, and renderer tiers

Use the enclosing stock Flutter Material brightness by default, or supply an
explicit `LiquidGlassColors` to `SpanGlassStage(colors: ...)`. Pass the same
explicit `quality` to `showSpanGlassSheet` when a modal must retain the
user's reduced-effects choice. The reference gallery also honors high contrast
and exposes its actual quality tier, rather than relabeling a fallback as optics.
The search field has an explicit semantic label and a real SDK text editor/IME.

Native evidence is renderer-specific: the original exact Android source
7325d052d5aacc8fddd6694e2569d80f95f0abf5 produced all twelve plain-mode
state transitions (native recordings for seven and actual before/after native
still interactions for five). The latter explicit FlutterActivity Impeller
opt-out run 52015358923 is not an optical result. Actual optical evidence and
platform support are tracked separately, with no claim of Apple API or
frame-identical cross-framework behavior.
