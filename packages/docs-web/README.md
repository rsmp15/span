# Span documentation (Next.js / React)

The static site adapts actual Apache-2.0 HeroUI v3 documentation code from ce26c59bbf674e0c54ae48342c4068bc4c158d49. It contains 44 original core families, plus all 62 MIT public beUI Native motion families (2398ef944a08417486b57e2882cb7d887a8b1c3e), for the baseline 106 families. Each baseline family offers genuine source-backed Flutter, SwiftUI and Kotlin snippets. Additional original Glass and Advanced native families are exposed only on frameworks with verified source and exact setup/run provenance. Unavailable examples are clearly marked rather than fabricated.

Motion previews are React-only web references, with eight directly adapted MIT web counterparts from starc007/ui-components at 0820a358bf817735809e2574f9477344df14665a, and independent functional React examples for other motion families. No Flutter web, iframes, native UI runtime, private/pro material or upstream video/audio assets are included. Span uses its own brand and an explicitly user-supplied bezel for iOS capture presentation. Upstream copyright and MIT notices are retained.

GitHub Actions builds the static export, tests the actual browser interactions for each motion family and core controls, captures 212 light/dark thumbnails, verifies navigation, search, code switching and copying, and publishes downloadable build artifacts. No PC builds are needed.

## Verified native package revisions

| Framework | Exact source revision | Simulator/CI scope |
| --- | --- | --- |
| Flutter | `2d5d427a7bc587415ce110f95c92d09b62fc4003` | [Run 51953692902](https://github.com/rsmp15/span/actions/runs/51953692902): 168 tests on Android and 168 tests on iOS (106 render/scroll + 62 motion interaction cases each), analysis and 105 widget tests |
| SwiftUI | `a0aa81b4d8b3e008c70498cf7f5d14c4d9e2b8da` | [Run 51960355599](https://github.com/rsmp15/span/actions/runs/51960355599): 106 catalog entries, 4 iOS simulator UI tests, 5 package unit tests; 62 motion screenshot attachments |
| Kotlin Compose | `095619657e967583a49a598ad53a7fd7f428cdd6` | [Run 52008513412](https://github.com/rsmp15/span/actions/runs/52008513412): combined 133-family package, seven refined original core and seven revised beUI-inspired motion families with native API35 state/gesture evidence. The prior 27 Glass/Advanced files are unchanged from the separately verified combined revision. |

Every component example and captured recording retains its own exact source revision and verification scope. Setup guides recommend the newest verified combined package where supported; older recordings are not silently relabeled as newer source. Simulator evidence is not a claim of physical-device behavior, every variant, pixel-perfect fidelity or exact upstream animation parity. Web previews remain React visual references.

## Actual native recordings

The component detail page provides a shared framework selector and two preview modes: **Native video** and **Interactive web preview**. It uses native footage only from the supplied, validated manifest in `public/native-videos/manifest.json`. No recording is substituted if a framework's clip is absent or fails to play: the UI explicitly labels the independent React fallback where one exists. Original native-only families can expose genuine source-linked screenshots as still images without implying video or animated behavior. No interactive React reference is advertised for an unimplemented web example. The web previews remain React-only and are not native screenshots or simulations.

Recording files are supplied by device-capture workflows; see `public/native-videos/README.md` and the JSON schema for exact provenance, checksum, device and duration fields. Static build CI validates all real media and browser-tests the framework/video/source tab selection and actual video playback where supplied. Empty manifest is allowed and means no recording available. Native media loading is lazy, autoplay is muted and only active in view, and reduced-motion mode disables autoplay and looping while keeping playback controls. The canonical full manifest is available for developers while catalog pages request compact per-framework or per-component JSON. Actual browser seekable ranges control whether scrubbing is available.
