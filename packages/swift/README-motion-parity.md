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
custom indicator and custom entering/with-depth Accordion variants,
and custom-style Checkbox variants still require direct source-backed
implementation and separate measurement. There is no claim of exact
animation parity for these or other component families.

### Measurement cadence follow-up

The first exact raw capture a9365dac (run 51998541644) independently
confirmed all endpoint states and hashes, but actual Swift accordion raw
PTS had only initial and settled endpoint visuals: expand gap 1110ms,
collapse gap 960ms; no active frame-by-frame layout inference. Checkbox
did have multiple intermediate frames. A dedicated measurement-only
native binary cadence witness (8×8pt bottom-trailing at 8pt margins, outside all
component ROIs) now changes at TimelineView's native refresh to encourage
continuous simulator compositor updates. It is excluded from ROI hashes
and all comparisons, never part of the public gallery or library.
The native components remain unchanged; no interpolation/held frames or
artificial control motion added. Compare actual PTS and only real
component ROIs with the same-platform RN reference.

### Explicit physical-layout correction

Cadence run 52003280783 at 35e58443 improved original PTS sampling to
137/132/149/136 for the four gestures, yet independently decoded all
accordion frames had no intermediate follower coordinates (transition
gaps only 108ms/66.6ms). Thus the prior native implicit SwiftUI layout
animation was not sufficient for actual filmed geometry.

The corrected accordion drives the actual SwiftUI row height, independent
indicator rotation and content opacity on a native TimelineView. Its
physical spring evaluates the Reanimated 4.7.1 underdamped/critical
equations, carries velocity only toward a retargeted destination, and
settles at the source relative energy threshold. It uses D140/K1600/M4
for layout, D140/K1000/M4 for rotation, and 200ms out/in ease fade.
The native control/sample content and gesture remain real and unmodified.
The dedicated recording now rejects insufficient genuine intermediate
follower geometry using actual original decoded ROI centroids/PTS, rather
than counting diagnostic cadence or codec changes as component animation.
The physical elapsed-time implementation can differ from Reanimated's
per-frame 64ms delta clamp; compare actual same-platform frames before
any parity claim.
