# Native guided presentation (9 reviewed clips)

Illustrative pointer travels from the lower screen to the actual target visible
in the decoded native recording, then the frame zooms and returns. The original
MP4 and its checksum are unchanged. The time is an **observed response frame
PTS**, not an exact input dispatch time or physical finger trajectory.

Coordinates use the decoded native screen (normalized x/y), not the outer bezel.
Review source: the exact capture manifest's verified semantic interaction and
first/last frame comparisons, plus 30-fps decoded frames. Response times are
observed ROI changes persisting across multiple frames; the first Swift button
transient at 0.53 s was rejected because the count stayed 0. The actual count
changed at 2.867 s. Flutter button target derives from capture source
packages/flutter/example/integration_test/video_capture_test.dart in 09721cc4:
hold Small Button then tap Medium Button; the first count advance is at 1.7 s.

The exact original SHA-256 is required before animation can appear. The JSON
contains the observed target, timestamp and capture assertion; no synthetic
annotation is used for unreviewed clips. Reduced motion disables the effect.
Manual center focus remains available across all recordings.