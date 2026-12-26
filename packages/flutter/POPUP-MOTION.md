# Source-derived native popup motion

Pinned Apache-2.0 HeroUI Native 13a45304e1996711ab0dc15f700d24d2027a5b6a.
Popover/Select/Menu actual modal route enter200ms out(ease), .97→1 and
placement-signed travel; exit150ms reverse signed travel / fade, no inferred
scale. Dialog/Select dialog native route enter200ms .96→1, exit150ms in(ease)
scale back; actual downward progress dismisses above1.1 after a source
K900/D120/M4 spring and 300ms callback; short pulls return to rest and vertical
scrollables keep native gesture arbitration. Upward pull bounded to -50dp.
Menu item press .98/150ms, nested actions opt out of scaling; selected radio
thumb 1.5→1 300ms out(ease), unhiding on selection. System reduced-motion
suppresses dynamic effects. Existing popup estimated positioning retained and
may differ from upstream measured layout; no unverified frame-match claims.

Actual independent Android state assertions and original raw videos cover
radio selection, menu/popover open/dismiss/choice, dialog normal entry plus
short return and long dismiss in the fixture. Source timings are independently
verified by runtime tests, not a claim of observed frame parity.
