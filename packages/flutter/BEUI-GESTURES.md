# beUI gesture surfaces

Original Flutter port of public MIT beUI Native source configuration at
2398ef944a08417486b57e2882cb7d887a8b1c3e; see MOTION-LICENSE. The existing
motion-swipe-deck, motion-swipeable-list, motion-sortable-stack and motion-card
families are replaced with dedicated reusable widgets, not duplicate new IDs.

- Swipe deck: directional 110dp swipe threshold or 600dp/s flick after 30dp,
  three layered cards, actual horizontal drag and vertical rubber-band tracking,
  0.07°/dp grip-dependent tilt, launch/return/wobble source spring coefficients,
  140ms hold/160ms fade, decision callbacks and undo from same side.
- Swipeable list: actual two-sided reveal, 72dp actions, opening/closing
  thresholds, full-swipe outermost action above max(actionWidth+64,width*.55),
  220ms commit, 320ms return and row-specific accessible actions. Mutations are
  caller-owned. Native Flutter gesture recognizer acceptance thresholds and row
  deletion animation differ from RN and require measured parity assessment.
- Sortable stack: real Flutter ReorderableListView, 220ms delayed long-press
  and immediate handle listener, controlled order callbacks and undo. Native
  slot decisions and internal framework reflow are not claimed identical to RN.
- Selectable card: source default/compact spacing, radius16, .985 press spring
  and 200ms outline without layout shifts.

Actual Android native interaction and recording pipeline covers these four
families. Existing older generic recordings must not represent revised code.
