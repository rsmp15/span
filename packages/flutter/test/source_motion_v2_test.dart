import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:span/span.dart';

Widget host(Widget child) => MaterialApp(theme: spanTheme(), home: Scaffold(body:
  Center(child: SizedBox(width: 300, child: child))));

void main() {
  testWidgets('button source scale coefficient, 300ms timing, 200ms highlight', (tester) async {
    await tester.pumpWidget(host(SpanButton(label: 'Press', fullWidth: true, onPressed: () {})));
    final gesture = await tester.startGesture(tester.getCenter(find.text('Press')));
    await tester.pump(const Duration(milliseconds: 150));
    final scale = tester.widget<AnimatedScale>(find.byKey(const ValueKey('span-press-scale')));
    final highlight = tester.widget<AnimatedOpacity>(find.byKey(const ValueKey('span-button-highlight')));
    expect(scale.scale, closeTo(.985, .0001));
    expect(scale.duration, const Duration(milliseconds: 300));
    expect(highlight.opacity, 1);
    expect(highlight.duration, const Duration(milliseconds: 200));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedScale>(find.byKey(const ValueKey('span-press-scale'))).scale, 1);
  });

  testWidgets('switch thumb physically travels and settles at 18dp', (tester) async {
    var value = false;
    await tester.pumpWidget(host(StatefulBuilder(builder: (context, update) => Align(
      alignment: Alignment.centerLeft,
      child: SpanSwitch(isSelected: value, onSelectedChange: (v) => update(() => value = v)),
    ))));
    final thumb = find.byKey(const ValueKey('span-switch-thumb'));
    double start() => tester.widget<PositionedDirectional>(thumb).start!;
    expect(start(), 2);
    await tester.tap(find.byType(SpanSwitch));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 48));
    expect(start(), inExclusiveRange(2, 18));
    await tester.pumpAndSettle();
    expect(start(), 18);
    expect(value, isTrue);
  });

  testWidgets('slider real drag shrinks knob and returns to rest', (tester) async {
    double value = 25;
    await tester.pumpWidget(host(StatefulBuilder(builder: (context, update) => SpanSlider(
      value: value, showOutput: false, onChange: (v) => update(() => value = v),
    ))));
    final knob = find.byKey(const ValueKey('span-slider-knob-0'));
    final gesture = await tester.startGesture(tester.getCenter(knob));
    await gesture.moveBy(const Offset(100, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(15, 0));
    await tester.pump(const Duration(milliseconds: 70));
    expect(tester.widget<Transform>(knob).transform.storage[0], lessThan(1));
    expect(value, greaterThan(25));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.widget<Transform>(knob).transform.storage[0], closeTo(1, .0001));
  });

  testWidgets('unequal tab indicator width and position interpolate together', (tester) async {
    var value = 'short';
    await tester.pumpWidget(host(StatefulBuilder(builder: (context, update) => SpanTabs(
      value: value, showContent: false,
      tabs: const [SpanTab('short','Short',SizedBox.shrink()), SpanTab('long','Longer label',SizedBox.shrink())],
      onValueChange: (v) => update(() => value = v),
    ))));
    await tester.pumpAndSettle();
    final indicator = find.byKey(const ValueKey('span-tabs-indicator'));
    final before = tester.getRect(indicator);
    await tester.tap(find.text('Longer label'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 45));
    final moving = tester.getRect(indicator);
    await tester.pumpAndSettle();
    final after = tester.getRect(indicator);
    expect(moving.left, inExclusiveRange(before.left, after.left));
    expect(moving.width, inExclusiveRange(before.width, after.width));
    expect(value, 'long');
  });

  testWidgets('select default chevron has negative spring rotation and closes on choice', (tester) async {
    var value = 'one';
    await tester.pumpWidget(host(StatefulBuilder(builder: (context, update) => SpanSelect(
      value: value, options: const [SpanSelectOption('one','One'), SpanSelectOption('two','Two')],
      onValueChange: (v) => update(() => value = v),
    ))));
    final indicator = find.byKey(const ValueKey('span-select-indicator'), skipOffstage: false);
    await tester.tap(find.text('One'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 65));
    expect(tester.widget<Transform>(indicator).transform.storage[1], lessThan(0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Two'));
    await tester.pumpAndSettle();
    expect(value, 'two');
    expect(tester.widget<Transform>(indicator).transform.storage[0], closeTo(1, .0001));
  });
}
