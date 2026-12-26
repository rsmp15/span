# Span Flutter add-to-app module

Embeds a live Flutter view in the native Android host. The module imports the same
`componentDemos` registry used by the existing Span Flutter example, rather than
copying its code or rebuilding widgets in React Native.

## Build on CI

Use Flutter 3.47.0, Java 17 and Android SDK 35+.
From this directory:

```sh
flutter create --template=module --org dev.span --project-name flutter_embed --no-pub .
flutter pub get
flutter build aar --no-profile
```

The tool creates ephemeral `.android/` and `.ios/` tooling; do not check those
directories in. For Android source integration, evaluate the generated
`.android/include_flutter.groovy` in the host's Gradle settings and depend on
`project(':flutter')`. Alternatively use the generated AAR Maven repository
(`build/host/outputs/repo`) and Flutter's engine Maven repository. Build
commands must run on an authorized cloud runner, not on the user's PC.

## Android host contract

Initialize a FlutterEngine and set initial route **before** executing the default
Dart entry point. For example:

```text
/preview?componentId=button&theme=light
```

Theme is light, dark or system. The host can URL-encode componentId and optional
variant. The upstream name typography aliases the Flutter registry id text.

Attach a FlutterView to that engine, forwarding host lifecycle and activity
attachment as required by Flutter (keyboard, overlays, focus). Use one live
engine/view at a time. The engine and view must be detached/disposed on host
unmount, or explicitly retained and reused with one owner. No extra Flutter
app chrome is rendered.

MethodChannel: `dev.span.flutter_embed/preview`

- `getComponentIds` -> list of all available actual registry IDs.
- `getPreview` -> current selection and coverage.
- `setPreview` -> {componentId: string, theme: 'light' | 'dark' | 'system',
  variant?: string}. Returns current selection including available,
  componentCount, and variantMode. Unknown IDs produce UNKNOWN_COMPONENT error;
  bad inputs produce BAD_PREVIEW. Call once Dart is initialized.

Existing Flutter builders aggregate multiple usage examples per component. This
module reports variantMode: all rather than claiming exact standalone parity
with each of the upstream React Native showcase variant routes. Requested
variant is retained in the response. Existing controls remain interactive.

Android fixture/workflow validates actual AAR loading and interaction on an
emulator; it is not proof of integration into the Expo host or of iOS support.
