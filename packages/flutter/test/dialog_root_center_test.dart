import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:span/span.dart';

void main() {
  testWidgets('dialog centers full root despite unequal safe insets, and avoids keyboard', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 800);
    tester.view.padding = const FakeViewPadding(top: 60, bottom: 12);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(builder: (context) =>
      TextButton(onPressed: () => SpanDialog.show<void>(context,builder: (_) =>
        const SizedBox(key: ValueKey('root-centered-content'), height: 100, width: 200)),
        child: const Text('Open'))))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final content=find.byKey(const ValueKey('root-centered-content'));
    expect(tester.getCenter(content).dy,closeTo(400, .5));
    expect(tester.getCenter(content).dx,closeTo(200, .5));
    tester.view.viewInsets = const FakeViewPadding(bottom:240);
    await tester.pumpAndSettle();
    expect(tester.getCenter(content).dy,closeTo(280,.5));
    expect(tester.getRect(content).bottom,lessThan(560));
    expect(tester.takeException(),isNull);
  });
}
