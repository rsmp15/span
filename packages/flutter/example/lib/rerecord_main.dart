import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'main.dart' show GalleryApp, componentDemos;

/// Capture-only entry point: renders the exact existing source gallery route,
/// using the real Span light/dark ThemeData. No replacement demo or fake state.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final launch = await const MethodChannel('span.capture.launch')
      .invokeMapMethod<String, dynamic>('launch');
  final component = launch?['component'];
  final theme = launch?['theme'];
  if (component is! String || !componentDemos.containsKey(component) ||
      (theme != 'light' && theme != 'dark') || componentDemos.length != 133) {
    throw StateError('Invalid native capture launch: $launch');
  }
  debugPrint('SPAN_NATIVE_CAPTURE_ROUTE $component $theme registry=${componentDemos.length}');
  runApp(GalleryApp(initialComponent: component,
      initialBrightness: theme == 'dark' ? Brightness.dark : Brightness.light));
}
