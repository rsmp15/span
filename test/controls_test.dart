import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui_flutter/src/controls.dart';
import 'package:heroui_flutter/src/tokens.dart';

Widget host(Widget child) => MaterialApp(
  theme: heroTheme(),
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
              HeroCheckbox(
                key: const Key('active'),
                isSelected: checked,
                onSelectedChange: (v) => setState(() => checked = v),
              ),
              const HeroCheckbox(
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
      tester.widget<HeroCheckbox>(find.byKey(const Key('disabled'))).isSelected,
      false,
    );
  });
  testWidgets('radio toggles independently', (tester) async {
    bool checked = false;
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (_, setState) => HeroRadio(
            label: 'Radio',
            isSelected: checked,
            onSelectedChange: (v) => setState(() => checked = v),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(HeroRadio));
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
            builder: (_, setState) => HeroRadioGroup<String>(
              value: value,
              options: const [
                HeroRadioOption('a', 'Alpha'),
                HeroRadioOption('b', 'Beta'),
                HeroRadioOption('c', 'Gamma', isDisabled: true),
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
            .widgetList<HeroRadio>(find.byType(HeroRadio))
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
            child: HeroSwitch(
              isSelected: on,
              onSelectedChange: (v) => setState(() => on = v),
            ),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(HeroSwitch)), const Size(48, 24));
    await tester.tap(find.byType(HeroSwitch));
    await tester.pumpAndSettle();
    expect(on, true);
  });
  testWidgets('slider tap advances stepped value', (tester) async {
    double value = 20;
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (_, setState) => HeroSlider(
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
          of: find.byType(HeroSlider),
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
          builder: (_, setState) => HeroSelect<String>(
            value: value,
            options: const [
              HeroSelectOption('a', 'Alpha'),
              HeroSelectOption('b', 'Beta'),
            ],
            presentation: HeroSelectPresentation.dialog,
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
          builder: (_, setState) => HeroTabs<String>(
            value: value,
            tabs: const [
              HeroTab('a', 'Alpha', Text('First content')),
              HeroTab('b', 'Beta', Text('Second content')),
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
