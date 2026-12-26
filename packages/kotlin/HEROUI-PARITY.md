# HeroUI Native core parity (first measured families)

Pinned Apache-licensed source: heroui-inc/heroui-native commit
`13a45304e1996711ab0dc15f700d24d2027a5b6a`. Source component CSS, animation
constants, primitive state behavior, icon helpers and example variants were
read directly. Upstream attribution remains in NOTICE and LICENSE.

## Accordion

Root default has no rounded card; surface has 24dp radius, surface-colored
1dp border and shadow. Trigger padding horizontal 12 / 20dp and vertical
16dp, gap 16dp, 16dp exact source SVG chevron. Item separators are one physical
pixel; surface separator inset 12dp. Content horizontal 12 / 20dp, bottom
16dp. Selection single by default and controlled single/multiple/collapsible.

Layout spring normalized from k=1600,c=140,m=4 to stiffness=400,
damping ratio=.875. Rotation spring from k=1000,c=140,m=4 to stiffness=250,
damping ratio=1.1068, from 0 to -180°. Content enters 200ms
Easing.out(Easing.ease) and exits 200ms Easing.in(Easing.ease). Reanimated
4.7.1 `Easing.ease` is verified cubic(.42,0,1,1); default timing is
Easing.inOut(Easing.quad). Disabled motion snaps.

Seven source catalog variants are represented, including single, surface,
multiple, hidden separators, custom indicators, entering animations and
depth effect. Composite depth shadows/layout and custom icon animations
remain pending visual frame comparison.

## Checkbox

24dp visible root, 8dp radius, 6dp touch extension target, default field
border zero; primary white/dark-field background with subtle field shadow,
secondary neutral default fill. Invalid unselected transparent with 1dp
danger border; invalid selected retains danger-colored indicator. Disabled
opacity .5 and no presses.

Press scales 1→.96 over 150ms. Indicator opacity 0→1, x -4→0dp and scale
.8→1 each 100ms; radius 8→0dp over 50ms. Check path source M4 9.5L8 13L14 6
18×18, round caps/joins, stroke2.5, 100ms delay + 150ms outgoing easing
on selection and 150ms default timing on exit. Uses native Compose Canvas
path measurement/dash-equivalent stroke, not a text glyph. Disabled motion
uses actual licensed static SVG check path at 16dp.

Basic grouped field, states and custom styles source variants present.
Custom external FontAwesome/Ionicons glyphs are Canvas approximations;
not claimed identical. Android shadow and native typography rasterization
may differ, as may interruption/reanimated layout behavior and spring
termination. Source constants alone do not establish exact visual parity.

## Actual frame evidence

Debug-only MotionParityActivity uses the same real components within the
matching original white fixture at 20dp x / 90dp top / 130dp bottom, same
probe tiles and accessibility labels as motion-reference-v1. CI records
native Android API35 Pixel 7 emulator raw 18Mbps screenrecord, separate
5-second expand/collapse/select/deselect clips, 1.2s dispatch delay and
350ms real hold for checkbox. Metadata includes exact commit/run, density,
gesture bounds, dimensions, source SHA256, and frame rates. No video
synthetic animation or frame conversion. Final numerical comparison can be
performed only once both matched native artifacts are verified.
