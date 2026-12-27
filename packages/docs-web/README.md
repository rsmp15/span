# Span documentation (Next.js / React)

The static site adapts actual Apache-2.0 HeroUI v3 documentation code from ce26c59bbf674e0c54ae48342c4068bc4c158d49. Its 133 families include 44 core, 62 MIT public beUI Native motion families (2398ef944a08417486b57e2882cb7d887a8b1c3e), 12 Glass and 15 Advanced. Each has Flutter, SwiftUI and Kotlin Compose code.

Motion previews are React-only web references, with eight directly adapted MIT web counterparts from starc007/ui-components at 0820a358bf817735809e2574f9477344df14665a, and independent functional React examples for other motion families. No Flutter web, iframes, native UI runtime, private/pro material or upstream video/audio assets are included. Span uses its own brand and an explicitly user-supplied bezel for iOS capture presentation. Upstream copyright and MIT notices are retained.

GitHub Actions builds the static export, tests the actual browser interactions for each motion family and core controls, captures 212 light/dark thumbnails, verifies navigation, search, code switching and copying, and publishes downloadable build artifacts. No PC builds are needed.

## Copy a component

Use the framework tab, expand **Install this example** and follow the checkout, dependency and launcher steps. **Copy code** copies the complete native file. When the browser blocks clipboard writes, the control selects the displayed text for manual copying. Markdown and MCP use the [same setup](src/example-setup.mjs).

Run the [source and setup checks](../../tools/sdk-copy/README.md) with the pinned packages. The [browser workflow](../../.github/workflows/span-copy-docs.yml) builds the static site and tests the actual clipboard for all 399 examples. It preserves existing media.

## Historical catalog and media checks

These revisions document earlier catalog runs. Use the package shown in each standalone example.

| Framework | Exact source revision | Simulator/CI scope |
| --- | --- | --- |
| Flutter | `c7d34cb5b29e38c8c4950bab05ed789392211970` | [Run 52011293833](https://github.com/rsmp15/span/actions/runs/52011293833): SDK-only public package, 15 actual Advanced Android API36 native stills, 4 actual gesture clips, native system document picker and swipe-action semantics. All 15 standalone copyable snippets passed [actual Flutter analyzer 52014261152](https://github.com/rsmp15/span/actions/runs/52014261152) with no issues. Baseline 106 independent prior Android/iOS verification remains [51953692902](https://github.com/rsmp15/span/actions/runs/51953692902); no Advanced iOS claim. |
| SwiftUI | `a0aa81b4d8b3e008c70498cf7f5d14c4d9e2b8da` | [Run 51960355599](https://github.com/rsmp15/span/actions/runs/51960355599): 106 catalog entries, 4 iOS simulator UI tests, 5 package unit tests; 62 motion screenshot attachments |
| Kotlin Compose | `095619657e967583a49a598ad53a7fd7f428cdd6` | [Run 52008513412](https://github.com/rsmp15/span/actions/runs/52008513412): combined 133-family package, seven refined original core and seven revised beUI-inspired motion families with native API35 state/gesture evidence. The prior 27 Glass/Advanced files are unchanged from the separately verified combined revision. |

SwiftUI Advanced is available separately at exact standalone source `2836604256980b4cde8aea6b16beffbd0b08e052` ([run 52009628101](https://github.com/rsmp15/span/actions/runs/52009628101)): all15 native iPhone16 Pro iOS26.2 interactions verified, 17 actual screenshots (15 primary still previews), 15 source excerpts compiled against the real iOS Simulator SDK ([52015647973](https://github.com/rsmp15/span/actions/runs/52015647973)); no new recordings or aggregate Glass/Advanced release claim. Each component includes its exact source-specific setup. Every component example and captured recording retains its own exact source revision and verification scope. Setup guides recommend the newest verified combined package where supported; older recordings are not silently relabeled as newer source. Simulator evidence is not a claim of physical-device behavior, every variant, pixel-perfect fidelity or exact upstream animation parity. Web previews remain React visual references.

## Actual native recordings

The component detail page provides a shared framework selector and two preview modes: **Native video** and **Interactive web preview**. It uses native footage only from the supplied, validated manifest in `public/native-videos/manifest.json`. No recording is substituted if a framework's clip is absent or fails to play: the UI explicitly labels the independent React fallback where one exists. Original native-only families can expose genuine source-linked screenshots as still images without implying video or animated behavior. No interactive React reference is advertised for an unimplemented web example. The web previews remain React-only and are not native screenshots or simulations.

Recording files are supplied by device-capture workflows; see `public/native-videos/README.md` and the JSON schema for exact provenance, checksum, device and duration fields. Static build CI validates all real media and browser-tests the framework/video/source tab selection and actual video playback where supplied. Empty manifest is allowed and means no recording available. Native media loading is lazy, autoplay is muted and only active in view, and reduced-motion mode disables autoplay and looping while keeping playback controls. The canonical full manifest is available for developers while catalog pages request compact per-framework or per-component JSON. Actual browser seekable ranges control whether scrubbing is available.
