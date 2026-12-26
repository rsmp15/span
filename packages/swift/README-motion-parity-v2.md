# SwiftUI source-motion reference v2

Native SwiftUI components now use source-backed geometry and independent
animations from the Apache-2.0 HeroUI Native pin
`13a45304e1996711ab0dc15f700d24d2027a5b6a`, and Reanimated 4.7.1:

- Button/PressableFeedback: width-adjusted scale target
  `1 - (1 - .985) * 300 / width`, 300 ms out(ease) scale and 200 ms
  quadratic-in-out highlight. Button-specific hover colors are derived
  from the source OKLab theme tokens. Button text stays above the highlight.
  The generic scale-ripple feedback currently still uses highlight rather
  than the reference dual-layer touch-origin ripple.
- Switch: actual 48×24 native toggle with 28×20 thumb, 2 pt logical inset,
  150 ms press scale .96, CSS cubic(.25,.1,.25,1) 175 ms color, and native
  D120/K1600/M2 spring for thumb travel. Accessibility is represented by
  SwiftUI Toggle, and RTL mirrors logical travel.
- Slider: 20 pt track, 28×20 thumb (24×16 actual inner knob), effective
  travel track width minus 28. Real drag gestures, stepping, tap-to-location,
  RTL, accessible Slider semantics and .9 knob scale with D15/K200/M.5 spring.
- Tabs: actual measured unequal-width native triggers (12 horizontal/6
  vertical padding, 4 gap, 3 outer padding). The active background indicator
  animates geometry by D120/K1200/M4 source spring, preserving the tab labels.
- Select: actual native SwiftUI popover and controlled open state, trigger
  16 pt indicator rotating 0 to -180 with D140/K1000/M4. Native popover chrome
  and older compact-iOS adaptive sheet may differ from the RN portal.

The v2 fixture implements the same five live controls and state labels
as `motion-parity/reference/MotionReferenceV2.tsx` at
`12f3f476abc95cd8f2467559f31f5d0931a4bc69`. Dedicated GitHub Actions
workflow uses native XCTest to assert nine genuine transitions and
`simctl` to retain original raw MOV, before/after screenshot hashes, actual
PTS, native target and track bounds and observed state. The requested drag
duration is 400 ms via XCTest velocity, with a 50 ms initial press; actual
timing must be read from footage. No held/retimed/generated frames.

Source CSS paths are `src/styles/components/{button,switch,slider,tabs,select}.css`
and their `src/components/<family>/<family>.animation.ts`/constants;
theme token and hover mixes are from `src/styles/variables.css` and
`src/styles/theme.css`. Preserve LICENSE/NOTICE.

These changes are implementation evidence until the exact CI and actual
same-platform RN frame comparisons pass. Native font rendering, color
interpolation, layout spring integration, button ripple, select popover
chrome, and subvariant coverage must be measured separately. No claim of
pixel-perfect parity.

The real raw v2 run 52004222734 exposed a visual defect despite its correct
logical action count: the native button highlight and pressed scale remained
visible after release. This targeted source update explicitly uses the current
native ButtonStyle state when the presentation timeline is paused, and verifies
actual screenshot RGB and released accessibility width plus a sampled original
pressed frame. The prior footage remains genuine diagnostic evidence, not
proof of correct visual release or upstream frame parity.
