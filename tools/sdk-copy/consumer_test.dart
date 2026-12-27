import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:span/span.dart';
import 'package:consumer/main.dart' as app;
// IMPORTS

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // INITIALIZE
  // CALLBACK
  final copies = <String, WidgetBuilder>{
    // COPIES
  };
  final completed = <String>[];
  tearDownAll(() => expect(completed, unorderedEquals(copies.keys)));

  for (final entry in copies.entries) {
    final id = entry.key;
    testWidgets('Copied Flutter example $id', (tester) async {
      // RESET
      final key = UniqueKey();
      await tester.pumpWidget(app.consumer(entry.value, copyKey: key));
      await tester.pump(const Duration(milliseconds: 400));
      final size = tester.getSize(find.byKey(key));
      expect(size.isFinite && !size.isEmpty, isTrue, reason: id);
      expect(tester.takeException(), isNull);
      // CHECK INTERACTION
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      completed.add(id);
    });
  }
}
