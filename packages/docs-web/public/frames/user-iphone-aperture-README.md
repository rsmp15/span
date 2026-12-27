# Exact owner-supplied phone presentation

- Hardware PNG is the byte-exact original, 1350 × 2760 RGBA, SHA-256 `58e2ab0318adbf6dc5bed2e234383ed2bb2fa257ce0c93cea20a86c595fb5f16`.
- `user-iphone-screen-mask.png` (SHA-256 `19f2eed3f12574b80909e2d9eff22db453af58085aa5a09d9053eee832e4b4d7`) only clips the screen. It comes from the connected transparent region of the exact owner's PNG, bounding rect 72,69 through 1277,2690 inclusive (1206 × 2622). One opaque-pixel orthogonal underdraw lets the original hardware alpha preserve its original antialias. No exterior or hardware island is synthesized or copied into source recordings.
- The owner PNG remains separate and unchanged; the fitted native source and hardware zoom as one presentation composite.
- Different native source aspect ratios use a neutral matte sampled from actual source edges. It is presentation padding, not recorded UI; original aspect and native source pixels never stretch or crop. Unframed shows original source ratio.
- Guided web effects use the known observed-native response clock; a subtle neutral pointer is illustrative and scales independently in apparent size to stay legible. Native recorded pixels/timestamps remain unchanged.
- The supplied asset and derived clipping mask are for this site's authorized showcase only; no independent redistribution license is asserted.

## Exact source-specific native Dynamic Island

The supplied disconnected island's nontransparent source footprint is x533..816, y111..220 (284 × 110 source pixels). Measured actual full native iPhone 16 Pro recordings show a real wider OS island (375.2–376 px projected into the 1206 px supplied aperture). Their centers already align, so translating cannot resolve the duplicate pill without changing actual source pixels. For the **117 exact verified full native iOS recording SHA-256 identities only**, two presentation-only masks reveal the real native island:
- `user-iphone-native-island-screen-mask.png` SHA-256 `8b26cf00bb17bc44b55b72195942ce500d7a2489c0ada2873daa0254dcc22303`: exact connected source aperture plus the original disconnected island hole, no other geometry changed.
- `user-iphone-hardware-rim-mask.png` SHA-256 `8e3ada20715a3880b5b2235a06a259e11c782e7d740797c92291458d12b69a14`: displays the original exact hardware PNG with just its disconnected island overlay suppressed; no other original nontransparent hardware pixel is hidden.

The actual native recording is never modified. Every other source, including the 27 exact verified native iOS stills without a wider native island and every Android source, retains the supplied original hardware island. Future source identities do not get the special mask unless independently measured. See `native-island-source-evidence.json` for the exact source identities/geometry and `scripts/verify-native-island-evidence.py` for the independent actual native source gate.
