import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui_flutter/src/actions.dart';
import 'package:heroui_flutter/src/tokens.dart';

Widget host(Widget child) => MaterialApp(
  theme: heroTheme(),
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
            HeroButton(label: 'Active', onPressed: () => count++),
            HeroButton(
              label: 'Disabled',
              disabled: true,
              onPressed: () => count++,
            ),
            HeroButton(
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
            HeroCloseButton(onPressed: () => count++),
            HeroLinkButton(label: 'Terms', onPressed: () => count++),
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
        HeroPressableFeedback(
          onPressed: () => count++,
          child: const Padding(padding: EdgeInsets.all(20), child: Text('Tap')),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Tap')),
    );
    await tester.pump(const Duration(milliseconds: 140));
    expect(
      tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
      .985,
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
            HeroAvatar(fallback: 'AB', size: HeroActionSize.lg),
            HeroChip(
              label: 'Success',
              color: HeroActionColor.success,
              variant: HeroChipVariant.soft,
            ),
            HeroChip(
              label: 'Danger',
              color: HeroActionColor.danger,
              variant: HeroChipVariant.tertiary,
            ),
          ],
        ),
      ),
    );
    expect(find.text('AB'), findsOneWidget);
    expect(find.text('Success'), findsOneWidget);
    expect(find.text('Danger'), findsOneWidget);
    expect(tester.getSize(find.byType(HeroAvatar)), const Size(64, 64));
  });
  testWidgets('TagGroup selection, disabled tags, removal', (tester) async {
    Set<String> selected = {'a'};
    List<HeroTag> tags = [
      const HeroTag('a', 'Alpha'),
      const HeroTag('b', 'Beta'),
      const HeroTag('c', 'Disabled', disabled: true),
    ];
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (context, setState) => HeroTagGroup(
            tags: tags,
            selected: selected,
            mode: HeroTagSelectionMode.single,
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
            HeroText('Heading', type: HeroTextType.h1),
            HeroDescription('Error', isInvalid: true),
            HeroDescription('Disabled', isDisabled: true),
          ],
        ),
      ),
    );
    expect(tester.widget<Text>(find.text('Heading')).style!.fontSize, 36);
    expect(
      tester.widget<Text>(find.text('Error')).style!.color,
      HeroTokens.light.danger,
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
