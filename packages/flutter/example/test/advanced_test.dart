import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:span/span.dart';
import 'package:span_example/advanced_demo.dart';
import 'package:span_example/main.dart';

Future<void> verifyAdvancedInteractions(WidgetTester tester) async {
  Future<void> open(String id) async {
    await tester.pumpWidget(GalleryApp(key: ValueKey(id), initialComponent: id));
    await tester.pumpAndSettle();
  }
  Future<void> tap(Finder target) async {
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }
  void status(String expected) => expect(
    tester.widget<Text>(find.byKey(const ValueKey('advanced-status'))).data, expected);

  await open('autocomplete');
  await tester.enterText(find.byType(TextField), 'Sea');
  await tester.pumpAndSettle();
  await tap(find.text('Seattle'));
  status('Selected Seattle');

  await open('combo-box');
  await tester.enterText(find.byType(TextField).first, 'Custom');
  await tester.pumpAndSettle();
  await tap(find.byTooltip('Use typed value'));
  status('Saved Custom');

  await open('morph-tabs');
  await tap(find.text('Month'));
  status('Month');

  await open('number-stepper');
  await tap(find.byTooltip('Increase'));
  status('Quantity 3');
  await tap(find.byTooltip('Decrease'));
  status('Quantity 2');

  for (final id in ['progress-bar', 'progress-circle']) {
    await open(id);
    await tap(find.text('Advance progress'));
    status('Progress 55%');
  }

  await open('date-picker');
  await tap(find.byType(SpanDatePicker));
  await tap(find.text('13').last);
  await tap(find.text('OK'));
  expect(tester.widget<SpanDatePicker>(find.byType(SpanDatePicker)).value.day, 13);

  await open('flip-card');
  await tap(find.text('Tap to flip'));
  status('Back');
  expect(find.text('Member since 2026'), findsOneWidget);

  await open('timeline');
  await tap(find.text('Delivered').first);
  status('Delivered');

  await open('model-selector');
  await tap(find.byType(DropdownButton<String>));
  await tap(find.text('Deep').last);
  status('Selected deep');

  await open('motion-parallax-carousel');
  final pages = find.byKey(const ValueKey('parallax-pages'));
  await tester.drag(pages, Offset(-tester.getSize(pages).width * .72, 0));
  await tester.pumpAndSettle();
  status('Card 2');

  await open('motion-stack-carousel');
  final stack = find.byKey(const ValueKey('stack-drag'));
  await tester.drag(stack, const Offset(-110, 0));
  await tester.pumpAndSettle();
  status('Card 2');

  await open('motion-swipe-actions');
  final row = find.byKey(const ValueKey('swipe-actions-row'));
  await tester.drag(row, const Offset(-130, 0));
  await tester.pumpAndSettle();
  await tap(find.text('Pin'));
  status('Pinned');

  await open('motion-draggable-card');
  final laneWidth = tester.getSize(find.byType(SpanDraggableCard)).width;
  await tester.drag(find.byKey(const ValueKey('free-draggable-card')), Offset(laneWidth * .75, 0));
  await tester.pumpAndSettle();
  status('Right dock');
}

void main() {
  testWidgets('all 15 advanced families are discoverable and render', (tester) async {
    for (final component in advancedFamilies) {
      expect(componentDemos.containsKey(component), isTrue);
      await tester.pumpWidget(GalleryApp(key: ValueKey(component), initialComponent: component));
      await tester.pumpAndSettle();
      expect(find.byKey(ValueKey('title/$component')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: component);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }
  });

  testWidgets('controls change real UI state and motion responds to direct gestures', verifyAdvancedInteractions);

  testWidgets('swipe actions expose actual semantics only after physical reveal and hide again', (tester) async {
    final semantics=tester.ensureSemantics();
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:SpanAdvancedDemo(family:'motion-swipe-actions'))));
    bool archiveAccessible()=>tester.semantics.simulatedAccessibilityTraversal().any((node)=>node.getSemanticsData().label.split('\n').contains('Archive'));
    expect(archiveAccessible(),isFalse);
    await tester.drag(find.byKey(const ValueKey('swipe-actions-row')),const Offset(-140,0));
    await tester.pumpAndSettle();
    expect(archiveAccessible(),isTrue);
    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();
    expect(find.text('Archived'),findsOneWidget);
    expect(archiveAccessible(),isFalse);
    semantics.dispose();
  });

  testWidgets('attachment view uses caller-owned file metadata and supports removal', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SpanAdvancedDemo(
      family: 'chat-attachment',
      pickAttachments: () async => const [SpanAttachment(id: 'fixture', name: 'notes.txt')],
    ))));
    await tester.tap(find.text('Add attachment'));
    await tester.pumpAndSettle();
    expect(find.text('notes.txt'), findsOneWidget);
    expect(find.text('1 attached'), findsOneWidget);
    final chip = tester.widget<InputChip>(find.byType(InputChip));
    chip.onDeleted!();
    await tester.pumpAndSettle();
    expect(find.text('notes.txt'), findsNothing);
    expect(find.text('0 attached'), findsOneWidget);
  });
}
