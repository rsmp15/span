# Span motion (Compose)

Independent native Compose adaptations of public beUI Native families,
source commit 2398ef944a08417486b57e2882cb7d887a8b1c3e (MIT, see LICENSE.beui-MIT).
Import dev.span.ui.motion.*; use MotionTheme and controlled values/callbacks.
All 62 directory-slug examples appear in the catalog under motion- IDs,
distinct from the original 44 core families. No commercial code or assets.

Animation tokens convert Reanimated stiffness/damping/mass into unit-mass
Compose springs. Some interactions and effects use platform-specific approximations:
native modal/sheet/menu, Material slider, text crossfade/cascade, vector/glyph
representations and Canvas drawing for charts, comparison, confetti, dither and
orb. Exact GPU shader, spring layout handoff, syntax highlighting, gesture
competition, all source variants, semantic behavior and pixel parity remain
unverified. No image generation, microphone or agent service is bundled;
the components accept app-provided content/status.

CI runs compile, unit and instrumented tests for the Compose catalog. The
62-page navigation test establishes that each example renders; selected
state/selection interactions are separately tested, not exhaustive parity.
