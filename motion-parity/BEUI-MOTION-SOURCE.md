# Public beUI Native motion source targets

Pinned source: [starc007/beui-native at 2398ef944a08417486b57e2882cb7d887a8b1c3e](https://github.com/starc007/beui-native/tree/2398ef944a08417486b57e2882cb7d887a8b1c3e), MIT. This is an audit of available source, **not observed frame parity**. Use the actual native source as the reference; no proprietary Pro code or media.

Shared motion in `src/styles/motion.ts`: ease-out cubic(.16,1,.3,1), in-out cubic(.77,0,.175,1), ease-in cubic(.55,0,1,.45). Springs (stiffness/damping/mass): press 500/30/.6; swap 460/30/.55; layout 360/32/.6; glide 700/50/.5. Exit 160 ms ease-out; shared fade 150 ms. System reduce motion governs these presets.

| Catalog family | Pinned default behavior to match |
| --- | --- |
| motion-checkbox | Box 20dp; inner mark 12dp, stroke 3 in 24-unit path coordinates. Press scale .92 with shared press spring; release back to 1. Color transition 200ms. Mark presence fade/scale .5→1 over exit preset; after 40ms delay check draws 300ms, indeterminate dash 200ms ease-out. Reduced motion directly updates presence/draw and suppresses press animation. |
| motion-bouncy-accordion | Group gaps/radii spring duration 550ms damping ratio .62; opening height 580ms/.68; closing 520ms/.55; chevron 420ms/.72 rotation 0→180°. Fade 180ms ease-out; press overlay 80ms in /220ms out. Gap12, row min54. Closing spring negative height becomes bounded negative margin to preserve follower overshoot. |
| motion-add-to-cart | Pill height40; quantity step buttons/count each32, gap4 => stepper width112. Width morph and arriving stepper use shared swap spring; stepper exit140ms ease-out. Side controls unfold from center by10dp; count rolls directionally; at one quantity minus becomes trash, at zero morph back. |
| motion-card | Outlined default, radius16. Press scale .985 shared press spring, selected outline presence timing200ms. Compact and default insets/gaps differ; preserve variant rather than mixing frames. |
| motion-swipe-deck | Default 3 visible, aspect3:4, threshold110dp; each lower card scale−.05, y+12dp. Rotation .07° per horizontal dp cap20°, direction depends grip point. Pan claims after x10, fails y14. Fling threshold600dp/s and >30dp drift, or >110dp. Exit spring K180 D30 M.6 with release velocity then fade after140ms for160ms; undo begins 1.4 widths out. Wobble K260 D12 M.6, return K320 D16 M.8, shear max7°, vertical rubber-band cap90dp. Actual gesture decisions/callbacks must be verified, not merely a carousel. |
| motion-swipeable-list | Pan claims x10 and fails y10; resting reveal opens past .4 action width or >600dp/s and >14dp. Already-open closes under .6 width or reverse >300dp/s. Full swipe arms past max(actionWidth+64, rowWidth*.55); commit220ms ease-out, return delay320ms. Settle K420 D38 M.9 (velocity×.6), armed K520 D30 M.7. Tap highlight80ms in/200ms out; remove reflow260ms and fade180ms. |
| motion-sortable-stack | Long-press220ms or handle pan y4; row reflow220ms ease-out, lift shared press spring and scale1.03, bounded overdrag24dp. Reorder when dragged top crosses halfway between each candidate slot; settle to measured slot, return lift in220ms. Real reorder and undo state are required. |

Source paths: `src/components/{checkbox,bouncy-accordion,add-to-cart,card,swipe-deck,swipeable-list,sortable-stack}/` and shared `src/styles/motion.ts`.
