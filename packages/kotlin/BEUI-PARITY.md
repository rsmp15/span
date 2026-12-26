# beUI Native motion fidelity work (source-backed, comparison pending)

MIT reference: starc007/beui-native at 2398ef944a08417486b57e2882cb7d887a8b1c3e, source paths under src/components/{checkbox,add-to-cart,card,bouncy-accordion,swipe-deck,swipeable-list,sortable-stack} and src/styles/motion.ts; upstream attribution in NOTICE and LICENSE.

- Checkbox now has 20dp box/12dp mark, actual path segments in 24-unit viewbox with 3-unit stroke and round caps, press .92 using source press spring, 200ms color, 160ms mark presence and 40ms delayed 300/200ms check/dash drawing. Reduced motion suppresses animation, not semantics.
- Cart uses actual source 40dp pill, measured add label with bag vector, 112dp stepper, 32dp side/count controls, 4dp gaps, 10dp spread, shared width/swap spring, 140ms exits, directional rolling count and vector trash/minus/plus with exact accessibility labels. No fake images.
- Card: radius16 outlined panel, .985 press spring and animated 200ms outline color. Exact variant token/shadow comparison pending.
- Bouncy accordion: 54dp trigger, 80/220ms press overlay, 180ms fade, source duration targets 580/520/420ms and damping ratios .68/.55/.72. Compose duration-normalized damped easing approximates Reanimated duration spring; negative close margin/follower overshoot is not implemented or claimed yet.
- Swipe deck: actual 3 visible cards, 3:4 geometry, y12dp and −.05 scale per lower card, 110dp displacement/600dp/s release velocity+30dp drift decision, grip-relative rotation .07° per dp cap20, release spring 180/30/.6 and 140+160ms fade, return spring 320/16/.8, vertical bounded drag. Source-specific wobble, shear, undo and gesture claim thresholds remain pending.
- Swipeable list: actual gesture reveal after .4 action width or 600dp/s+14dp, reverse close logic, full-swipe threshold max(actionWidth+64,rowWidth*.55), native destructive action callback, 220ms commit and 260ms reflow, 420/38/.9 settle. Armed styling/velocity exactness and all source variants pending.
- Sortable stack: 220ms long-press, actual drag, target changes at measured slot midway point, other slots animate 220ms, source 1.03 lift, bounded 24dp overdrag and handle pan. Native Compose slot/gesture and source-specific undo/handle slop can still differ.

Emulator tests assert real callback behavior and gesture state. Source constants and successful native interaction tests do not establish exact frame parity.
