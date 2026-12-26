import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:span/span.dart';
import 'package:span_example/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final family in spanMotionFamilies) {
    testWidgets('device motion: $family responds to activation', (tester) async {
      await tester.pumpWidget(GalleryApp(key: ValueKey(family), initialComponent:'motion-$family'));
      await tester.pump(const Duration(milliseconds:300));
      final state = find.byKey(const ValueKey('motion-state'));
      expect(state,findsOneWidget);
      expect(tester.widget<Text>(state).data,'Ready');
      final action=find.byKey(const ValueKey('motion-action')).first;
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pump(const Duration(milliseconds:550));
      expect(tester.widget<Text>(state).data,isNot('Ready'));
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds:300));
    });
  }
}
