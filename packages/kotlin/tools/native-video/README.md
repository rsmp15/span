# Real Android emulator component footage

The CI workflow builds the existing Kotlin Compose catalog app. For each
validated component ID it opens that same app's live detail screen using the
debug-only `span_capture_component` extra, then records the display with
Android's native screenrecord. Android input commands target UI accessibility
hierarchies before recording, and native animations stay enabled. No component
styles, UI variants, generated animations, or external assets change.

Eight pilot clips are a prerequisite to the other 98. Four emulator jobs
record the remaining families with planned native interactions where resolvable;
a non-pilot unresolved target is explicitly labelled a static native preview.
An interaction may have a verified semantic outcome or merely an observed
touch and frame change, and the manifest distinguishes them. Static/animated
previews are not a guarantee of full behavioral or upstream visual parity.

Each artifact uses `kotlin/<component-id>.mp4` plus its manifest. The capture
is silent, 720x1280, 30 fps, 2–5 seconds (4 sec native recording limit), encoded
in H.264/yuv420p with fast-start. The manifest records the exact source SHA,
CI run, emulator device, actual duration, dimensions, bytes and SHA-256.
The aggregate job verifies coverage and hashes for all 106 IDs.

Runs are GitHub-hosted; no setup or builds are required on the user's computer.
