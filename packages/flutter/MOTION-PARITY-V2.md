# Source-backed motion measurements, core v2

Reference: Apache-2.0 HeroUI Native 13a45304e1996711ab0dc15f700d24d2027a5b6a,
Reanimated 4.7.1; upstream notice retained. Actual rendered comparison is
separate from source configuration agreement.

* Button: adjusted scale 1 - (1 - .985) × 300/width, 300ms mirrored ease;
  highlight opacity 0→1 across 200ms, Oklab hover tokens.
* Switch: 48×24, 28×20 thumb, logical inset 2 / selected start 18;
  press scale .96 over 150ms in-out quadratic; colors 175ms CSS cubic;
  position spring D120/K1600/M2. RTL position uses logical start.
* Slider: track20 and thumb28×20, drag knob .9 spring D15/K200/M.5.
* Tabs: measured natural widths/heights and actual position, indicator spring
  K1200/D120/M1 and reduced-motion snap, independent selected content.
* Select: 16px chevron, -180° spring D140/K1000/M4; controlled selection and
  native route remain intact. Reduced motion snaps the indicator.

Existing accordion/checkbox source and first fixture remain untouched.
New fixture parity_main_v2.dart and capture_motion_v2.py capture nine raw
Android transitions at the pinned RN counterpart's layout/input, preserving
PTS, observed target bounds, exact source SHA and visible state assertions.
No frame equality is claimed until the external comparator assesses captures.
