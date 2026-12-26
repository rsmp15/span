# HeroUI Flutter

An independent Dart/Flutter port of the HeroUI Native component library, using the source from `heroui-inc/heroui-native`, revision `13a45304e1996711ab0dc15f700d24d2027a5b6a` (v1.1.2). Upstream source and design are Apache-2.0; see LICENSE. This is not an official HeroUI package.

## Structure

- `lib/src/tokens.dart` — default light/dark semantic colors converted from upstream OKLCH, typography and spacing.
- `lib/src/actions.dart`, `fields.dart`, `controls.dart`, `containers.dart`, `overlays.dart` — Flutter implementations.
- `example/lib/*_demo.dart` — individually navigable component examples.
- `test/` — focused widget interaction tests.
- `example/integration_test/gallery_test.dart` — one runtime render/scroll case for every registered component.

Run the example on a development machine with Flutter and the intended device:
```
cd example
flutter pub get
flutter run -d <device-id>
flutter test integration_test/gallery_test.dart -d <device-id>
```

The iOS runner requires macOS/Xcode. Do not claim exact native motion, compound-slot API, or pixel parity without device evidence. Flutter uses idiomatic Dart constructor slots and controllers instead of directly reusing React JSX or Uniwind.
