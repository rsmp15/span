import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:span_showcase/main.dart' as app;

void main(){
  final binding=IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('real showcase routes, variant picker and native snippets', (tester) async {
    await app.main();await tester.pumpAndSettle();
    await binding.convertFlutterSurfaceToImage();await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home/Components')),findsOneWidget);
    expect(find.byKey(const ValueKey('home/Themes')),findsOneWidget);
    await binding.takeScreenshot('span-home');
    await tester.tap(find.byKey(const ValueKey('home/Components')));await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('component-search')),'button');await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav/button')));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('title/button')),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('variant-picker')));await tester.pumpAndSettle();
    await tester.tap(find.text('Variants').last);await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('variant-count')),findsOneWidget);
    expect(find.text('Primary'),findsOneWidget);
    expect(find.text('Small Button'),findsNothing);
    await tester.tap(find.text('Primary'));await tester.pumpAndSettle();
    await binding.takeScreenshot('span-button-variant');
    await tester.tap(find.byKey(const ValueKey('code-toggle')));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('snippet-body')),findsOneWidget);
    expect(find.textContaining('SpanButton'),findsWidgets);
    await tester.tap(find.byKey(const ValueKey('lang/kotlin')));await tester.pumpAndSettle();
    expect(find.textContaining('@Composable'),findsWidgets);
    await binding.takeScreenshot('span-kotlin-code');
    await tester.tap(find.byKey(const ValueKey('lang/swift')));await tester.pumpAndSettle();
    expect(find.textContaining('import SwiftUI'),findsWidgets);
    await binding.takeScreenshot('span-swift-code');
    await tester.tap(find.byKey(const ValueKey('code-toggle')));await tester.pumpAndSettle();
    expect(find.textContaining('native recording'),findsOneWidget);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home/Themes')));await tester.pumpAndSettle();
    await tester.tap(find.text('Mint'));await tester.pumpAndSettle();
    await binding.takeScreenshot('span-theme-mint');
  });
}
