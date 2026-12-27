# Exact owner-supplied phone presentation

- Hardware PNG is the byte-exact original, 1350 × 2760 RGBA, SHA-256 `58e2ab0318adbf6dc5bed2e234383ed2bb2fa257ce0c93cea20a86c595fb5f16`.
- `user-iphone-screen-mask.png` (SHA-256 `19f2eed3f12574b80909e2d9eff22db453af58085aa5a09d9053eee832e4b4d7`) only clips the screen. It comes from the connected transparent region of the exact owner's PNG, bounding rect 72,69 through 1277,2690 inclusive (1206 × 2622). One opaque-pixel orthogonal underdraw lets the original hardware alpha preserve its original antialias. No exterior or hardware island is synthesized or copied into source recordings.
- The owner PNG remains separate and unchanged; the fitted native source and hardware zoom as one presentation composite.
- Different native source aspect ratios use a neutral matte sampled from actual source edges. It is presentation padding, not recorded UI; original aspect and native source pixels never stretch or crop. Unframed shows original source ratio.
- Guided web effects use the known observed-native response clock; a subtle neutral pointer is illustrative and scales independently in apparent size to stay legible. Native recorded pixels/timestamps remain unchanged.
- The supplied asset and derived clipping mask are for this site's authorized showcase only; no independent redistribution license is asserted.
