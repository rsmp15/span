import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:span/span.dart';
import 'package:span_example/main.dart' show componentDemos;

const previewChannel = MethodChannel('dev.span.flutter_embed/preview');

/// Host-facing preview selection. Registry entries are the actual Span
/// component demos, not screenshots or replicas created for embedding.
class PreviewSelection {
  const PreviewSelection({
    required this.componentId,
    this.theme = 'system',
    this.variant,
  });
  final String componentId;
  final String theme;
  final String? variant;

  static String normalizeId(String id) => id == 'typography' ? 'text' : id;
  static String normalizeTheme(String value) =>
      value == 'light' || value == 'dark' ? value : 'system';

  factory PreviewSelection.fromRoute(String route) {
    final uri = Uri.tryParse(route);
    final params = uri?.queryParameters ?? const <String, String>{};
    return PreviewSelection(
      componentId: normalizeId(params['componentId'] ?? 'button'),
      theme: normalizeTheme(params['theme'] ?? 'system'),
      variant: params['variant'],
    );
  }

  factory PreviewSelection.fromArguments(Map<Object?, Object?> arguments) {
    final id = arguments['componentId'];
    if (id is! String || id.isEmpty) {
      throw PlatformException(
        code: 'BAD_PREVIEW',
        message: 'componentId must be a nonempty string',
      );
    }
    return PreviewSelection(
      componentId: normalizeId(id),
      theme: normalizeTheme(arguments['theme']?.toString() ?? 'system'),
      variant: arguments['variant']?.toString(),
    );
  }

  ThemeMode get themeMode => switch (theme) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  Map<String, Object?> describe() => {
    'componentId': componentId,
    'theme': theme,
    'variant': variant,
    // Existing demos aggregate several related usage examples. A requested
    // upstream variant identifier is retained, but not claimed as an exact
    // standalone match when the Dart registry has no per-variant builder.
    'variantMode': 'all',
    'available': componentDemos.containsKey(componentId),
    'componentCount': componentDemos.length,
  };
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(SpanEmbed(
    initial: PreviewSelection.fromRoute(
      PlatformDispatcher.instance.defaultRouteName,
    ),
  ));
}

class SpanEmbed extends StatefulWidget {
  const SpanEmbed({super.key, required this.initial});
  final PreviewSelection initial;

  @override
  State<SpanEmbed> createState() => _SpanEmbedState();
}

class _SpanEmbedState extends State<SpanEmbed> {
  final navigatorKey = GlobalKey<NavigatorState>();
  late PreviewSelection selection = widget.initial;

  @override
  void initState() {
    super.initState();
    previewChannel.setMethodCallHandler(_handleMethod);
  }

  @override
  void dispose() {
    previewChannel.setMethodCallHandler(null);
    super.dispose();
  }

  Future<Object?> _handleMethod(MethodCall call) async {
    switch (call.method) {
      case 'getPreview':
        return selection.describe();
      case 'getComponentIds':
        return componentDemos.keys.toList()..sort();
      case 'setPreview':
        if (call.arguments is! Map) {
          throw PlatformException(code: 'BAD_PREVIEW', message: 'Expected map');
        }
        final next = PreviewSelection.fromArguments(
          Map<Object?, Object?>.from(call.arguments as Map),
        );
        if (!componentDemos.containsKey(next.componentId)) {
          throw PlatformException(
            code: 'UNKNOWN_COMPONENT',
            message: next.componentId,
          );
        }
        if (!mounted) return null;
        if (next.componentId != selection.componentId) {
          navigatorKey.currentState?.popUntil((route) => route.isFirst);
        }
        setState(() => selection = next);
        return selection.describe();
      default:
        throw MissingPluginException(call.method);
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    navigatorKey: navigatorKey,
    debugShowCheckedModeBanner: false,
    title: 'Span',
    initialRoute: '/',
    theme: spanTheme(),
    darkTheme: spanTheme(brightness: Brightness.dark),
    themeMode: selection.themeMode,
    home: PreviewContent(
      key: ValueKey(selection.componentId),
      selection: selection,
    ),
  );
}

class PreviewContent extends StatelessWidget {
  const PreviewContent({super.key, required this.selection});
  final PreviewSelection selection;

  @override
  Widget build(BuildContext context) {
    final builder = componentDemos[selection.componentId];
    // Scaffold provides the actual Flutter navigator/overlay context needed
    // by menus, dialogs, keyboard handling, and snackbar-based demos.
    // The React Native host provides the title, tab bar, and navigation.
    return Scaffold(
      body: builder == null
          ? Center(child: Text('Unknown component: ${selection.componentId}'))
          : SingleChildScrollView(
              key: ValueKey('embedded/${selection.componentId}'),
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [Builder(builder: builder)],
              ),
            ),
    );
  }
}
