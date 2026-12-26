import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:span/src/controls.dart';
import 'package:span/src/tokens.dart';

Widget host(Widget child) => MaterialApp(
  theme: spanTheme(),
  home: Scaffold(
    body: Padding(padding: const EdgeInsets.all(24), child: child),
  ),
);

void main() {
  testWidgets('checkbox dimension, checked state and disabled touch', (
    tester,
  ) async {
    bool checked = false;
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (_, setState) => Column(
            children: [
              SpanCheckbox(
                key: const Key('active'),
                isSelected: checked,
                onSelectedChange: (v) => setState(() => checked = v),
              ),
              const SpanCheckbox(
                key: Key('disabled'),
                isSelected: false,
                isDisabled: true,
              ),
            ],
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byKey(const Key('active'))), const Size(24, 24));
    await tester.tap(find.byKey(const Key('active')));
    await tester.pumpAndSettle();
    expect(checked, true);
    await tester.tap(find.byKey(const Key('disabled')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<SpanCheckbox>(find.byKey(const Key('disabled'))).isSelected,
      false,
    );
  });
  testWidgets('radio toggles independently', (tester) async {
    bool checked = false;
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (_, setState) => SpanRadio(
            label: 'Radio',
            isSelected: checked,
            onSelectedChange: (v) => setState(() => checked = v),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(SpanRadio));
    await tester.pumpAndSettle();
    expect(checked, true);
  });
  testWidgets(
    'radio group permits a single active option and rejects disabled',
    (tester) async {
      String value = 'a';
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (_, setState) => SpanRadioGroup<String>(
              value: value,
              options: const [
                SpanRadioOption('a', 'Alpha'),
                SpanRadioOption('b', 'Beta'),
                SpanRadioOption('c', 'Gamma', isDisabled: true),
              ],
              onValueChange: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Beta'));
      await tester.pumpAndSettle();
      expect(value, 'b');
      await tester.tap(find.text('Gamma'));
      await tester.pumpAndSettle();
      expect(value, 'b');
      expect(
        tester
            .widgetList<SpanRadio>(find.byType(SpanRadio))
            .where((v) => v.isSelected)
            .length,
        1,
      );
    },
  );
  testWidgets('switch dimensions and thumb selection', (tester) async {
    bool on = false;
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (_, setState) => Center(
            child: SpanSwitch(
              isSelected: on,
              onSelectedChange: (v) => setState(() => on = v),
            ),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(SpanSwitch)), const Size(48, 24));
    await tester.tap(find.byType(SpanSwitch));
    await tester.pumpAndSettle();
    expect(on, true);
  });
  testWidgets('slider tap advances stepped value', (tester) async {
    double value = 20;
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (_, setState) => SpanSlider(
            value: value,
            step: 10,
            showOutput: false,
            onChange: (v) => setState(() => value = v),
          ),
        ),
      ),
    );
    final track = find
        .descendant(
          of: find.byType(SpanSlider),
          matching: find.byType(GestureDetector),
        )
        .first;
    final rect = tester.getRect(track);
    await tester.tapAt(Offset(rect.left + rect.width * .8, rect.center.dy));
    await tester.pumpAndSettle();
    expect(value, 80);
  });
  testWidgets('select dialog updates value and closes', (tester) async {
    String? value;
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (_, setState) => SpanSelect<String>(
            value: value,
            options: const [
              SpanSelectOption('a', 'Alpha'),
              SpanSelectOption('b', 'Beta'),
            ],
            presentation: SpanSelectPresentation.dialog,
            onValueChange: (v) => setState(() => value = v),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Select an option'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Beta'));
    await tester.pumpAndSettle();
    expect(value, 'b');
    expect(find.text('Beta'), findsOneWidget);
  });
  testWidgets('tabs navigate to selected content', (tester) async {
    String value = 'a';
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (_, setState) => SpanTabs<String>(
            value: value,
            tabs: const [
              SpanTab('a', 'Alpha', Text('First content')),
              SpanTab('b', 'Beta', Text('Second content')),
            ],
            onValueChange: (v) => setState(() => value = v),
          ),
        ),
      ),
    );
    expect(find.text('First content'), findsOneWidget);
    await tester.tap(find.text('Beta'));
    await tester.pumpAndSettle();
    expect(find.text('Second content'), findsOneWidget);
    expect(value, 'b');
  });
  testWidgets('checkbox source timing: 150ms press, 100ms indicator, 50ms corner and delayed 150ms check', (tester) async {
    var checked = false;
    const boundaryKey = Key('checkbox-frame-probe');
    await tester.pumpWidget(host(StatefulBuilder(builder: (_, setState) =>
      RepaintBoundary(key: boundaryKey, child: SpanCheckbox(
        isSelected: checked, onSelectedChange: (v) => setState(() => checked = v))))));
    Finder byKey(String key) => find.byKey(ValueKey(key));
    double scale(String key) => tester.widget<Transform>(byKey(key)).transform.storage[0];
    double opacity() => tester.widget<Opacity>(byKey('span-checkbox-indicator-opacity')).opacity;
    double radius() => ((tester.widget<DecoratedBox>(byKey('span-checkbox-indicator-background')).decoration as BoxDecoration).borderRadius as BorderRadius).topLeft.x;
    Future<int> whiteStrokePixels() async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(boundaryKey));
      final image = await boundary.toImage(pixelRatio: 1);
      final byteData = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      var count = 0;
      for (var y = 7; y < 18; y++) {
        for (var x = 6; x < 19; x++) {
          final i = (y*image.width+x)*4;
          if (byteData.getUint8(i)>220 && byteData.getUint8(i+1)>220 && byteData.getUint8(i+2)>220) count++;
        }
      }
      image.dispose();
      return count;
    }
    expect(scale('span-checkbox-press-scale'), closeTo(1, .0001));
    expect(opacity(), 0);
    expect(radius(), 8);
    final gesture = await tester.startGesture(tester.getCenter(find.byType(SpanCheckbox)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));
    expect(scale('span-checkbox-press-scale'), closeTo(.98, .002));
    await tester.pump(const Duration(milliseconds: 75));
    expect(scale('span-checkbox-press-scale'), closeTo(.96, .002));
    await gesture.up();
    await tester.pump();
    expect(checked, isTrue);
    await tester.pump(const Duration(milliseconds: 25));
    expect(opacity(), closeTo(.125, .02)); // exact inOutQuad at t=.25
    expect(radius(), closeTo(4, .15));
    await tester.pump(const Duration(milliseconds: 25));
    expect(opacity(), closeTo(.5, .02));
    expect(radius(), closeTo(0, .05));
    expect(scale('span-checkbox-indicator-scale'), closeTo(.9, .02));
    final shift = tester.widget<Transform>(byKey('span-checkbox-indicator-offset')).transform.storage[12];
    expect(shift, closeTo(-2, .1));
    await tester.pump(const Duration(milliseconds: 50));
    expect(opacity(), closeTo(1, .01));
    final beforeStroke = await tester.runAsync(whiteStrokePixels);
    expect(beforeStroke, 0);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 1));
    final afterStroke = await tester.runAsync(whiteStrokePixels);
    expect(afterStroke, greaterThan(0));
    expect(scale('span-checkbox-press-scale'), closeTo(1, .002));
  });

  testWidgets('checkbox animation disabled snaps indicator and ignores press scale', (tester) async {
    var checked = false;
    await tester.pumpWidget(host(StatefulBuilder(builder: (_, setState) => SpanCheckbox(
      isSelected: checked, animated: false, onSelectedChange: (v) => setState(() => checked = v)))));
    final gesture = await tester.startGesture(tester.getCenter(find.byType(SpanCheckbox)));
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.widget<Transform>(find.byKey(const ValueKey('span-checkbox-press-scale'))).transform.storage[0], 1);
    await gesture.up();
    await tester.pump();
    expect(checked, isTrue);
    expect(tester.widget<Opacity>(find.byKey(const ValueKey('span-checkbox-indicator-opacity'))).opacity, 1);
  });

}
