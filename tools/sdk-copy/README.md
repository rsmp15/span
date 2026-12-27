# Check the native examples

The tests use the exact 399 strings displayed by the documentation. Each
example identifies a native implementation by commit and source line range.
The documentation checkout can differ from the package used by an example.

| SDK | Package revisions | Checks |
| --- | ---: | --- |
| SwiftUI | 4 | Each file and its ContentView compile in a separate SwiftPM module. An iOS 26.2 simulator measures each view. XCUITest checks an interaction in each family group. |
| Kotlin Compose | 11 | Each app links its matching `:span` module and compiles the activity. Each file has a separate package. Android API 35 tests visible bounds, nonoverlapping Glass content and 30 interactions. |
| Flutter | 4 | Analysis includes all 133 documented launchers. Integration tests mount every copy on an Android emulator and an iOS 26.2 simulator. They exercise two core examples and all 89 Motion, Glass and Advanced controls. |

Android Flutter checks for Core and Motion run on API 36. Advanced and Glass
run on API 35. The 12 Glass controls also have a dedicated API 36 check.
Android emulators running Impeller OpenGLES repeatedly disconnected while
testing the switch. Loss of ADB alone does not establish an application crash.
The Android Glass tests use the [Skia debug option](https://docs.flutter.dev/perf/impeller#android),
`--no-enable-impeller`. Flutter 3.47.0 reports this opt-out as deprecated.
Keep production manifests unchanged. The iOS launch path stays unchanged.

Flutter Glass checks cover the translucent fallback. The Flutter attachment
test passes metadata through the caller’s picker callback. System file
selection, optical effects, physical devices and visual parity need separate
checks.

## Reproduce the checks

The [native workflow](../../.github/workflows/span-sdk-copy.yml) compares
code and pins with the preceding commit. A manual workflow run exercises all
SDKs. It makes no recordings and publishes no media.

Android jobs use API 35 or 36 x86_64 emulators on Ubuntu. iOS jobs use
Xcode 26.2 with the iOS 26.2 simulator on macOS 26. Test projects are
temporary and use no gallery imports. Kotlin prepends a package declaration.
Flutter reuses platform scaffolding. SwiftUI puts the launcher and test
bridge in separate files.

Use Python 3.10+ and Node.js 22+ at the repository root for the offline checks.

```sh
python3 -m unittest discover -s tools/sdk-copy
python3 tools/sdk-copy/evidence.py
```

With Git access, `python3 tools/sdk-copy/check_install.py` runs the public
checkout commands from a temporary app folder and resolves each package
manifest. For source-only checks run `python3 tools/sdk-copy/swift.py --fetch`,
`python3 tools/sdk-copy/flutter.py --fetch` or
`python3 tools/sdk-copy/android.py prepare <new-directory> --fetch`.
Preparing files alone never creates a passing SDK result.

## Update evidence

Completed batches emit one SDK-PASS record per example with the SDK, ID,
package revision, source SHA-256, test scope and setup SHA-256. SwiftUI also
requires four UI-PASS records. The setup digest covers the complete serialized
installation object from the shared documentation helper.

After changing code or setup, remove affected stale copyValidation entries
and run the native tests. Use the GitHub CLI to read four successful job IDs.
Both Flutter jobs must check out the same source commit. The verifier reads
that commit from the checkout command in each job log. An optional `--input DIRECTORY`
reads GitHub job metadata and logs saved as JOB_ID.json and JOB_ID.log.

```sh
python3 tools/sdk-copy/evidence.py --jobs "$SWIFT" "$KOTLIN" "$FLUTTER_ANDROID" "$FLUTTER_IOS"
python3 tools/sdk-copy/evidence.py --check-jobs
```

The second command compares the original job logs while GitHub retains them.
The offline command checks the stored hashes, links and scope. Recording
evidence is independent of code verification.

## Export the files

```sh
python3 tools/sdk-copy/export.py Span-native-examples.zip
```

Choose a new output path. The exporter checks the files, launchers, instructions,
checksums and original license notices, then reopens and verifies the ZIP.
