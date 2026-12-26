# Native recording media contract

Only actual screen recordings of the verified Span native component apps belong here. Recordings must show the stated native interaction and must not be generated from the React website, an animation mock, or another framework. Never reuse one framework's footage under another entry.

A capture agent places each H.264 MP4 at `flutter/<componentId>.mp4`, `swiftui/<componentId>.mp4`, or `kotlin/<componentId>.mp4` here. The manifest must include the component ID, native framework, relative canonical file path, exact verified implementation commit, capture GitHub Actions run URL, actual simulator/device platform/name/OS, what action was seen in the recording, duration in milliseconds, pixel dimensions, byte count, and SHA-256. Optional fields: UTC capture time and app theme. An empty manifest means no supplied real recordings and is valid; the UI falls back honestly to the independent React example.

The schema is `manifest.schema.json`. Run `node scripts/verify-native-videos.mjs` from `packages/docs-web` to validate exact source pins, unique canonical media paths, all file sizes/checksums and actual ffprobe codec/duration/dimensions. No missing or unlisted MP4 is accepted. Captured video assets are optional and served as static media; no external/paid hosting or native runtime is required.
