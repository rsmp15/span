import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:span/src/actions.dart';
import 'package:span/src/tokens.dart';

Widget host(Widget child) => MaterialApp(
  theme: spanTheme(),
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('Button enabled, disabled and icon only', (tester) async {
    var count = 0;
    await tester.pumpWidget(
      host(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SpanButton(label: 'Active', onPressed: () => count++),
            SpanButton(
              label: 'Disabled',
              disabled: true,
              onPressed: () => count++,
            ),
            SpanButton(
              isIconOnly: true,
              semanticLabel: 'Add',
              child: const Icon(Icons.add),
              onPressed: () => count++,
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.text('Active'));
    await tester.pumpAndSettle();
    expect(count, 1);
    await tester.tap(find.text('Disabled'));
    await tester.pumpAndSettle();
    expect(count, 1);
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(count, 2);
  });
  testWidgets('CloseButton and LinkButton invoke actions', (tester) async {
    int count = 0;
    await tester.pumpWidget(
      host(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SpanCloseButton(onPressed: () => count++),
            SpanLinkButton(label: 'Terms', onPressed: () => count++),
          ],
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terms'));
    await tester.pumpAndSettle();
    expect(count, 2);
  });
  testWidgets('PressableFeedback scale / no feedback', (tester) async {
    int count = 0;
    await tester.pumpWidget(
      host(
        SpanPressableFeedback(
          onPressed: () => count++,
          child: const Padding(padding: EdgeInsets.all(20), child: Text('Tap')),
        ),
      ),
    );
    final width = tester.getSize(find.byType(SpanPressableFeedback)).width;
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Tap')),
    );
    await tester.pump(const Duration(milliseconds: 140));
    expect(
      tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
      closeTo(1 - .015 * 300 / width, .00001),
    );
    await gesture.up();
    await tester.pumpAndSettle();
    expect(count, 1);
  });
  testWidgets('Avatar fallback and sizes, chip variants', (tester) async {
    await tester.pumpWidget(
      host(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            SpanAvatar(fallback: 'AB', size: SpanActionSize.lg),
            SpanChip(
              label: 'Success',
              color: SpanActionColor.success,
              variant: SpanChipVariant.soft,
            ),
            SpanChip(
              label: 'Danger',
              color: SpanActionColor.danger,
              variant: SpanChipVariant.tertiary,
            ),
          ],
        ),
      ),
    );
    expect(find.text('AB'), findsOneWidget);
    expect(find.text('Success'), findsOneWidget);
    expect(find.text('Danger'), findsOneWidget);
    expect(tester.getSize(find.byType(SpanAvatar)), const Size(64, 64));
  });
  testWidgets('TagGroup selection, disabled tags, removal', (tester) async {
    Set<String> selected = {'a'};
    List<SpanTag> tags = [
      const SpanTag('a', 'Alpha'),
      const SpanTag('b', 'Beta'),
      const SpanTag('c', 'Disabled', disabled: true),
    ];
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (context, setState) => SpanTagGroup(
            tags: tags,
            selected: selected,
            mode: SpanTagSelectionMode.single,
            onSelectionChanged: (v) => setState(() => selected = v),
            onRemove: (id) =>
                setState(() => tags = tags.where((t) => t.id != id).toList()),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Beta'));
    await tester.pumpAndSettle();
    expect(selected, {'b'});
    await tester.tap(find.text('Disabled'));
    await tester.pumpAndSettle();
    expect(selected, {'b'});
    await tester.tap(find.byIcon(Icons.close).first);
    await tester.pumpAndSettle();
    expect(find.text('Alpha'), findsNothing);
  });
  testWidgets('Typography and description state colors', (tester) async {
    await tester.pumpWidget(
      host(
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SpanText('Heading', type: SpanTextType.h1),
            SpanDescription('Error', isInvalid: true),
            SpanDescription('Disabled', isDisabled: true),
          ],
        ),
      ),
    );
    expect(tester.widget<Text>(find.text('Heading')).style!.fontSize, 36);
    expect(
      tester.widget<Text>(find.text('Error')).style!.color,
      SpanTokens.light.danger,
    );
    expect(
      tester
          .widget<Opacity>(
            find
                .ancestor(
                  of: find.text('Disabled'),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity,
      .5,
    );
  });
}
