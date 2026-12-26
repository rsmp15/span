# Public MIT beUI motion-specific native controls

Source pinned: [starc007/beui-native 2398ef944a08417486b57e2882cb7d887a8b1c3e](https://github.com/starc007/beui-native/tree/2398ef944a08417486b57e2882cb7d887a8b1c3e), MIT; original license in MOTION-LICENSE. These four motion-family controls are distinct from Span's HeroUI-derived base controls. Reanimated 4.7.1 spring math is attributed under REANIMATED-LICENSE-MIT.

| Family | Actual source behavior adapted |
|---|---|
| Radio | 20dp ring, 2dp border, single 8dp dot traveling between measured ring locations with K360/D32/M.6; 12dp group gap, press scale .92 K500/D30/M.6, 200ms color fade. Vertical source hit slop is preserved inside the group via nearest visible row. Disabled items never select. |
| Switch | md48×28/padding4/thumb20/stretch4; sm40×24/padding3/thumb18/stretch3. Travel and press K800/D80/M4; thumb scale 1−.1×pressed, directional stretch toward destination and 200ms gamma-correct color transition; disabled delayed shake and no callback. Native hit target includes 48dp high accessible row. |
| Range slider | 40dp bar, 4×24 thumb, 10dp center/20dp inset path, clipped fill offset and tick geometry, max50 ticks, 6 decimal step rounding including uneven max; glide K700/D50/M.5 and stretch1.35 K500/D14/M.7. Physical horizontal and tap gestures, native adjustable semantics and keyboard step controls. Flutter's gesture arena implements native horizontal slop and parent scroll arbitration; exact RN recognizer delivery timing is not claimed. |
| Tabs | pill/segment/underline padding/gap geometry, moving width/x indicator K245/D36/M1.2, one clipped duplicate label layer showing on-indicator color only within actual overlap, selected-only icon K460/D30/M.55 and native scrolling reveal/edge fades, content enters 180ms ease-out and 4dp lift. |

All controls honor explicit and system reduced motion. Public Dart APIs use controlled state and callbacks. The gallery routes these four IDs to their respective actual native implementations rather than stock generic substitutes. Source-backed metrics and logical interaction fidelity are separate from measured pixel/timeline equivalence; the native capture workflow records actual device state and raw native display samples without interpolation.
