# SwiftUI native motion parity pilot

The baseline is the actual Apache-2.0 HeroUI Native implementation at
`heroui-inc/heroui-native@13a45304e1996711ab0dc15f700d24d2027a5b6a`, not a
rendered website approximation. The source pin uses Reanimated 4.7.1. Retain
the repository LICENSE and NOTICE for upstream attribution.

## Implemented corrections

- Accordion: default transparent row, optional continuous 24pt surface group,
  horizontal padding 12pt/20pt respectively, vertical padding 16pt,
  content bottom padding 16pt, one-device-pixel separator, 16pt chevron
  turning 0→−180°. Layout and indicator have independent physical SwiftUI
  spring specifications: mass 4, damping 140, stiffness 1600 and 1000.
  Content fades for 200ms with mirrored cubic curves (out entering,
  in exiting), and its measured native height drives sibling movement.
  Reduced Motion or explicit animation disabling snaps to final state.
- Checkbox: 24×24pt, continuous radius 8, primary field surface or
  secondary neutral, invalid red 1pt border, transparent invalid
  unchecked fill, selected indicator opacity and translation −4→0 and
  scale .8→1 in 100ms, radius 8→0 in 50ms. Press scale 1→.96 in 150ms.
  Native TimelineView renders the actual piecewise inOut quadratic timing
  and uses current presentation values when retargeted. The SVG check
  centerline is drawn with a path-length reveal (stroke 2.5, dash
  length 18): a 100ms delay then 150ms easing-out upon selecting;
  deselecting runs 150ms default timing. Explicit animation disabling and
  system Reduced Motion render the final static values instead.
- The dedicated fixture is ordinary SwiftUI composed from these actual
  library components. It matches the independent React Native reference
  measurement fixture `motion-parity/reference/MotionReference.tsx`,
  source `b6b96d1cd981ee0b1450bcfd44f972e7bb762c8c`.

## Evidence and remaining work

The macOS CI workflow captures four separate XCTest gestures
(accordion-expand, accordion-collapse, checkbox-select, checkbox-deselect),
using a token handshake and original H264 MOV simulator frames. It preserves
actual timestamps, native before/after screenshots, target/follower bounds,
source SHA, device, resolution, and checksum. The same reference fixture
must also run on iOS before a same-platform per-frame visual comparison is
possible. Source-matched timing specifications and unit tests alone **do
not** establish equivalent simulator frames.

The SwiftUI spring integrator/settling, text rasterization and shadow
compositing may differ from the native reference; grouped content remains
mounted for measuring intrinsic height (not interactive/accessibility
visible while collapsed). Rapid interrupted stroke-delay behavior,
and other variants still require independent same-platform frame measurement.
There is no claim of exact animation parity for these or other component
families.

## Native source variant showcase

The new native catalog links expose all seven accordion and all three
checkbox variant groups from the pinned reference sample. See
`example/src/app/(home)/components/accordion.tsx`,
`example/src/components/accordion/accordion-with-depth-effect.tsx`,
`example/src/app/(home)/components/checkbox.tsx`, and
`src/helpers/internal/components/animated-check-icon.tsx` at the pinned
Apache-2.0 HeroUI commit. Reanimated 4.7.1 Fade/Zoom builders and spring
configuration are the reference for default 300 ms entry, 25 pt horizontal
offset, and GentleSpring D120/K900/M4. The public SwiftUI API remains native:

- `SpanAccordion`: optional `indicatorStyle`, `entryEffect`,
  `indicatorSpring`, `layoutSpring`, and `contentInset`. Defaults preserve
  ordinary group styling; source variants use 200 ms plus/minus scaling,
  50 ms delay and 300 ms right/left/zoom entries, distinct 60/50/40 damping,
  and separate content exit.
- `SpanDepthAccordionGroup`: controlled single selection, optional depth,
  0.9 nonselected scale / 200 ms ease-out, D70/K1000/M2 layout spring,
  neighbor-aware corner rounding and spacing, and 250 ms rotating close
  glyph starting at −210°.
- `SpanStyledCheckbox`: native controlled styles (24 pt yellow circle,
  32 pt offset indigo/pink square, and 48 pt sun/moon circle) with real
  state, hit targets, press/entry/selection timing and Reduced Motion support.
  SF Symbols replace the sample's FontAwesome/Ionicons vector glyphs and
  older supported OS versions use an uneven rounded path fallback for depth.

These are source-derived implementation parameters, not measured parity.
The focused macOS workflow exercises the real catalog navigation and
state changes, exports simulator screenshots, and preserves the original
default component UI test. Native visual/dynamic type differences and
rapid interrupted animations are explicitly unverified pending recordings.

The actual settled 800ms screenshot run 52005610625 exposed frozen native
presentations despite correct logical values: custom entry had zero dark text
pixels, expanded custom and depth indicators remained plus, and checked yellow
checkbox had no blue stroke while unchecked retained the check. Custom native
TimelineViews now show the current binding's terminal values when paused and
sample actual elapsed time while animating. A real screenshot visual gate checks
native rendered text, actual glyph shape and checkbox endpoint pixels; the
previous actual evidence independently fails these checks. This is not yet a
source-reference frame-parity certification.
