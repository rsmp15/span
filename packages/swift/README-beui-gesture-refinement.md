# Native beUI gesture refinements

The existing four beUI motion families are upgraded using the exact public
MIT source at `starc007/beui-native@2398ef944a08417486b57e2882cb7d887a8b1c3e`:
`src/components/{card,swipe-deck,swipeable-list,sortable-stack}/*.tsx` and
`src/styles/motion.ts`. Existing MIT license `LICENSE-beui-MIT.txt` and root
NOTICE remain. SwiftUI example visuals are original.

- **Card**: 16pt radius, standard 24pt/compact 16pt insets and gap, outlined
  and muted variants, independent 2pt selection ring fade 200ms, actual
  native .985 press spring D30/K500/M.6, and non-motion press opacity.
- **Swipe deck**: 110pt threshold; actual directional flick when >600pt/s
  and >30pt displacement; 90pt vertical rubber-band; 0.07 degree/point
  tilt capped ±20; 12pt stacking offset / .05 depth scale, stack lean as
  top card moves; native D30/K180/M.6 flight, 140ms hold and 160ms fade,
  directional Pass/Like decisions and Undo, accessible controls and
  caller-provided card content. Existing remaining-items binding stays
  backward compatible. Direction/threshold callbacks expose actual state.
- **Swipeable list**: actual native two-sided SwiftUI action panels
  (72pt per action by default), 0.4 open / 0.6 close ratio, fling/close
  velocity thresholds, source rubber-band, full-swipe outer action armed
  at max(action extent +64pt, 55% row width), D38/K420/M.9 settling,
  single open row, actual configured callbacks/removal and no network
  action. This is distinct from the separate system List swipe-actions.
- **Sortable stack**: actual measured row heights; live midpoint crossings
  reorder the preview, siblings reflow on 220ms source easing; caller's
  array is committed on release; native 44pt grip and 220ms long-press
  body drag, 24pt overdrag limit, 1.03 lifted scale, undo and accessible
  move actions; custom row content can have different heights.

Native platform fonts and spring integration differ. The default swipe
deck still uses an original simplified card surface, not an upstream
asset; velocity is measured from native drag samples, not copied runtime
gesture-handler events. Exact wobble/shear and continuous mid-flight undo,
swipe panel staged reveals/arm choreography, interruption physics and
frame parity remain unverified. This branch improves behavior, not a
claim of frame-for-frame beUI parity. Actual iOS XCTest should drive
left/right decisions and undo, live reorder and undo, contextual action
tap/full swipe, and visible card selection state.

The new physical accordion correction and advanced components are
independent branches; preserve each exact tested source when integrating.

Actual native interaction run 52005901375 confirmed card selection, like/pass,
undo, sortable reorder and undo, and contextual/full swipe. Independent review
of genuine screenshots exposed a default art issue: transparent native gradient
cards allowed lower labels to show through. This source refinement adds an
opaque theme-appropriate backing to default cards without touching caller art
or swipe behavior. A real settled screenshot gate verifies single visible
front-card label ink after actual like, pass and undo. Previous real screenshots
fail that check, not just a source-based approximation.

The actual corrected opaque-card run 52011912127 passed single-label pixel
checks. The pinned MIT swipe-deck source explicitly sets stack transformOrigin
bottom (src/components/swipe-deck/swipe-deck.tsx, line 708). Swift now uses the
same bottom anchor for the existing scale and 12pt depth offset, with actual
screenshot checks for one exposed lower card after like/pass and two after undo.
No caller art or interaction threshold is changed.
