# Fresh native previews for verified Liquid Glass and advanced families

This tooling is intended for the **combined, exact-source Swift package**
after Liquid Glass and original advanced native controls both pass their
real simulator interaction gates. It covers the same 12+15 IDs as the
shared catalog and never creates synthetic component animations.

`record_new_native_families.py` expects the integrated actual app catalog
routes and a native `SpanCatalogUITests.testRecordNewNativeFamilies` method.
The source-neutral draft `scripts/NewNativeRecordingTests.swift` contains
that handshake for all 27 IDs. Integrate its methods into the native XCTest
class only after exact Glass and Advanced component source verification.
The test must launch and navigate to the real component screen, publish a token-specific
`span-new-capture-ready.json` with observed native state and target frame,
await the host "perform" command, drive genuine XCTest interaction(s),
assert an actual resulting state, publish `span-new-capture-done.json`,
and wait for the original recorder to finish. The host preserves original
simctl MOV and PTS, before/after screenshot hashes, exact source SHA and
source run, and silent H264 public preview MP4. Public previews must
exclude measurement-only cadence witnesses. Any final held recorded
frame is transparently labeled; no interpolation/speed changes.

The tool supports an exact comma-separated authorized subset for bounded
retry if one genuine native component interaction fails, and emits a
missing/error report rather than asserting completeness. Its default
maximum true display duration is 12 seconds; an actual longer complex
system input/file picker action can instead use a documented larger
`--max-display-ms` without shortening or retiming.

This isolated tooling branch is not itself a tested new-gallery package.
Native fixture and gesture assertions are integrated only with the exact
verified component source candidate. Preserve the existing Apache/MIT
licenses and never include the raw internal cadence marker clips in
public website previews.
