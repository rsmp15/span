import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:span/span.dart';
import 'package:span_example/catalog_snippets.dart';
import 'package:span_example/catalog_usage.dart';
import 'package:span_example/catalog_web.dart';
import 'package:span_example/main.dart';

void main() {
  test('all 44 previews have source-backed examples in all three languages', () {
    expect(componentDemos.length, 44);
    expect(catalogSnippets.keys.toSet(), componentDemos.keys.toSet());
    for (final component in catalogSnippets.values) {
      expect(component.keys.toSet(), CatalogLanguage.values.toSet());
      for (final snippet in component.values) {
        expect(snippet.code, contains('Span'));
        expect(snippet.code.length, greaterThan(80));
        expect(snippet.source, startsWith('https://github.com/rsmp15/span/blob/'));
        expect(snippet.source, contains('#L'));
      }
    }
  });

  testWidgets('language selection changes source and copy uses selected code', (tester) async {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    String? copied;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.pumpWidget(MaterialApp(
      theme: spanTheme(),
      home: const Scaffold(body: SingleChildScrollView(child: CatalogUsage(component: 'button'))),
    ));
    expect(find.byKey(const ValueKey('code/flutter')), findsOneWidget);
    for (final language in [CatalogLanguage.swift, CatalogLanguage.kotlin]) {
      await tester.tap(find.byKey(ValueKey('language/${language.name}')));
      await tester.pump();
      final code = tester.widget<SelectableText>(find.byKey(ValueKey('code/${language.name}')));
      expect(code.data, catalogSnippets['button']![language]!.code);
      await tester.tap(find.byKey(const ValueKey('copy-code')));
      await tester.pump();
      expect(copied, code.data);
      expect(find.text('Copied'), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });
  testWidgets('desktop docs expose searchable Flutter cards and source tabs', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home: CatalogWeb(
      demos: componentDemos, title: componentTitle,
    )));
    await tester.pump();
    expect(find.text('On this page'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('component-search')), 'button');
    await tester.pump();
    expect(find.byKey(const ValueKey('nav/button')), findsOneWidget);
    expect(find.byKey(const ValueKey('nav/accordion')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('nav/button')));
    await tester.pump();
    expect(find.text('Interactive Flutter browser preview. Native SwiftUI and Kotlin are separate device examples.'), findsOneWidget);
    expect(find.byKey(const ValueKey('language/swift')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
