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
