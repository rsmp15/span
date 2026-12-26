import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:span/span.dart';

void main() {
  test('pinned public inventory contains 62 distinct motion families', () {
    expect(spanMotionFamilies.length,62);
    expect(spanMotionFamilies.toSet().length,62);
  });
  for (final name in spanMotionFamilies) {
    testWidgets('$name handles native activation and reports a state transition', (tester) async {
      final changes=<String>[];
      await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:SpanMotionFamily(family:name,onChanged:changes.add)))));
      await tester.pump(const Duration(milliseconds:400));
      expect(tester.takeException(),isNull);
      final action=find.byKey(const ValueKey('motion-action')).first;
      expect(action,findsOneWidget);
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pump(const Duration(milliseconds:400));
      expect(changes,isNotEmpty);
      expect(changes.last,isNot('Ready'));
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds:400));
    });
  }
  testWidgets('cart has a working quantity stepper; decrement restores the pill',(tester) async {
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:SpanMotionAddToCart())));
    await tester.tap(find.text('Add to cart'));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.remove));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(find.text('Add to cart'),findsOneWidget);
  });
}
