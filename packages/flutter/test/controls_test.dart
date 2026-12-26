import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spankit/src/controls.dart';
import 'package:spankit/src/tokens.dart';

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
}
