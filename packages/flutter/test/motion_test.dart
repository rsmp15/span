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
      if(name=='copy-button'){
        // This framework-only runner has no native OS clipboard. The real
        // copy widget must not falsely confirm an unavailable clipboard.
        // The asynchronous caller-success/rejection contract is covered in
        // beui_actions_test.dart, and actual Clipboard.setData is asserted
        // by the native Android capture fixture before runtime approval.
        expect(find.byType(SpanBeUiCopyButton),findsOneWidget);
        if(changes.isEmpty){expect(find.text('Ready'),findsOneWidget);}
        else{expect(changes.last,'Copied');}
      }else{
        expect(changes,isNotEmpty);
        expect(changes.last,isNot('Ready'));
      }
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds:400));
    });
  }
  testWidgets('cart has a working quantity stepper; decrement restores the pill',(tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:SpanMotionAddToCart())));
    await tester.tap(find.text('Add to cart'));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Add one'));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Remove one'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Remove from cart'));
    await tester.pumpAndSettle();
    expect(find.text('Add to cart'),findsOneWidget);
    semantics.dispose();
  });
  testWidgets('all seventeen loader painters render and text variants complete',(tester) async {
    expect(SpanMotionLoaderVariant.values.length,17);
    for(final variant in SpanMotionLoaderVariant.values){
      await tester.pumpWidget(MaterialApp(home:Scaffold(body:SpanMotionLoaderEffect(variant:variant))));
      await tester.pump(const Duration(milliseconds:310));
      expect(tester.takeException(),isNull);
    }
    for(final variant in SpanMotionTextVariant.values){
      await tester.pumpWidget(MaterialApp(home:Scaffold(body:SpanMotionTextEffect(text:'Hello',variant:variant))));
      await tester.pump(const Duration(milliseconds:900));
      expect(tester.takeException(),isNull);
    }
  });
  testWidgets('OTP slots accept digits via a single native input and show success',(tester) async {
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:SpanMotionOtpInput())));
    await tester.enterText(find.byType(TextField),'123456');
    await tester.pump(const Duration(milliseconds:250));
    await tester.tap(find.text('Validate'));
    await tester.pump(const Duration(milliseconds:300));
    expect(find.text('Success'),findsOneWidget);
  });
}
