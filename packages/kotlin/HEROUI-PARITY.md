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

## Next native controls (source-based, frame comparison pending)

The five v2 controls use the actual SDK Compose widgets and source-target motion values from the same pinned HeroUI commit:

- Button / PressableFeedback: 300ms outgoing Easing.ease scale (.985) for default reference, 200ms highlight timing; size-specific 14/16/20dp horizontal padding, 40/48/56dp height, 6/8/10dp gap and medium labels. Android hover colors are derived from Span semantic palette rather than claiming exact upstream color interpolation. Disabled motion snaps.
- Switch: 48×24dp root, 28×20dp thumb, 2→18dp leading offset, 150ms .96 press scale, 175ms CSS cubic(.25,.1,.25,1) color, physical spring k1600 c120 m2. White unselected thumb, accent foreground selected.
- Slider: native Compose absolute position input, actual 20dp full track and 28×20dp thumb container, accent fill and white knob, drag scale .9 spring k200 c15 m.5. The previous Material3 relative drag lost part of the same physical 400ms source gesture after touch slop (actual 25→68). Native absolute mapping now preserves actual 25→75→25 verified in raw run 52003906467, with stepped range semantics/SetProgress, keyboard, RTL and vertical-scroll cancellation. This proves real endpoint behavior, not frame-time equivalence.
- Tabs: measured actual unequal trigger widths/heights/offsets, spring k1200 c120 normalized mass1, primary fill + rounded indicator, secondary 2dp indicator and animated adjacent divider opacity. No fixed-width fake movement.
- Select: actual Material popup, trigger-width menu, 16dp source SVG indicator 0→−180° physical spring k1000 c140 m4; controlled state callbacks.

Debug-only MotionParityActivity fixture v2 uses the original deterministic five-section arrangement, exact shared labels and Android runtime gestures against the actual controls. CI records original VFR MP4, before/after screenshots, XML, ffprobe per-frame PTS, real asserted states, density, related actual accessibility bounds and exact revision. Inferred slider thumb bounds if semantics merge are explicitly identified as inferred; comparator should use pixels for final geometry. Nine gestures include held button press, held switch both directions, 400ms stepped slider drag in both directions, unequal tab changes, and select open/choose. Native and reference frame comparison must finish before stating any measured match.

Actual Kotlin next-controls source 523a5907cc6ae55824c4ec1b20dfb2b36602461b passed standard native CI and nine strict raw v2 gestures, run 52003906467. Cross-library measured timing awaits matching genuine RN reference evidence.

Actual native Button full-width/intrinsic/icon-only content alignment was fixed and verified exact source 7ccc9f32217079d5b2d82c9f74af43fdd75daddd standard native run 52006487219 and actual nine-gesture raw run 52006487208. Secondary foreground maps Span accent role; remaining color interpolation differences are documented. No change in gesture timing from earlier scalar source.
