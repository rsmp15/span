# Native motion comparison handoff

**As of 2026-12-27 00:01 UTC. No refresh-perfect or pixel-perfect parity certified.**

## Verified coverage and exact evidence

The independent comparator uses actual pinned public React Native source, actual
native recordings, native asserted endpoints and original frame PTS. No
interpolated or recreated frames, no protected Pro materials, no paid runner.
The source inventory indexed 106 entries; that is **not** 106 tested families.

- HeroUI Native Apache-2.0 source `13a45304e1996711ab0dc15f700d24d2027a5b6a`.
- beUI Native MIT source `2398ef944a08417486b57e2882cb7d887a8b1c3e`.
- Cumulative 125 matched cases from state-green source and candidate runs:
  109 measured partial, 16 without reliable sustained raw response. 10 explicit
  unmatched input profiles, 28 failed-run diagnostics (13 partial, 15 without
  reliable response). These counts repeat variants and revisions; not unique
  components. **0 certified frame parity.**

[Coverage by family](COVERAGE.md) · [Full exact evidence ledger](EVIDENCE.md).

| Framework and source fixture | Verified actual report | Scope |
|---|---|---|
| Android initial HeroUI Accordion/Checkbox Flutter/Kotlin | [52003439885](https://github.com/rsmp15/span/actions/runs/52003439885) | 8 partial pairs, genuine geometry, sparse raw |
| iOS HeroUI core revised physical Swift | [52014231757](https://github.com/rsmp15/span/actions/runs/52014231757) | 4 partial; real intermediate accordion restored |
| Android HeroUI next controls | [52018220836](https://github.com/rsmp15/span/actions/runs/52018220836) | Explicit failed-source diagnostics, actual PNG endpoints separate; source Slider unverified |
| Android HeroUI popup/revised Kotlin | [52016689727](https://github.com/rsmp15/span/actions/runs/52016689727) | Actual dialog center corrected; 14 partial/2 no response |
| Android HeroUI centered Flutter Dialog | [52018114371](https://github.com/rsmp15/span/actions/runs/52018114371) | 2 partial,1 no response; actual native 20/120dp drags |
| Android HeroUI Select corrected Kotlin static | [52022680553](https://github.com/rsmp15/span/actions/runs/52022680553) | Exact source-relative gap and left inset, rows/right inset within1px; static PNG/XML state evidence only |
| Android HeroUI Toast Kotlin original/revised/final | [52020734286](https://github.com/rsmp15/span/actions/runs/52020734286), [52024874128](https://github.com/rsmp15/span/actions/runs/52024874128), [52026440132](https://github.com/rsmp15/span/actions/runs/52026440132) | Final5 partial/2 no, long mismatch. 8 actual static endpoint and10 actual frame-pair sheets |
| Android MIT Checkbox/BouncyAccordion/Cart Flutter and Kotlin | [52009162131](https://github.com/rsmp15/span/actions/runs/52009162131), [52010810349](https://github.com/rsmp15/span/actions/runs/52010810349) | 14 measured partial/2 no response revised geometry |
| Android MIT gesture Kotlin original/revised | [52018910650](https://github.com/rsmp15/span/actions/runs/52018910650), [52019096703](https://github.com/rsmp15/span/actions/runs/52019096703) | Deck/List old duration unmatched; actual Sort/Card partial |
| Android MIT gesture Flutter old/stepwise/final geometry | [52021459147](https://github.com/rsmp15/span/actions/runs/52021459147), [52022762246](https://github.com/rsmp15/span/actions/runs/52022762246), [52028353772](https://github.com/rsmp15/span/actions/runs/52028353772) | Final Sort/Card both partial,13/2 genuine pairs, 2 native static and4 pair sheets. Deck/List duration unmatched |
| Android MIT action controls Flutter | [52021690409](https://github.com/rsmp15/span/actions/runs/52021690409) | 10 measured partial,19 actual paired-frame sheets |
| Android distinct MIT Radio/Switch/RangeSlider/Tabs Flutter | [52022503012](https://github.com/rsmp15/span/actions/runs/52022503012) | 8 measured partial,8 actual native static endpoint sheets and14 actual pair sheets |

## Most useful measured geometry findings

| Evidence | Actual correction / next action |
|---|---|
| Swift Accordion old raw cadence had zero intermediate follower points | Native explicit source physical layout repaired, 14 genuine intermediates each direction; preserve exact source spring and do not fit sparse curves. |
| Kotlin Dialog initially y +51.4dp off due modal viewport cutout; Flutter SafeArea centering off | Both repaired actual panel center ~456.7dp vs source456.96, within0.24dp. Flutter panel bounds exact RN. |
| Kotlin MIT Card outline clipped inside; Sort row height and label endpoint differed | External outline repaired actual width exact373.33dp, height within0.38; Sort label end error reduced−4.57→+1.14dp. |
| Flutter MIT Sort/Card visible geometry | Final source-backed native Sort row within1px, label end error−0.95dp vs old−6.29. Actual Card outer ring width373.33dp exact, static height+1.905dp mostly root base+1.524dp. No arbitrary ring shrink or motion retune. |
| HeroUI Select old Kotlin option inset/gap missing | Source exact12dp inset,48dp option rows, offset8+12. Corrected full matched native geometry run52022680553 passes: exact source relative gap53px=20.19dp, left inset32px exact, rows/right inset within1px. Source broader v2 failure remains; static endpoint only. |
| HeroUI Toast old rear depth constant, source actual progressively visible 3 layers | Revised actual native three distinct depth dips and action colors exact source RGB background(235,235,236), glyph(24,24,27). Final source/port y370/400/420 luminance246/243/241 vs247/246/242; trough bands within5px and actual no clipping. Wider tail still differs (source/new y450248/254, y480252/255), remaining approximation. Do not fit timer from sparse samples. |
| MIT Flutter Switch actual track size47.41×28.19 vs47.79×28.19 source; centerY +10.59dp | Source visual layout28dp versus48dp accessible native row. Keep native touch target, improve visual anchoring only if source-backed and no collisions. RangeSlider actual x endpoints within0.18dp, visual y+4.64 due48 vs40dp row. |
| MIT Flutter Bookmark/Lock selected background green−7 | Actual PNG glyph RGB exact both (2,133,247); source backing white, Flutter pinkish material backing. Normalize comparable fixture backing, not animation/glyph. |

## Limits and next steps

1. Preserve every original raw byte, state assertion, exact artifact hash and
   per-input profile. Revised Flutter stepwise compared; Kotlin Select corrected static geometry and revised Toast comparison verified. Final bounded Toast contrast and Flutter Sort/Card geometry verified. Priority cases resolved; retain wider shadow tail approximation and no timing claim.
   Horizontal ADB stepwise host delays vary even with identical commands:
   source Deck/List4063/3072ms, Flutter2628/2529ms, so no temporal score.
2. Direct native clock/Winscope provenance yielded useful partial samples, but
   active frame gaps and differing actual delivery intervals block certification.
   Native target-layout trace is not presentation geometry. Bounded official
   renderer stream failed closed before any frame; no unsecured fallback.
3. HeroUI RN Slider actual requested endpoint has not passed (Android60/70,
   iOS72); do not substitute MIT slider or a tap. MIT RangeSlider separate
   actual physical400ms drag25↔75 source/candidate succeeded.
4. iOS RN v2 scheduler retry cancelled before steps; preserve first-three-hold
   diagnostics and prior native core green. Do not claim full v2 or actual
   physical hardware refresh certification.
5. Review actual frame contact sheets and separate static endpoint PNG sheets,
   then address demonstrable source-backed visual/interaction defects. A green
   assessment workflow means the evidence process executed, not parity passed.
