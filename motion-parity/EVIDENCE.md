# Native motion evidence ledger

This ledger distinguishes pinned source audit, actual device capture, partial
frame measurement, and certified equivalence. **No family is certified
pixel-perfect/refresh-perfect.** Existing public gallery recordings remain
truthful native examples; internal cadence-witness clips are not gallery media.

## Core Android: actual matched native captures

- Exact RN source `13a45304e1996711ab0dc15f700d24d2027a5b6a`, actual reference
  workflow head `784ce92827a271578c1c28b447c6e722d4bbc712`, run
  [51998128728](https://github.com/rsmp15/span/actions/runs/51998128728), raw
  reference artifact 17933406153; SHA256
  `cec49daf23df97af4c0d2cff20764598e9dac3eea20ce79e2817e705e7309a43`.
- Pinned Flutter candidate `a28dafcfdf013d580189f100155bb2fe0783a054` run 51998515303,
  artifact 17932265643. Pinned Kotlin candidate `c34e7943c63f4df9787bb3eae95d6ccf00dbe309`
  run 51998655937 artifact 17931557202. All include actual four native UI interactions.
- Corrected connected-color/logical geometry assessment run
  [52003439885](https://github.com/rsmp15/span/actions/runs/52003439885), exact
  `925f12a3d6b3a98fb143e138d112936809c6bacf`, artifact17933836796 SHA256
  `6cbf989d2a6d3cfe71cb373d1077424be767ced88287d4856814416cf424e6b4`.
  Eight paired gesture reports retain every original decoded sample, unique
  nearest-time pairs (25ms max), actual color connected components and endpoint
  proof. All endpoints transition in intended direction. Only 1–4 unique
  active matched pairs per clip, so no parity scores.

| Actual visual endpoint | RN | Flutter | Kotlin |
|---|---:|---:|---:|
| Expanded tile W×H (dp) | 347.43×96 | 347.43×96 | 346.67×96 |
| Expanded follower center Y (dp) | 319.62 | 322.67 | 319.05 |
| Selected checkbox extent W×H (dp) | 23.41×24.16 | 23.78×23.78 | 23.62×24.38 |
| Selected colored marker area (approx dp²) | 458.17 | 461.01 | 468.33 |

Kotlin checkbox accessible touch bounds are larger by 12.19dp; visual extent
is separately measured and nearly matches, so preserve usable touch target.
Flutter fixture heading glyph heights match while actual trigger line-box
starts 1.14dp lower and is 1.14dp taller, accounting for the tile center +2.29dp.
Do not modify reusable component padding to compensate for platform text line boxes.

Sampled visible accordion height reaches 96dp at first observed relative
214ms RN, 209ms Flutter, 80ms Kotlin; first sampled response already differs
(6.1dp RN,44.2 Flutter,30.5 Kotlin) due sparse cadence. Collapse first
observed fully absent at 248ms RN,277 Flutter,197 Kotlin. These are
response-sample relative times, not true input-onset latency or exact spring
settling. Further capture required before timing tuning.

## Real capture-density benchmark

Same actual RN APK from green reference build, original Android emulator
screenrecord native1080×2400 vs half540×1200, run
[52004135297](https://github.com/rsmp15/span/actions/runs/52004135297), exact
`cc6f14a40be17bcdc8ac064374cc9bda76e92d0d`, artifact17933602286 SHA256
`6fa1f424761c88b7cfd64f829063fb339bff71e9ebf4e74fe097175a324b5621`.
Actual changing samples expand4→6, collapse6→9; median gaps before changing
samples ~50→25ms and36→30ms. Checkbox select5→5, deselect8→7. No interpolated
or inserted frames. All endpoints genuine; half size did not establish full
motion fidelity. Optional authenticated SDK gRPC display stream unavailable
because this runner lacked local discovery record; do not weaken transport
security.

## Capture-only cadence witness

Swift actual native capture demonstrated increased original samples
137/132/149/136 vs baseline40/40/23/20 (run52003280783 artifact17934046416,
SHA256 `a36cc6c2f961310685e343916ca6be448914c0b17e2759f0c45342c337080b4e`).
Importantly, dense samples exposed an actual Swift accordion layout jump
despite final correct endpoints. It is an actionable native defect, unlike
inadequately sampled motion. Isolated witness is four 4×4 logical cells in a
tiny 8×8 bottom-corner measurement-only view, changing phase modulo16 each
native UI frame. Verify actual witness modulo transitions and forbid
overlap with any component ROI. No public media use; original raw native
video remains unmodified. A skipped/repeated phase is only lower-bound
cadence evidence, not exact hardware frame accounting.

Remaining source audit docs: NEXT-CONTROLS.md, BEUI-MOTION-SOURCE.md,
POPUP-MOTION-SOURCE.md. Expanded native/actual RN references and matched
ports are separate staged work; update this ledger only after exact real
artifacts and state/gesture evidence verify. No protected Pro media/source.

## Core iOS + beUI original actual matched pairs

- Actual pinned RN iPhone16 Pro/iOS26.2 original source fixture exact
  `645cc3d03142d868f3150715646fb3f216558a56` run
  [52002794109](https://github.com/rsmp15/span/actions/runs/52002794109),
  artifact17934616061 SHA `a42349ce9f71c2c5a67b9bfcb8e0d9c30f5ec44818c2db006aa1b37d58b41197`.
  Original Swift candidate `a9365dac5e23ea0fc6cdf134cfb198af44a59c9f`,
  run51998541644 artifact17932985913. Same simulator display/runtime, SDK
  compiler generation differs. Four original matched transitions.
- Actual MIT beUI source `2398ef944a08417486b57e2882cb7d887a8b1c3e`, verified
  actual Android native reference capture exact `f2a877d291a91595f17d5060bcd040a08cbc3497`
  run52005417030 artifact17934137573 SHA
  `32b3cb4d8d2438dc6d05ba3d2955f9b097ec31da6f6858f408c35d505a3b5b43`.
  Eight native reference gestures (checkbox, bouncy accordion, add-to-cart).
  Flutter original candidate9901f34 run52003784833 artifact17933298197;
  Kotlin original product a2ccaeaa/harness8de8cbc run52005200534 artifact17934441665.
- Twenty actual pairs in assessment exact `c677cc20174e2ca5029fdae75e61c2356d012cdf`
  run [52006503710](https://github.com/rsmp15/span/actions/runs/52006503710),
  artifact17935490014 SHA `c6381d8e96ca7c1683d34f7163fe342aec36799a4c8b92c4988a099a2a776e3a`.
  Eighteen measured partial; both beUI checkbox-deselect pairs lacked reliable
  sustained visual response/settle. No certified parity.
- Original Swift trigger geometry exact, content338×96pt and follower
  201→313pt exact. Expand sampled settle RN160ms Swift38ms, 10 pairs,
  follower Y MAE54.25pt, maximum99.33pt; collapse RN45ms Swift0,
  only3 pairs. Source-driven explicit physical native Swift repair exact
  `02134d21b8a9ac3187fe5aaf0bac0bccd5146696` run52004742948
  artifact17934253366 SHA `644aec64ee559bf66d4c6c1d0224843bf0f9f029efedc52972c3c5f76e7ca26d`.
  Genuine cadence native PTS155/131/153/143; accordion now has14 actual
  intermediate geometry frames each direction vs previous zero. Improved
  candidate awaits matching RN iOS cadence comparison, no exact curve claim.
- Swift checkbox selected visual24.19×24.19pt RN vs23.87×23.87 Swift;
  hitbox36 vs24pt. Preserve usable interaction target.

## beUI geometry revisions, measured against unchanged actual RN

Flutter source/fixture revision `b09166f73a81557afee00d0e88283e6281fd31ed`
run52007177282 artifact17935073248 (distinct full/ and half/ profiles);
actual full-profile-only eight-pair report run
[52009162131](https://github.com/rsmp15/span/actions/runs/52009162131),
artifact17935696763 SHA `40db56abf0c69d8a19ed517372e31059bfff53f5ac6e4bce838c429f3833e97f`.
Kotlin source revision `26abe0b5f903805bc54c7dada2cc3f8367ab9bb9`,
native harness13ec442a run52009028812 artifact17935003936; actual eight-pair
report run [52010810349](https://github.com/rsmp15/span/actions/runs/52010810349),
artifact17937075021 SHA `82d8ba29047008bc30130396d55be0d2d6459b4e08cc648966cb4d28ecf414a6`.

| Actual endpoint delta vs pinned native RN | Flutter old → revised | Kotlin old → revised |
|---|---:|---:|
| Checkbox visible center Y (dp) | +1.51 → +0.51 | +13.66 → −0.55 |
| Bouncy tile width (dp) | 0 → 0 | +11.42 → −0.76 |
| Bouncy tile center Y (dp) | +2.12 → +0.55 | +26.46 → −1.74 |
| Cart pill center Y (dp) | +3.28 → +0.24 | +41.90 → −2.29 |

Source-backed geometry and fixture typography repairs verified. Kotlin
native 48dp checkbox touch target preserved while visual row no longer
occupies 48dp layout. Revised cart internal colored mass Kotlin still
~185–209dp² less than RN on populated count states. Each new report seven
measured partial and one checkbox-deselect no reliable sustained visual
response. Sparse2–6 unique pairs; no exact timing certification. Earlier
reports preserved, not overwritten.

## Android actual native elapsed clock and capture profiles

[ANDROID-HALF-DIAGNOSTIC.md](ANDROID-HALF-DIAGNOSTIC.md) preserves separate
partial half-profile footage, real rendered transitions, strict total-sample
gate failure and accepted-per-case comparison. Relative PTS zero is first
encoded frame, **not host recording start**. Short stream duration alone
does not prove pre-dispatch footage. Android API35 screenrecord embeds native
Winscope version2 absolute elapsed frame timestamps. The structural
`winscope.py` parser validates actual meta/mett MP4 sample tables, version,
frame count/order and relative native PTS within100µs. All16 original RN/
Flutter normalized beUI MP4s verified exact counts, max5–6µs agreement.

Named software native AVC core benchmark exact
`f71df19af8ead1915cc4847e670b5df7f9714a6d` run
[52009485315](https://github.com/rsmp15/span/actions/runs/52009485315),
artifact17936270810 SHA `4e1179becdee86becbf479805a96fb57183fb174cba6a123f06b4faa5b2b0d86`.
Actual device advertises software `c2.android.avc.encoder`; original half
540×1200 native encoder, 67/57/96/95 PTS spans6.63/6.90/6.82/7.05s, all
4 genuine endpoint states plus native device clock/gesture bracketing passed.
However SDK synchronous tap actual down→up210/138ms vs nominal0 due
emulator delivery load; native active samples3/1/9/6, no dense motion
parity. Actual native device clock only when matched real SDK input receipt
exists, never host-start approximation. Async input enqueue revision is
separate; acceptance timestamps are not application processing completion.

Alternative UiAutomation PNG screenshot sampler produced actual 4/4/6
screenshots on first three v2 held controls with true state endpoints,
but acquisition intervals172–2689ms with one dropped; diagnostic only,
not dense or usable for tight timing. Actual SDK sync v2 half partial
rendered Button/Switch states and Tabs state, slider25→71 (actual sync
input1287ms), Select crashed fixture because missing SafeAreaProvider;
source needs actual provider context. Never widen target tolerance or
manufacture reference frames. Separate source fixture repair/async actual
input effort, no source component mutation.

Current verified assessment attempts across exact revisions: 44 actual pair
reports (8 core Android +20 initial iOS/beUI +8 revised Flutter +8 revised
Kotlin), 40 measured partial and 4 lacking reliable response/settle, **zero
certified motion parity**. These are attempts across revisions, not 44
distinct component families.

## Actual popup and v2 partial-source diagnostics

Actual pinned RN Popup reference APK build2226540 then exact recapture
`b13d07c59d97f6855da553d926b616f088df8021` run
[52011719909](https://github.com/rsmp15/span/actions/runs/52011719909),
artifact17936184549 SHA `3ef23d69fa5d3929962fcffc2c0590666997c085f915215b503666f6e8e1392f`.
All eight actual state transitions and 24 media hashes verified; raw unique
PTS23/16/7/14/6/12/21/19. Initial emulator failure was actual Pixel Launcher
ANR over correctly launched source fixture, not source product defect.

Strict assessment exact `83ecdc14819a977cab64e544a7fa9e6d6502c061` run
[52013524269](https://github.com/rsmp15/span/actions/runs/52013524269),
artifact17937806804 SHA `ddc808447e38be310371b6386286ef9d70b6d796861557fb8058eb3a788e5ecc`.
Six popup ordinary tap pairs with actual Flutter4b8b8fc artifact17934821640;
four measured partial, two no reliable sustained response. Remaining two
dialog drag clips have actual native states and raw media but incomplete
candidate per-case metadata, so not scored. Corrected actual candidate recapture
requested with true panel wrapper gesture target and complete metadata.
Visual selected radio B extent24×23.62dp RN vs23.62×23.62 Flutter, center
Y +1.32dp; button trigger sizes ~371×48dp both.

Actual native endpoint dialog panels: RN [53,980,1028,1421] from accessible
wrapper and independent bright PNG pixels; Flutter [54,1016,1026,1457] from
actual bright panel segmentation. Same168dp height; Flutter center +13.71dp
lower. Previous ROI crop at x54 excluded one pixel of source wrapper; corrected
independent calibration uses 2%/98% viewport margins and up to2 raster pixels
of anchor segmentation tolerance. Backdrop correction: actual identical blank
ROI before/after RGB RN255→204, Flutter245→196, **both exactly20% darkening
relative to their own actual background**. Fixed-white earlier projected mass
difference was a background calibration issue, not a source backdrop opacity
defect. Per-side actual closed screenshot baseline added; no change to native
product opacity recommended.

Explicit partial source run only: actual iOS RN v2 exact7f8f373e run52004617177
artifact17937570042 SHA `a587fe37b4422e94bdda30685b9f1384a77ba20e83037c23c36e9f32573c8a23`.
First three holds actual before/after state and 9 media hashes verified,
37/23/23 native unique PTS. Later actual slider native footage visibly reaches72
rather than required75 and remains until XCTest teardown. Source run failed;
do not invent endpoint. Partial diagnostics against corrected Swift02ceb28
run52007002434 artifact17935048876, same actual iPhone16Pro/iOS26.2: button
endpoint362×47.67pt exactly but no reliable sustained response; switch visual
48×24pt both, touch bounds +12pt Swift preserve. 13/10 unique switch active pairs,
sampled settle differences65/53ms, not exact timing certification. Rebuild
source with required safe-area context, seven independent gestures first;
separately declared 50ms final native slider hold to improve endpoint delivery,
not matched to old slider gesture.

Flutter sync software half actual candidate32259fe run52012131020 artifact
17937466783 SHA `8a69ebf7dd783002c2fc5c7a7c02674e7727688a7480187b8e9a47d817f59f60`.
All four native state/clip hashes passed; one expand actual Winscope-vs-coded
relative PTS residual102µs exceeds declared100µs and run failed strict gate,
not retroactively widened. Three accepted per-case clock/PTS/bracket clips
compared as partial diagnostics only against RN f71df19 actual source. Native
actual input duration mismatch collapse138/222ms and checkbox deselect351/408ms
blocks direct alignment. Checkbox select direct native clock had9/7 active real
frames and zero acceptable unique worst-case≤25ms pairs because SDK delivery
intervals74/128ms. No exact absolute gesture latency or parity.

Prearmed RN native core benchmark exact `3e4a41b632bcfe758d91c24faacd5b2b95488fb3`
run52011900703 artifact17937615313 SHA
`170f3041e1d980a2db0356107f68c5848ad149b3a4ea9b006633ac5272681ea7`.
Actual SDK ready before recorder; actual gate→DOWN0.46–11.97ms. All4
genuine state and strict native clock/PTS brackets, raw36/58/58/80 spans
5.10/7.10/6.40/7.09s. Native active samples only6/3/4/5 and SDK enqueue
acceptance intervals51–350ms, so no dense timing or parity. Prearmed,
direct async and sync are separate actual input profiles.

Totals across exact comparison reports: 50 case-pair attempts from fully green
source/candidate capture runs (44 measured partial, 6 no sustained response),
plus6 explicitly partial-run diagnostic pairs (5 measured partial,1 no
sustained response). No certified frame parity; counts are repeated exact
revisions/cases, not distinct families.

## Actual same-platform iOS cadence comparison after Swift physical repair

Actual pinned RN cadence source harness `adfd59f4cb034ba5250f99a69c41df46091d9539`
run [52004604779](https://github.com/rsmp15/span/actions/runs/52004604779),
artifact17936989349 SHA `bbab980789006c792ef27873a8731c8904e5d9926aa8792f9dd854824ab8879a`.
Actual Swift physical repair02134d21 (artifact17934253366, above). Same
iPhone16Pro/iOS26.2, 1206×2622, genuine original native raw PTS and all16
witness phases each of eight clips. Actual comparison exact
`1e5dba1f52ab7b7b8e2ca498a519fa61963018d6` run
[52014231757](https://github.com/rsmp15/span/actions/runs/52014231757),
artifact17938211322 SHA `9df9528acb7be66aab311da50cc099091edc620a8a43251a5761463ddf6e13d6`.

| Case | Actual native PTS RN/Swift | Unique paired active frames | Observed settle after visual response RN/Swift (ms) | Max active gap RN/Swift (ms) |
|---|---:|---:|---:|---:|
| Accordion expand |293/155|5|160/138.3|73.3/41.7|
| Accordion collapse |178/131|5|95/148.3|66.7/30|
| Checkbox select |216/153|8|206.7/63.3|125/30|
| Checkbox deselect |247/143|22|385/438.3|70/30|

Exact matched accordion geometry: gesture362×51.33pt, actual colored
tile338×96pt, actual follower center201↔313pt. Native Swift intermediate
layout now genuinely visible (previous actual jump). Checkbox visual
24.192×24.192pt RN vs23.874×23.874pt Swift, preserve larger native touch
target36pt. All four cases measured partial, no certified parity. Actual
capture witness phase diversity is not dense component coverage; reference
gaps large; no matched SDK clock on iOS. Onset-relative observed samples
are not absolute gesture latency and must not drive empirical retiming
without source-backed evidence. No interpolation or synthetic frames.

Cumulative 54 fully-green case-pair attempts: 48 measured partial,6 no
reliable sustained response; plus6 failed-run explicitly partial diagnostics
(5 measured partial,1 no reliable response), **zero certified parity**.
Counts repeat revisions/cases, not distinct component families.

## Actual matched Android prearmed device-clock comparisons

Exact Kotlin prearmed harness943e5cb1d3c320363fd94501bf2e20a3294bcbbb
(product c34e7943c63f4df9787bb3eae95d6ccf00dbe309) run52014297424
artifact17938885202 SHA `fef13f1cc67c46b93b3e439dc2085ecb10fb209af51c2e5a4b68949b6dc94454`;
all four actual native state, quality, clock-bracket and twelve media hashes;
51/70/71/77 actual PTS. Same actual source prearmed RN3e4a41b (above).
Flutter prearmed candidate b706af9a1cf7197c150918f8303938e3aca86796
run52013389572 artifact17937358849 SHA
`1dcac61f91313103fa1e447cd772d432ed4f3fb1781c9428b5a970064c1a39e1`.
All four actual state/12 hashes; expansion and checkbox select fail strict
actual native frame clock bracket, not rerated. Collapse and deselect only
are separate accepted-case diagnostic comparisons.

Actual assessment exact `c8576d0bf8c8e8dadc42c7f5071c2ca9f972019c` run
[52015830503](https://github.com/rsmp15/span/actions/runs/52015830503),
artifact17938801337 SHA `a02d76a7db4a603cca29158ee02fb35a417f231090add8b58edd5f02e8d1b2ab`.
All four Kotlin measured partial, Flutter two explicit failed-run diagnostic
partial. Direct native clock comparison refused Kotlin expand/collapse
because actual SDK DOWN→UP durations RN51/91ms vs Kotlin105/50ms. Kotlin
checkbox select/deselect direct actual active samples4/4 and7/8 but **zero**
unique worst-case≤25ms frame pairs (native acceptance uncertainty + sparse
samples). Flutter collapse actual times91/89.6ms, direct actual4/2 samples,
zero worst-case pairs; deselect349.7/599.6ms mismatch. Onset-relative only
1–2 sparse unique pairs, no exact timing inference. Kotlin colored tile
346.67×96 vs345.14×96dp; follower endpoints RN208.34↔319.62 vs
Kotlin206.86↔319.26dp. Flutter collapse closely matches actual tile and
follower endpoints. Preserve larger native touch target.

Cumulative **58 fully-green case-pair attempts**,52 measured partial,
6 no reliable response; plus8 explicitly failed-run qualifying diagnostics,
7 measured partial,1 no reliable response. Zero certified parity.

## Further actual source capture blockers

Android RN v2 corrected actual provider b85585dd715b7eb6ab339a35b41d9c79744234f2
run52010733032 artifact17937044701 SHA
`41ea75ab2ad7693de3f987815953cd1491b2069ebdec0ac3742a3bf881eb2e98`.
All eight received clips and paired screenshots hash verified; Button/Switch
and actual Select open pass strict clock/state, Tabs both and Select choose
state passed but strict raw quality failed. Slider increase actual endpoint60
(not75) despite23 SDK accepted MOVE calls and declared50ms final dwell;
decrease before state therefore missing. No all-dataset green source.
iOS source provider repair ca338d91 queued job cancelled before any steps;
one exact retry only, no paid or local runner.

MIT beUI gesture source exactce7f8da2506f14a26cb0532d8e497054cca3368b
run52010301514 artifact17938236858 SHA
`ae00e82d66cf9f08eff18c89b492e39ae34455f14bcb3689128bba9f034c326e`.
Actual sortable first→last order28 original PTS and card Selected16 original
PTS passed. Deck/List expected full swipe not observed. Actual failure XML
shows List revealed Archive/Delete and still state Ready, not removed.
Source exact threshold max(actionWidth+64,rowWidth×.55); retry same verified
APK with separately declared actual 12 native MOVE sequence and 150ms final
dwell, not same timing. Prior Flutter gesture raw valid state/clip hashes
but old manifest list lacks per-case full theme/reduce/sdk metadata;
comparator correctly stopped and no fabricated normalization. Requested
actual recapture complete metadata. Separate actual source/candidate
comparisons only after exact proven artifacts.

## Modal segmentation correction

Initial actual eight Kotlin popup comparisons emitted per-case files before
later independent Flutter old gesture metadata loader failure in
run52015684657 artifact17937563582 SHA
`fec62aea0b35b5834e6a06e5eb50f76ae3a2e0f32327edec613d47dacc5d109b`.
Whole comparator red, not counted above. Actual bright panel centroid
old Kotlin y508.7dp vs RN456.96dp, verified real native modal window offset.
Revised native Kotlin cutout/controller source149fb5f2 actual
run52014879233 artifact17938351668, actual wrapper [53,979,1026,1421]
vs RN[53,980,1028,1421], source window now full device dimensions.
Old white color mask could incorrectly identify a bright closed page
as a huge panel. Add independent actual blank backdrop darkening gate
(4% own closed PNG luminance) for bright-panel silhouette; when brightness
separation unavailable, report no geometry, not a fictitious giant panel.
Rerun old and revised exact sources with corrected independent ROI.

## Corrected actual modal and Kotlin gesture evidence

Backdrop-gated exact assessment `aa04b60ce461c7c686d9b440bfa6eb6c681b869e`
run [52016689727](https://github.com/rsmp15/span/actions/runs/52016689727),
artifact17939115747 SHA `ef4702edeae5d21b52b58e60587465fe1a7ab607c8028bab9dc5eb3769a30dbf`.
Sixteen fully verified source/candidate old/revised Kotlin popup cases,
14 measured partial and 2 menu-select lacking reliable sustained visual
response. Actual old→new native modal silhouette center y508.728→456.723dp
against same RN456.960dp, absolute error51.768→0.237dp; RN width371.609
vs latest370.847dp, h168.151 vs168.532dp. Independent actual backdrop 20%
darkening both; closed white page excluded from panel mask. Gesture geometry
actual full dialog panel now matches within sub-dp. Latest open/short/long
3/5/8 unique onset-relative native pairs, observed settle difference421/254/
124ms, sparse samples not exact curve or timing. Source-driven window cutout
placement change verified, no empirical timing retune.

Same report two explicitly failed-source MIT gesture diagnostics against
Kotlin03628b41 archived actual native source product: native sortable label
tracking (actual before-image glyph template, confidence≥.75) source end
y301.143dp vs Kotlin296.571dp (−4.57dp), 16 unique pairs. Card actual blue
outline source373.33×102.88 vs Kotlin370.29×97.56dp (5 unique pairs);
source-native row border layout and outside card outline correction staged
by Kotlin, not certified motion timing.

Cumulative **74 fully-green case-pair attempts** (66 partial,8 no reliable
sustained response), plus10 explicitly failed-run diagnostics (9 measured
partial,1 no reliable response). These are revisions/cases, not distinct
families. Zero certified frame parity.

Centered actual Flutter dialog exact1cd9068501b4b053d69b6796bffc8339872be814
run52015896201 artifact17939110423 SHA
`02f0b1533a4e3d639350ef6ba6b02f914756679afc71b5e147caf0a85bff42dc`,
actual 3 state/9 media hashes, actual panel native bounds [53,980,1028,1421]
exact source RN. Separate matched 3-case corrected backdrop comparison
pending; sparse raw5/22/13. Old actual capture preserved.

## Layout measurement instrument limitation; no substitute for presentation

Actual source native Reanimated frame-callback/layout trace exact
916f6dbc940ebfe04cce07e6a917fd07bc0e4b44 run52013686423,
artifact17939315394 SHA
`5bdb939008a0f28c0987584e9d544c5d087d8fe34f2ed0480575f432e73dd0e1`.
Expansion actual147 UI-runtime native observations, median16.667ms, zero
missing measure callbacks, follower +112dp independently verified by
actual paired PNG. But measured first-item height53.714→165.714dp and
follower native pageY201.905→313.905dp had only endpoints, zero intermediate
measured geometry, even with16.7ms neighboring observed callbacks.
Collapse actual expected state did not occur; trace export showed unchanged
expanded native coordinates. Earlier actual source renderer videos show
intermediate motion, so this measure() callback reads target/layout geometry
rather than a verified presentation-coordinate trace for this fixture.
Do not compare traces as pixel motion, infer source animation failure, or
tune native ports to these measurements.

One bounded official renderer-pixel streaming probe exact539c6e07104834d9ef77da3b51a93aee5eff5a2e
uses unchanged verified source APK, token-protected local Android emulator
host `streamScreenshot`, actual RGB888 bytes, native emulator sequence and
estimated host frame epoch timestamp; no guest input clock equivalence,
no video synthesis, abort sparse/unavailable. Distinct from target-layout
trace; source actual pixels only.

## Android v2 final-position delivery diagnostic

Actual source existing APK17937551933, new exact prearmed SDK capture
bae3c1b736219be6940dce17b51277fe15ad0830 run52016931657
artifact17938881683 SHA `fe2d8ad92059639c880b6bf6ce0c36aa559a3ce43fb7e3f4f17752e726e1e2b7`.
Actual seven independent Button/Switch/Tabs/Select cases pass strict state/
absolute frame clock/bracket/sample gates, original raw PTS76/75/43/92/84/
96/97; all24 media hashes including failed slider checked. Source real
slider `Gesture.Pan().runOnJS(true)` updates on real MOVE translation;
distinct requested800ms synchronous profile actual elapsed970ms, 15 accepted
real MOVE invocations and actual final-coordinate hold200ms after last SDK
processing return; still actual final state70 (required75), 89 raw PTS
clock verified but endpoint failed. Decrease before missing. No target
tolerance changes or replacement by a tap. Native existing source exact
full1080×2400 ADB recapture separate (ea3bd287) to match archived full
Flutter and Kotlin v2 source variants; no claim matched clock.

## Actual centered Flutter native modal comparison

Exact assessment `692692e7c07f5d14188ad5da3be7e2b44635ea02` run
[52018114371](https://github.com/rsmp15/span/actions/runs/52018114371),
artifact17939482169 SHA `383f30552af60278320fcf948149b5909f321a9f7f4f8c05e986faf95801dcd9`.
Actual backdrop-gated Flutter silhouette center y456.761 vs RN456.960dp,
error−0.199dp (old +13.71). Native wrapper exactly source; actual visible
mask width369.704 vs371.609 and height167.007 vs168.151dp, small paint
edge differences. Actual backdrop relative20% both. Open raw5 no reliable
sustained response; short6 and long4 unique native pairs measured partial.
No timing certification. Cumulative 77 fully-green case-pair attempts,
68 measured partial/9 no reliable sustained response; zero parity certified.

## Actual full original Android v2 source, independent native endpoint PNGs

Exact native full original ADB source recapture ea3bd2874e4c8410a152f3d24256c62c0f25ee45
run52017502930 artifact17938907091 SHA
`9d361365f33c5d7e381838b5ac0a736f9774bfb9f7ecb57a0dd01ca0369c33ff`.
Actual seven source Button/Switch/Tabs/Select state screenshot/raw hashes
(21/21), raw8/9/12/11/11/24/13. Source Slider25→60 actual state failed
required75, decrease unavailable; full source run terminal red. Actual
candidate exact Flutter05d632 artifact17934080745 and Kotlin7ccc artifact17935006211
same actual full raster and seven actual state screenshot/raw hash assertions.
Explicit partial-source assessment exact648513202b9be66d4bb97a21da07ed8399576bd8
run [52018220836](https://github.com/rsmp15/span/actions/runs/52018220836),
artifact17938853921 SHA `a9e4fd79e2f756fe7ef67f23d66ac1aaceead4308b48958fc8b60ff0d735e238`:
all14 lacked reliable sustained visual response/settle. Actual source movie
last switch/tab samples still old selection despite actual after native PNG
and XML proven state. Do not infer source visual trajectory from raw absent
transition; no manufactured frame PTS or timing score.

Separate **actual native static endpoint PNG** measurements (no temporal
information) reproducible in `measure_v2_static_endpoints.py`, exact
generated results `evidence-v2-static-endpoints.json` (3 immutable archive
SHA and every actual PNG SHA checked). Source selected switch visible
48×24dp, Kotlin exact, Flutter47.619×24dp. Normal Button source371.429×48,
Flutter exact, Kotlin371.048×48. Tab long source visible111.619×32dp,
Flutter115.048×32, Kotlin113.524×30.095; cumulative fixture top offsets
~4–6dp. Actual source Select option x32.381..379.810dp, Flutter32..379.429
matching source12dp content inset. Kotlin20.190..391.238dp (missing inset);
source trigger-bottom→option-top20.190dp vs Flutter19.81 and Kotlin8dp
(missing12dp vertical content padding). Actionable source-backed native
Select layout correction sent Kotlin; touch targets preserved, no empirical
timing fit. Static screenshot geometry is explicitly **not** movie frame
parity. Cumulative 24 failed-run diagnostic attempts: 9 measured partial,
15 no reliable visual response. Counts across repeated revisions.

## Genuine MIT source gestures and bounded renderer probe conclusion

Unchanged verified MIT source APK recapture exact8365fd51182f25262b9df4fa0c6f4ea31d9f19a9
run52015589892 GREEN artifact17939432646 SHA
`5012e61e0d418e9997d708d1ea37748bf78c18ba737533c1c6f586c224c03488`.
All four true native states and12/12 original media hashes independently
verified; actual raw31/38/28/17 frames. Deck/List original source input
profile failed; new separately declared 12 actual ADB MOVE+150ms final
dwell obtains real Liked Maya and Delete Inspect data flow states. Actual
host elapsed4063/3072ms versus old nominal500ms; **not matching gesture
timing**. Actual Sort/Card still original matched input (nominal930/0),
new all-source-green dataset. Compare Deck/List endpoint semantic geometry
only, explicitly reject temporal profile mismatch.

Bounded official actual emulator renderer pixel probe exact539c6e0 run
52017933968 failure artifact17939541203 SHA
`04e96bbc3344fbf9e59053d688cf3b99da282b9738f4fbacacd6ace4f6802922`.
Actual source native APK verified, emulator booted and client SDK bundled
proto generated, but exact token-protected local discovery unavailable.
Stopped before any new gesture or pixel stream, zero actual frames.
No unsecured fallback, no retry, no source motion/parity inference.

## All-source-green actual MIT gesture comparisons; revised native geometry

Actual source all four state/12 media hashes genuine stepwise capture above,
compared against original Kotlin03628b41 in exact
`dbcad3edb04cd920e9348bd8b645013e07f59290` run52018910650,
artifact17939322133 SHA `9f19be66880630781b6ea56d6897ed77e98a02b3eea157da877f904976b8ad1c`.
Horizontal cases **UNMATCHED_NOT_SCORED** due actual differing input duration.
Actual verified semantic Deck source300.19×400 vs Kotlin300.19×400.38dp,
List371.43×72 vs371.05×72dp; verified real matching state endpoints only.
Original same-profile Sort/Card15/4 unique active frames measured partial.
Latest source-backed Kotlin geometry revision
b7c31c895f4a80077764cb6bb314142975b1ff48 run52017618149
artifact17939846037 SHA `d624ab802635e5a95921ab9c1e00e75673eb65571f6fe0fcf516c699f768f730`,
6/6 real media hashes, exact source green Sort/Card same gesture variants.
Assessment exact `59b7739943f608cabb26a09f42572056accee921`
run52019096703 artifact17939348135 SHA
`ac8a59010eda08ba535138e7c89c41f7c3c2164914b4b23b32b1aeac5713fdeb`.
Two measured partial with14/5 unique active pairs. Actual row height
62.095 source vs62.476dp and actual tracked label endpoint y301.143 vs302.286dp
(old candidate296.571, error−4.57→+1.14). Card raw last frames insufficient
settled coverage; **independent actual final PNG color silhouette**
source373.333×103.238dp, centerY178.857, projected area1839.04dp²;
old371.048×98.286, centerY177.524, area2060.46;
revised373.333×102.857, centerY178.667, area1845.09dp².
Exact source-backed outside outline geometry repair, actual width exact,
height−0.381dp, center−0.190dp, projected marker area +0.33%. PNG hashes
source5ff814c79a7628d355fd81e4a1253f86012841f66abab2cf1e2fe949d6ddbb03,
old13396d4e8718d2809add2b113fbaec716913e0d5ee27b9b352afda9b3a1bc644,
new583153ead30fe8706c5c01f5193e2993a70745f5790cb90ebbb03a198a9b3051.
Real color-geometry projection only, not full-pixel equality or timing.

Cumulative **81 fully-green scored-attempted case pairs** (72 measured partial,
9 no reliable sustained response) plus2 explicitly mismatched profiles
not scored; and24 failed-run diagnostics (9 measured partial,15 no sustained).
Zero certified motion parity.

## Actual pinned RN Toast source partial and separate long-swipe recovery

Original actual source exact2592778d562c3ae743f2c1bc614d6e4f0f65994e run52015194540
artifact17940046721 SHA `73121c38959bb60516ed9b9cfc079a7ad5c96a91490eb5dda4ed143d7d2a58fc`.
Actual first/second/third stack states and short20dp return complete, 12
media hashes verified, raw21/20/18/11. Long actual70dp swipe left actual
source stack unchanged all3, later actions/timer not attempted. Source
visible front title actual native y210..273px, original center→57px
crosses system status area. Pinned source real static-view pan and
dismiss threshold50dp/500dp/s; no source mutation. Reuse exact actual
native assembly APK17940095019 for separate actual stepwise12 MOVE+150ms
final dwell from independently observed front description lower interior
(avoid original system area). Exact recapture14a7134d, current actual
input profile explicitly distinct and any recovery via actual Dismiss
third tap separately logged, never called successful swipe. Kotlin
c8986930 actual native8 run52015693836 artifact17938303854 passed states,
24 media hashes/timed actual visible screenshot. Actual first4 separate
partial-source diagnostics queued, no claim all-source-set or timing parity.

New actual distinct MIT source controls fixture0518dd13ccf1025534bd7c47e5e2b99f05b2a37c
uses actual source RadioGroup/Switch/RangeSlider/Tabs, native 8-case full
8Mbps profile matched to Flutter candidate. Source RangeSlider real worklet
moveTo(localX) not HeroUI source JS translation; do not conflate source
drag results. Source action controls native fixture26727dda separate;
actual source/candidate artifacts required before comparison.

## Actual Toast source/candidate partial geometry and source full-state repair

Exact first4 explicit failed-source native comparison e99822bb3303b422aab2fe360469d074f503e3d0
run52019986377 artifact17939658242 SHA
`25f29d5058d25f0fb85c3d213fd9b392d3e56d05638178dfea20764c11d246ed`.
All4 measured partial, active unique1/4/4/4; source/candidate stack text
semantic widths differ substantially because RN text flexes within row and
candidate semantics capture actual glyph region. These are not visual card
widths. Actual source stack third after PNG shows three distinct front and
rear layers, native label y210/238/266 and x74/88/102px. Actual old Kotlin
stack screenshot lacks separate third visible layer; source inspect
`HeroToastStack.kt` depth>0 offset10 and scale.97 constant for all rear
cards, unlike source actual progressive depth. Source native default
`Toast.Action` chooses tertiary button, actual dark action label, vs Kotlin
Secondary actual bright blue action. Source CSS light overlay shadow exact
0 2px8px rgba(0,0,0,.02), 0 −6px12px .01, 0 14px28px .03 vs native
8dp elevation heavy dark; actual sample y400 x515..565 median luminance
source243 vs old Kotlin214. Sent concrete source-backed fidelity corrections
to Kotlin, not timing retuning. Title source CSS font-medium and Kotlin
already FontWeight.Medium; no arbitrary empirical font change proposed.

Actual unchanged source APK recapture exact
`14a7134dcb281fb837d743932386a3274aa2d451`
run [52019878585](https://github.com/rsmp15/span/actions/runs/52019878585),
artifact17940750230 SHA `3cc42e0412dd9c30d2fe526d555e8006de91999604b00d322fb06d4423e3ff86`.
**All8 genuine actual source state cases green**, no recovery substitutions,
24 original raw/PNG hashes plus native timed-visible screenshot and actual
per-command receipt hash independently verified, raw31/26/19/27/33/7/8/28.
Actual long contact lower front description [380,324]→[380,140], real12 MOVE
and150ms final dwell, actual host2183ms vs original nominal350, clearly
unmatched for temporal scoring. Actual second/first action dismissals and
source default4000 timer real visible witness and callbacks completed.
Seven original-profile cases plus1 explicit duration-mismatch endpoint
comparison pending. Source state success not timing certification.

Cumulative before next report:81 fully-green scored-attempted native case pairs
(72 partial,9 no reliable response),2 unmatched-profile endpoints,28 explicit
failed-source diagnostics (13 measured partial,15 no reliable response).
Zero certified frame parity.

## Actual full-state source Toast comparison

Exact `72313fa46270dd944127fff8736cbc5f5f3f6f88` run52020734286
artifact17940581253 SHA `a9a2b29f009a55398e832485bb1c569450e62428e2ad82748ea3d8731c7e31c4`.
All source and Kotlin state datasets native green. 6 measured partial
(show, stack second/third, short return, first action, timer), 1 second action
no reliable sustained response, 1 long separately declared actual duration
UNMATCHED_NOT_SCORED. Actual timer onset-relative visual response settle
source4092ms vs Kotlin4244ms, actual active sample gaps up to2258/2852ms;
not exact timer duration or animation timing. Real timed-visible PNG and
actual source/candidate callbacks independently verified.
Cumulative **88 green-source/candidate matched attempts** (78 measured
partial,10 no sustained),3 profile-mismatched state endpoints not scored;
28 explicit failed-run diagnostics (13 measured partial,15 no reliable
response). Zero certified frame parity.

## Actual gesture travel check and genuine source action full-state recapture

Flutter per-case actual gesture metadata b23ed6 run52016685709
artifact17940721683 SHA `0625f572f5e7472facc24db694524e45aa223c48c2d5220105ad64c1f47cdb0f`
verified all4 actual state/order and12/12 media hashes. Old Flutter Sort
native actual vertical gesture travel460px, source380px at density2.625,
30.48dp displacement mismatch despite nominal930ms. New exact comparator
gate8d368085a34d030e84ef4e652e238a410ffd12da requires actual displacement
vector agreement within4dp for declared drag profiles, in addition to
duration, source/variant/raster/state and other gates. Old Flutter Deck/List
actual duration mismatch and Sort actual travel mismatch cannot be temporally
scored; actual state endpoint proof retained. New source-matched Flutter
capture6d41ddb exact native input geometry/stepwise defined but achieved
actual duration still matters. Genuine static review contact sheets now
show at most6 deterministic unique pairs per ROI with actual raw PTS and
visual-response relative labels, common display scale, no synthetic frames;
numeric per-pair CSV remains complete.

MIT action source initial exact26727dd run52016280110 artifact17938939828
SHA `a979767d36c731fa327fe753c41072d200cf0f0995217301832898e77d5e3b07`
actual8 state/24 media hashes completed. Like/Upvote not attempted because
actual native Android accessibility appended the count to explicit label,
`128, Like, 128` and `412, Upvote, 412` observed in genuine XML. No source
product mutation or inferred gesture. Same exact verified native source APK
recaptured using observed labels and native full1080×2400/8Mbps profile,
exact `d7a0c0665f2b90c450f853c1707e35bc66a9cd4f` run52020943833
artifact17941140056 SHA `63a8737431ec14a3c5c5e00c57f84b3bd3e89371958e324c532309a8ebfc5355`.
All10 actual source states and30 media hashes independently verified,
raw23/22/17/32/24/18/22/20/18/20. Real clipboard write/read verified in
source actual callback. Actual Flutter matched full candidate da167398
run52016783434 artifact17937894946 SHA
`33e0b6ce2a5ab7e03d43a28cbe1d8627bdc8b286d077dcfde647cfc2d29f93c2`,
all10 actual state/30 media hashes. Independent visible control color/
state ROI comparisons queued, no timing parity assumption.

Flutter distinct MIT source controls candidate exact6a21b5cd8b1f4ca085419741cdbd67ff294f18d8
run52019350612 artifact17940286588 SHA
`2dde54f5d3940c5bca639e71eb3f1cd8d62071efa7e44a297549551dd9c037bb`,
all8 real state/24 media hashes, actual full1080×2400/8Mbps and genuine
nominal400ms slider25→75→25, eight native PTS13/20/16/20/20/21/18/19.
Actual source separate MIT native run0518dd pending, not HeroUI control
source substitute.

## Actual Flutter action and old gesture comparisons

Exact 8d368085a34d030e84ef4e652e238a410ffd12da run52021459147,
artifact17940018111 SHA `4950730ada146f7ff98fb7d972b7121639541aa13551903323a06153cd0c1b74`.
Original Flutter b23ed6 has independently verified states. Deck/List duration
mismatch; Sort actual displacement144.76 vs175.24dp mismatch; all three
UNMATCHED_NOT_SCORED. Deck and List semantic width/height exact300.19×400
and371.43×72dp. Matched Card no reliable sustained response (17 vs7 actual
PTS, gap1158/1128ms). Actual raw endpoint color extent373.33×102.88 vs
371.43×101.31dp, not full pixel equality. New exact stepwise capture pending.

Actual source/candidate full10-state action comparison exact
`e6598c334673e8ea1d86745d5dd0466d221a11ee` run52021690409,
artifact17941011723 SHA `7bd558e5925d1b016c272743edbaea412a959f8408b79d36fc602cc3290d18e9`.
All10 measured partial,19 actual paired-frame contact sheets, zero certified.
Raw actual source/Flutter counts23/20,22/12,17/10,32/22,24/14,18/10,
22/16,20/10,18/19,20/13. Actual source accessibility heights36/40/44dp
vs Flutter48dp, preserve touch usability; separately painted Button height
39.47 vs39.95dp; Like rose icon16.06×14.86 vs16.45×14.40dp; Bell red badge
16.09×16.09 vs16.09×15.92dp (170.3 vs150.5dp²). Bookmark/Lock broad blue
marker areas differ73/79 vs585/623dp²; source color mask spans control,
not exact glyph. Copy last raw green marker19 vs0dp² may be different timer
phase; do not infer motion defect or retune from sparse raw. Source genuine
clipboard callback confirmed independently. Unique actual pairs2–8 per
feature, no matching native input clock and gaps too large for exact timing.

Cumulative **99 green-source/candidate matched case attempts** (88 measured
partial,11 no reliable response),6 explicit mismatched profiles not scored,
28 failed-run diagnostic pairs (13 measured partial,15 no reliable response).
Counts repeat exact revisions/cases. Zero certified frame parity.

Actual independent hash-verified AFTER PNG action color clarification:
RN Bookmark/Lock interior plain pixels RGB(229,243,254), Flutter
(229,236,254); glyph dominant actual RGB(2,133,247) exact both.
Flutter Lock exterior actual RGB(254,247,255), source exterior white255;
primary/10 overlay composites to exactly observed difference. This is a
fixture backing-color difference rather than a glyph motion defect; the
broad blue-area raw mask must not be used to infer exact glyph paint.
Source native Bookmark after SHA d3061c28bc145f51203da88927865f21ba13a38a1879baea9123755c1561eb5c,
Flutter 7bb9284b7ab7b66772a82e8e2ac4f7a102791155bea1898f22bff5f1d28614d2,
source Lock efa9a89e0a72cdee86e785a443ca5eb91062411e6fed283de0e4e5d0f8b95caa,
Flutter 914638f90d77695e3c73a100f43c2275f34fbeb237e8ce581102e4434ecb4cb0.
Actual before/after PNG review sheets added separately: exact SHA of each
endpoint PNG verified, same viewport crop and common display scale, no
movie timestamp or temporal inference from endpoint screenshots.

Actual separate MIT source controls all8 GREEN exact0518dd13ccf1025534bd7c47e5e2b99f05b2a37c
run52019334748 artifact17941026074 SHA `539a9673130a8c9156de61c20ee2086ff6ef70f51401b62304c56eada0a0d37e`.
Verified 24/24 actual media hashes, full native state evidence Radio A↔B,
Switch Off↔On, actual real 400ms slider drag x310↔771, 25↔75,
Tabs Short↔Longer tab. Actual raw19/24/26/23/20/23/23/21 PTS.
This is separate pinned MIT worklet source, not the HeroUI JS slider
reference whose actual state endpoint remains unverified. Candidate exact
6a21b5cd8 already green; eight same-family comparisons pending.

Actual full-state MIT source/control matched report exact
`c5aa21379b4a8c52fbba264c5210e0dcb9e37c86` run52022503012,
artifact17940887405 SHA `7a7c5fe9546ff9b9b4bf8d8aa86e56af6a1a05c22bd695d01ed28b4a10d7aa8f`.
All8 measured partial,8 hash-verified actual native before/after review
sheets (static, no movie PTS),14 actual paired movie ROI review sheets.
Source/candidate raw counts19/13,24/20,26/16,23/20,20/20,23/21,23/18,21/19.
Radio selected actual dot7.61×7.64 vs7.99×8.03dp, visible ring extent
19.39×19.49 vs19.39×20.26. Switch actual colored track47.79×28.19 vs
47.41×28.19dp, centerY183.06 vs193.65 due 48dp native touch row vs source
28dp. Preserve touch usability; visible extent distinguished. Actual real
400ms stepped RangeSlider both directions have identical175.62dp input
travel and actual25↔75 endpoints. Measured actual thumb x293.564 vs293.383
and117.844 vs117.664 (−0.18dp), height24 vs23.77dp; y+4.64dp due 48dp
vs40 row. Nine/eight unique frame pairs, no reliable refresh curve or
native input-clock alignment. Tabs visible pill96.11×31.79 vs95.73×32.17dp,
return62.93 vs62.55dp width. No empirical timing retune.

Cumulative **107 fully-green matched case attempts** (96 measured partial,
11 no reliable sustained response),6 explicit profile-mismatched endpoint
cases,28 failed-run diagnostics (13 partial,15 no reliable response).
Counts repeat exact revisions/cases. **Zero certified frame parity.**

Exact revised Flutter same-stepwise actual profile6d41ddb2523b9fc10f72337281b25f144f2afea9
run52021342294 GREEN artifact17941171587 SHA `e4fa1b275966c8407feb43caac6e1af60b05dabeec0d146662fc5f5ce2435763`.
Verified 12/12 actual raw/PNG hashes and all four native state callbacks,
original raw21/37/29/8 PTS. Actual horizontal host command duration2628/2529ms
vs RN4063/3072, despite same twelve native motion event commands and scheduled
waits; physical displacement matches, but actual duration still unmatched.
Sort real 380px vertical input matches source and actual order first→last;
nominal930ms original input profile, actual host2371ms not native delivery.
Card real matched tap. Exact comparison next; no timing parity claim.

Actual revised Flutter same-stepwise report exact
`c2d429b6b163d4737e2edf36ce4882beea5e0c69` run52022762246,
artifact17941340797 SHA `743cfbda7b5e1be74975919467bcc4a597cc00c070b54fffc5fd4f3dede59f77`.
Deck/List actual descriptor and state match, exact actual geometry and travel
(280/−312.38dp), but actual duration still unmatched. Sort actual displacement
144.762dp both and same native first→last row order, 12 unique genuine partial
pairs. Actual source row height62.095 vs59.810dp and tracked label final
centerY301.143 vs294.857dp (−6.286dp). Source CSS border1 contributes to layout,
propose source-backed +2dp row correction and no arbitrary timing fit. Card
3 actual paired samples partial; raw outline source373.33×102.88 vs371.43×101.31dp,
source outline extends beyond root. Four actual static endpoint review sheets
and four actual paired frame sheets, no certified timing. Cumulative **109
matched native case attempts (98 measured partial,11 no reliable response),
8 unmatched endpoint profiles,28 failed-run diagnostics**. Zero parity certified.

Kotlin corrected Select exact80897e standard native full133 job green, but
capture gate small viewport source placement flipped above correctly.
Actual separate diagnostic artifact17939827652 SHA
`f06d206c5a3a61e1fdb93fa576cd9a3c0027d0e18c50c5dfb69aad71aee4a46e`:
actual trigger [20,483,300,531], popup[20,355,300,475], option rows y367..415
and415..463. 12dp horizontal inset,48dp height, nearest row gap20dp from
trigger top, actual Closed One→Open→Closed Two. Overall run failure retained,
not counted as matched. Full same-raster exact SDK capture pending.

## Corrected Kotlin Select exact matched-profile static geometry

Immutable product80897e302a349e3d28e2319f9975aecc1eaa4cff actual native full
catalog gate passed; separate exact capture3c7ed7ad988481130b33e14c16cfc0171cb29561
run52022680553 GREEN artifact17940604039 SHA
`b3cc491f524b1a3ee151c61104f376c853da2ff98a7c45aba0732ba23d68cd2f`.
Physical1080×2400, density2.625. All3 actual PNG hashes independently
verified, actual Closed One→open→Closed Two. Exact RN native full Select
state cases from failed broader v2 source run52017502930 artifact17938907091
SHA `9d361365f33c5d7e381838b5ac0a736f9774bfb9f7ecb57a0dd01ca0369c33ff`,
4 actual before/after PNG hashes verified. Actual source RN trigger
[53,1270,1028,1396], option1[85,1449,997,1575], option2[85,1575,997,1701].
Kotlin corrected trigger[53,1255,1027,1381], option1[85,1434,995,1561],
option2[85,1561,995,1687]. Relative below anchor gap53px=20.190dp exact both;
left inset32px both, right31/32px (0.381dp); row126/126 vs127/126px,
zero inter-row gap. Absolute y offset−15px (−5.714dp) reflects cumulative
fixture text/section geometry, not popup anchor/offset. Prior old Kotlin
missing12dp content vertical inset repaired. Actual static PNG/XML/state
endpoint comparison only, source broad v2 failure retained, not a raw frame
score and not included in green matched count. Native gallery separate.

Revised Kotlin native Toast product exact9a19cbaec2e3d898142605778bc72fe941c72581
run52023290909 all8 native states GREEN, raw artifact17941039420 SHA
`7f36ea6e033bcb178331fe89435f7aabac5142378c0a2573accab833b44f2162`.
Independent all24 raw/PNG hashes, original raw29/21/24/16/19/6/6/25 PTS.
Actual source/new third-stack static native screenshot median luminance strip
x515..564, y..y+3: y370 246/253, y400 243/253, y420 241/252, y450 248/255,
y480 252/255. New actual three distinct rear shadow dips, unlike old two;
geometry source-backed progressive depth repaired. Current native shadow
approximation now too faint and short spread vs source, no pixel-perfect
claim. Actual native source/new selected action dominant background RGB
(235,235,236) and glyph(24,24,27) exact both, old bright blue fixed. Source
CSS multilayer shadow and native elevation differ; no sparse timing tune.
Actual same full raster/state comparison queued, long duration mismatch
still explicitly not scored.

Revised genuine native Toast comparator exact
`6a6ae9d7d04d459d8e703b2c91dac78f8e1a839c` run52024874128,
artifact17942235998 SHA `4da88275afc716500b5ada51cfeabd0b238172aad2836b264d9f18eb9dba5c1d`.
Four measured partial (first show, stack second/third, short return;
unique actual pairs1/5/6/4), long actual duration mismatch, both action
cases and timer actual state-confirmed but no reliable raw sustained
response. 8 actual hash-verified static native endpoint sheets plus8
actual paired-frame ROI sheets. Observed visual-response settle differences
138/74/219/181ms reflect sparse/differing active samples, not native input
latency or exact timing; do not retune. Revised actual progressive layer
geometry and exact source tertiary action colors verified above, current
native shadow still faint/narrow vs source CSS approximation.

Cumulative **116 state-green matched native case attempts** (102 measured
partial,14 no reliable sustained raw response); 9 explicit unmatched
profiles and28 failed-run diagnostic pairs (13 measured partial,15 no
reliable response). Repeated variants and revisions, not unique families.
**Zero certified frame parity.**

## Bounded final native Toast contrast and retained rear layout reserve

Exact Kotlin c455b963ac5ed5921b2c4d0840d1948813356ad2 run52024889182
native source/reference GREEN artifact17941837719 SHA
`cf7d023bbdf12547d62270f88f11ff5c9acfd250ee53dd947a2534b5c97b4b6e`.
Independently verified all24 original media hashes, all8 genuine state
labels, original raw33/15/29/26/13/11/8/32 PTS. Separate true gallery
artifact17942750487 SHA `186f64e1ef9463847f95a799d9bdae68dcb5ac2a7bcf5b551c09db58ca587cd0`,
not matched source fixture. Source RN actual archive reverified24/24 media.
Actual native third-stack after PNG source SHA
12a6a2091a3071e6b430387377a0137bb24f436eecc6ed825c517b1b2cf4d220,
final Kotlin b43ded1137383b8652586d06dacb08f927f249a56cf33162fd172ab1707fbade.
Independent center strip x515..564, each y..y+3 median RGB grayscale:
source actual troughs y367–369=245,395–400=243,418–419=240;
final Kotlin y371–372=240,395–396=240,418–419=239.
Three rear-depth geometric bands distinct; trough positions within5px
(~1.90dp) and contrast minima slightly darker1–5 luminance units. Same
coordinate y370/400/420 source246/243/241, Kotlin247/246/242. Wider
falloff remains narrower: y450 source248 vs254, y480252 vs255; not exact
CSS multilayer shadow. Actual dominant tertiary action backing RGB
(235,235,236) and glyph(24,24,27) exact source and port. No timing retune.
Final same-source comparison queued, source long swipe duration2183ms
vs candidate350ms remains explicit no temporal score.

Final contrast exact report `03e0282c29b5f463e43aae15aeb528a67131181b`
run52026440132 GREEN artifact17942946283 SHA
`da20f2c868334ca1e35682190e5759e0df0a54d311884590604aec6e6515fc1f`.
Five measured partial (show, stack second/third, short return, timer),
actual unique pairs1/4/7/6/9; two action state cases no reliable sustained
raw trajectory, long swipe actual duration mismatch explicitly not scored.
Eight actual native static endpoint and ten actual paired-frame ROI sheets.
Timer first-observed response-relative settle4092.244 vs4079.855ms (difference
12.389ms), nine actual unique pair samples but sparse gaps preclude exact
input-clock or settle timing. No further tuning based on sparse samples.

Cumulative **123 state-green matched native case attempts** (107 measured
partial,16 no reliable sustained response);10 profile-mismatched endpoints,
28 failed-run diagnostics (13 measured partial,15 no reliable response).
Repeated revisions and variants, not unique source families. **Zero certified
frame parity.**

## Bounded revised Flutter MIT Sort/Card actual geometry recapture

Exact cded3d8907570e9b5c7740d92615420434bc5a87 run52027174147 GREEN,
artifact17943037531 SHA `afd100f2d402a6d0dd6be9e3408b464b24c148513a02a22dd886acc71c2ab61d`.
Independent6/6 raw/PNG hashes and actual Reordered/Selected states. Genuine
source archive17939432646 separately verified same6 media hashes. Actual
source sort gesture[121,418]→[121,798], revised Flutter[121,417]→[121,797],
380px physical travel exact, final order Build component, Verify behavior,
Inspect data flow exact. Native static after rows source y337–500,521–684,
705–868 (163px each); Flutter336–498,519–682,703–866 (162/163/163px).
First row height source62.095 vs61.714dp, remaining exact; final row bottom
−2px (−0.762dp). Actual static native after source card outer blue mask
x50..1029,y334..604 vs revised Flutter x50..1029,y333..608, same broad
threshold B>130,G>70,B−R>70,G−R>25 in control crop. Actual width373.333dp
exact, height103.238 vs105.143dp (+1.905dp); broad blue area1765.297 vs
1892.426dp² (+7.2%, color coverage not exact outline thickness). Source actual
semantic root H266px versus candidate270px, accounts for most height difference.
Source after PNG SHA5ff814c79a7628d355fd81e4a1253f86012841f66abab2cf1e2fe949d6ddbb03,
Flutter f16868f8f286f31246e4c1af3903eb45dad380ff5715666a5e5890ddfecf92b5.
No source-backed timing retune. Actual raw28/15 PTS and same nominal source
sort/tap profile; comparator queued.

Separate Flutter native iOS optical exact8921e339 run52022660964 artifact
17942278968 SHA `d4b76fbf332a82079c4cab42b0b943b6c38c370bba667a5acd06970389c23c65`.
Archive, 24 manifest PNG hashes/dimensions1206×2622 and original video hash
verified; actual engine log Impeller Metal, FlutterMetalLayer, native device
and drawable confirmed, actual integration test pass. **Hash validity is not
visual pair validity**: separate root visual inspection found black
button-before, duplicate toolbar-after/tab-before, card-before still Menu,
and menu-after unsettled. Runtime/backend verified only; visual capture
correction pending and not counted in source comparison coverage.

Final revised actual Flutter Sort/Card comparison exact
`11bb68227707e82ea4ad841d714ed6eacc50e4a9` run52028353772 GREEN,
artifact17943044279 SHA `aa06c206a50f0f3a4a795ea66e416e38f782120317bf3aa09fbcb85ab5f1caa5`.
Both measured partial, 13/2 unique genuine frame pairs. Actual Sort travel
144.762dp exact, row height difference −0.381dp, tracked final label centerY
301.143 source vs300.190 candidate (−0.953dp, improved from−6.286dp).
Card actual raw outline width373.333dp exact both, height102.880 vs105.123;
independent static PNG extent103.238 vs105.143dp as above, base actual
semantic root height+1.524dp accounts for most difference. Actual broad
raw marker mass and center not exact, sparse final frames and differing
visual state/antialiasing; use static endpoint separately. Two actual
hash-verified static endpoint and four genuine paired-frame sheets. No
native timing claim or sparse retune.

Cumulative **125 state-green matched native case attempts** (109 measured
partial,16 no reliable sustained response),10 incompatible input profiles,
28 failed-run diagnostic pairs (13 measured partial,15 no reliable response).
Repeated revisions and variants, not unique families. **Zero certified
frame parity.**
