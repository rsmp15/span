import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:heroui_flutter_example/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final name in componentDemos.keys.toList()..sort()) {
    testWidgets('Android/iOS runtime: $name renders and scrolls', (tester) async {
      await tester.pumpWidget(GalleryApp(key: ValueKey(name), initialComponent: name));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byKey(ValueKey('title/$name')), findsOneWidget);
      expect(find.byKey(ValueKey('page/$name')), findsOneWidget);
      expect(find.text('Component not found'), findsNothing);
      expect(tester.takeException(), isNull);
      final scroll = find.byKey(ValueKey('page/$name'));
      await tester.drag(scroll, const Offset(0, -300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }
}
