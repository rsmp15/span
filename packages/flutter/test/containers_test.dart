import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:span/src/containers.dart';
import 'package:span/src/tokens.dart';

Widget host(Widget child) => MaterialApp(
  theme: spanTheme(),
  home: Scaffold(body: Column(children: [child])),
);
void main() {
  testWidgets('Accordion single selection, disabled state and collapse', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const SpanAccordion(
          items: [
            SpanAccordionItem(
              value: '1',
              title: Text('One'),
              content: Text('First content'),
            ),
            SpanAccordionItem(
              value: '2',
              title: Text('Two'),
              content: Text('Second content'),
            ),
            SpanAccordionItem(
              value: '3',
              title: Text('Disabled'),
              content: Text('Disabled content'),
              disabled: true,
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.text('One'));
    await tester.pumpAndSettle();
    expect(find.text('First content'), findsOneWidget);
    await tester.tap(find.text('Two'));
    await tester.pumpAndSettle();
    expect(find.text('First content'), findsNothing);
    expect(find.text('Second content'), findsOneWidget);
    await tester.tap(find.text('Disabled'));
    await tester.pumpAndSettle();
    expect(find.text('Disabled content'), findsNothing);
    await tester.tap(find.text('Two'));
    await tester.pumpAndSettle();
    expect(find.text('Second content'), findsNothing);
  });
  testWidgets('Accordion multi expands both and emits change values', (
    tester,
  ) async {
    Set<String>? last;
    await tester.pumpWidget(
      host(
        SpanAccordion(
          multiple: true,
          onChanged: (v) => last = v,
          items: const [
            SpanAccordionItem(
              value: '1',
              title: Text('One'),
              content: Text('First content'),
            ),
            SpanAccordionItem(
              value: '2',
              title: Text('Two'),
              content: Text('Second content'),
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.text('One'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Two'));
    await tester.pumpAndSettle();
    expect(last, {'1', '2'});
    expect(find.text('First content'), findsOneWidget);
    expect(find.text('Second content'), findsOneWidget);
  });
  testWidgets('Card composition and surface variants render', (tester) async {
    await tester.pumpWidget(
      host(
        const SpanCard(
          header: Text('Header'),
          body: SpanCardTitle('Title'),
          footer: Text('Footer'),
          variant: SpanSurfaceVariant.secondary,
        ),
      ),
    );
    expect(find.text('Header'), findsOneWidget);
    expect(find.text('Title'), findsOneWidget);
    expect(find.text('Footer'), findsOneWidget);
    expect(
      tester.widget<SpanSurface>(find.byType(SpanSurface)).variant,
      SpanSurfaceVariant.secondary,
    );
  });
  testWidgets('List item invokes onTap only when enabled', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      host(
        SpanListGroup(
          dividers: true,
          children: [
            SpanListGroupItem(title: 'Tap', onTap: () => taps++),
            SpanListGroupItem(
              title: 'Disabled',
              onTap: () => taps++,
              enabled: false,
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.text('Tap'));
    await tester.pump();
    await tester.tap(find.text('Disabled'));
    await tester.pump();
    expect(taps, 1);
    expect(find.byType(SpanSeparator), findsOneWidget);
  });
  testWidgets('Separator respects custom thickness', (tester) async {
    await tester.pumpWidget(host(const SpanSeparator(thickness: 6)));
    expect(tester.getSize(find.byType(SpanSeparator)).height, 6);
  });
  testWidgets('Glass forced fallback and ThemeBackground custom child', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const SizedBox(
          width: 100,
          height: 80,
          child: SpanGlassView(
            forceFallbackColor: true,
            child: SpanThemeBackground(child: Text('Material')),
          ),
        ),
      ),
    );
    expect(find.text('Material'), findsOneWidget);
    expect(find.byType(BackdropFilter), findsNothing);
  });
  testWidgets('Scroll shadows react to scrolling', (tester) async {
    await tester.pumpWidget(
      host(
        SizedBox(
          height: 150,
          child: SpanScrollShadow(
            child: ListView(
              children: List.generate(
                20,
                (i) => SizedBox(height: 50, child: Text('Row $i')),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(
      tester
          .widget<AnimatedOpacity>(
            find.byKey(const ValueKey('hero-shadow-end')),
          )
          .opacity,
      1,
    );
    await tester.drag(find.byType(ListView), const Offset(0, -200));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(
      tester
          .widget<AnimatedOpacity>(
            find.byKey(const ValueKey('hero-shadow-start')),
          )
          .opacity,
      1,
    );
  });
  testWidgets('Skeleton enters loaded state and group hides placeholders', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const SpanSkeleton(
          isLoading: true,
          variant: SpanSkeletonVariant.none,
          height: 40,
          child: Text('Loaded'),
        ),
      ),
    );
    expect(
      tester
          .widget<Opacity>(
            find
                .ancestor(
                  of: find.text('Loaded'),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity,
      0,
    );
    await tester.pumpWidget(
      host(const SpanSkeleton(isLoading: false, child: Text('Loaded'))),
    );
    expect(find.text('Loaded'), findsOneWidget);
    await tester.pumpWidget(
      host(
        const SpanSkeletonGroup(
          isLoading: false,
          isSkeletonOnly: true,
          child: SpanSkeleton(height: 12),
        ),
      ),
    );
    expect(find.byType(SpanSkeleton), findsNothing);
  });
  testWidgets('Spinner size and loading semantics', (tester) async {
    await tester.pumpWidget(host(const SpanSpinner(size: SpanSpinnerSize.lg)));
    expect(tester.getSize(find.byType(SpanSpinner)), const Size(32, 32));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(host(const SpanSpinner(isLoading: false)));
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
      0,
    );
  });
  testWidgets('accordion source layout spring, critical arrow and independent content fade at 50ms', (tester) async {
    await tester.pumpWidget(host(const SpanAccordion(items: [
      SpanAccordionItem(value:'probe', title: Text('Probe'), content:SizedBox(height:96)),
      SpanAccordionItem(value:'follower', title: Text('Follower'), content:Text('Second')),
    ])));
    final follower = find.text('Follower');
    final initialY = tester.getTopLeft(follower).dy;
    final layout = find.byKey(const ValueKey('span-accordion-layout/probe'));
    final fade = find.byKey(const ValueKey('span-accordion-fade/probe'));
    final chevron = find.byKey(const ValueKey('span-accordion-chevron/probe'));
    await tester.tap(find.text('Probe'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds:50));
    const dt = .05, mass = 4.0, damping = 140.0, stiffness = 1600.0;
    final omega = math.sqrt(stiffness/mass);
    final zeta = damping/(2*math.sqrt(stiffness*mass));
    final w1 = omega*math.sqrt(1-zeta*zeta);
    final expected = 1-math.exp(-zeta*omega*dt)*(math.cos(w1*dt)+zeta*omega/w1*math.sin(w1*dt));
    expect(tester.widget<Align>(layout).heightFactor, closeTo(expected,.045));
    expect(tester.widget<Opacity>(fade).opacity, closeTo(const Cubic(0,0,.58,1).transform(.25),.055));
    final arrowW = math.sqrt(1000/4);
    final arrowProgress = 1-math.exp(-arrowW*dt)*(1+arrowW*dt);
    final transform = tester.widget<Transform>(chevron).transform;
    expect(math.atan2(transform.storage[1],transform.storage[0]), closeTo(-math.pi*arrowProgress,.12));
    expect(tester.getTopLeft(follower).dy-initialY, closeTo(112*expected,5.5));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(follower).dy-initialY,closeTo(112,1));
    await tester.tap(find.text('Probe'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds:50));
    expect(layout,findsOneWidget);
    expect(tester.widget<Opacity>(fade).opacity,closeTo(1-const Cubic(.42,0,1,1).transform(.25),.055));
    await tester.pumpAndSettle();
    expect(layout,findsNothing);
    expect(tester.getTopLeft(follower).dy,closeTo(initialY,1));
  });

  testWidgets('accordion reduced animation snaps layout and prevents disabled toggles', (tester) async {
    await tester.pumpWidget(host(const SpanAccordion(animated:false,items:[
      SpanAccordionItem(value:'a', title:Text('A'), content:Text('Contents')),
      SpanAccordionItem(value:'b', title:Text('B'), content:Text('Disabled contents'),disabled:true),
    ])));
    final layout=find.byKey(const ValueKey('span-accordion-layout/a'));
    await tester.tap(find.text('A'));
    await tester.pump();
    expect(tester.widget<Align>(layout).heightFactor,1);
    await tester.tap(find.text('B'));
    await tester.pump();
    expect(find.text('Disabled contents'),findsNothing);
    await tester.tap(find.text('A'));
    await tester.pump();
    expect(layout,findsNothing);
  });

}
