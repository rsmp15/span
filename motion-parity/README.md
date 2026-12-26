# Motion parity evidence (work in progress)

The source-backed initial spec covers default Accordion and primary/secondary
Checkbox only. It is not evidence of visual equality. The remaining HeroUI
families and public beUI motion components need their own licensed pinned
sources, gestures and captures before parity is assessed.

The Android native reference fixture imports the actual pinned HeroUI Native
components into its real Expo/RN app environment. The magenta 96dp content tile
and green follower marker are controlled measurement content, not an
upstream showcase screenshot. No proprietary clips or assets are used.

The comparison pipeline requires matching fixture/variant/gesture/theme/
reduced-motion metadata and calibrated feature windows; older standalone
native clips with different content cannot be used for a matched quantitative
pass. Their visual differences can inform a separate, explicitly unmatched
review. Device pixel coordinates must be normalized; no silent rescaling of
timing to manufacture agreement. Each decoded frame uses presentation time.
Report missed/dropped-frame evidence, alignment offset, frame rates, feature
errors and endpoint differences. A sampled/coded video cannot prove every
display refresh happened, and thresholds are engineering targets, not
pixel-perfect guarantees.

Reduced-motion transitions need distinct capture cases (not inferred from
normal motion). Android and iOS are separate strata. This branch does not modify
the app/Flutter/Kotlin/Swift packages or publish a website.
