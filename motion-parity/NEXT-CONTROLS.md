# Next-control source specification

Source: public Apache-2.0 HeroUI Native, exact pinned commit
[`13a45304e1996711ab0dc15f700d24d2027a5b6a`](https://github.com/rsmp15/heroui-native/tree/13a45304e1996711ab0dc15f700d24d2027a5b6a).
The first measurement fixture targets Accordion and Checkbox. The table below
is a direct source audit to guide further independent native implementations.
It is **not measured frame parity**; each gesture requires independently
captured exact RN and native ports with the same content/geometry/variant.

| Family | Plain/default source configuration | Required matching capture |
| --- | --- | --- |
| Switch | 48×24 logical units capsule, 28×20 knob, 2 leading/trailing inset. Scale on press 1 → 0.96, 150 ms timing (Reanimated default easing); background/knob color 175 ms, cubic(.25,.1,.25,1). Thumb start spring D120 K1600 M2; value endpoints positions 2 and 18. No initial movement when first mounted selected. | Initially off; 350 ms centered hold then release/toggle, on→off reverse. Track accent/knob translation, root scale, color progress. |
| Button | Default primary/md/scale-highlight. Press feedback scale target 0.985, 300 ms Easing.out(Easing.ease); highlight color accent-hover, opacity 0→1 in 200 ms. Button negates all or own animation independently. | 350 ms stationary hold/release with counter changing once; rectangle dimensions and press scale, highlight opacity/color, counter endpoint. |
| Slider | Default horizontal full-width track; knob spring scale 1→0.9 when dragging, D15 K200 M0.5. Disabled animation snaps to dragging/end scale. Accent fill extends to knob; logical knob container width 7 spacing units, height 5 spacing units, 2 inset. | Horizontal domain 0–100, initial 25, 400 ms continuous swipe to 75, then release, reverse. Record fill position, knob center and press/release scale; distinct state markers/value. |
| Select | Trigger indicator default 16 logical units, rotation 0→−180° with D140 K1000 M4; disable animation sets endpoint directly. Popup default gap 8, edge insets 12. Portal content and overlay animations are separate; do not assume all use the indicator spring. | Initially collapsed, tap open then select identical option (or close by same defined action); measure indicator rotation + panel geometry/opacity only after portal review. |
| Tabs | Default indicator width, height, translateX each use spring K1200 D120 (Reanimated default mass); individual timing overrides default 200 ms. Initial measured indicator snaps visible; disabled animation direct values. Separators fade 0→1 using 200 ms timing, independent of indicator. | Two unequal-width labels, first initially selected, tap second (then reverse); record actual indicator width/height/center/offset, separator opacity, selected labels. |

Source files for verification:
- `src/components/switch/switch.constants.ts`, `switch.animation.ts`, `src/styles/components/switch.css`.
- `src/components/button/button.tsx`, `src/components/pressable-feedback/pressable-feedback.animation.ts`, `src/styles/components/button.css`.
- `src/components/slider/slider.constants.ts`, `slider.animation.ts`, `src/styles/components/slider.css`.
- `src/components/select/select.constants.ts`, `select.animation.ts`.
- `src/components/tabs/tabs.constants.ts`, `tabs.animation.ts`, `src/styles/components/tabs.css`.

Use normal light theme first, identical fixtures, actual normal and reduced-motion
cases separately. Copying timing parameters by itself does not certify equal
native motion: spring initial conditions, solver precision, render cadence,
color interpolation and accessibility/gesture input are platform-dependent.
Prioritize SDK-native APIs and preserve required license/NOTICE attribution.
