import 'dart:ui' show SemanticsFlag;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show debugDumpSemanticsTree, DebugSemanticsDumpOrder;
import 'package:flutter_test/flutter_test.dart';
import 'package:span/span.dart';
import 'package:span_example/glass_demo.dart';
import 'package:span_example/main.dart';

Future<void> verifyGlassInteractions(WidgetTester tester,{Future<void> Function(String family)? onOpen,Future<void> Function(String family)? onAfter}) async {
  Future<void> open(String family) async {
    await tester.pumpWidget(GalleryApp(
      key: ValueKey(family), initialComponent: 'glass-$family',
    ));
    await tester.pump(const Duration(milliseconds: 500));
    await onOpen?.call(family);
  }

  Future<void> activate(Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(tester.takeException(), isNull);
  }

  void status(String value) => expect(
    tester.widget<Text>(find.byKey(const ValueKey('glass-status'))).data,
    value,
  );

  await open('button');
  await activate(find.text('Continue'));
  status('Pressed');
  await onAfter?.call('button');

  await open('toolbar');
  await activate(find.text('Like'));
  status('Liked');
  await onAfter?.call('toolbar');

  await open('tab-bar');
  await activate(find.text('Explore').first);
  status('Explore');
  await onAfter?.call('tab-bar');

  await open('navigation-bar');
  await activate(find.byIcon(Icons.more_horiz).first);
  status('More');
  await onAfter?.call('navigation-bar');

  await open('morphing-controls');
  await activate(find.byTooltip('Join glass controls'));
  status('Joined');
  await onAfter?.call('morphing-controls-joined');
  await activate(find.byTooltip('Separate glass controls'));
  status('Separated');
  await onAfter?.call('morphing-controls');

  await open('sheet');
  await activate(find.text('Open sheet'));
  expect(find.text('Choose appearance'), findsOneWidget);
  await activate(find.text('Dark').first);
  status('Dark');
  await onAfter?.call('sheet');

  await open('search-bar');
  final editing = find.byType(EditableText).first;
  await tester.enterText(editing, 'Mountains');
  await tester.pump(const Duration(milliseconds: 400));
  status('Search: Mountains');
  await onAfter?.call('search-bar');
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pump();

  await open('segmented-control');
  final segmented=find.byType(SpanGlassSegmentedControl);
  final segmentRect=tester.getRect(segmented);
  await tester.tapAt(Offset(segmentRect.left+segmentRect.width*.84,segmentRect.center.dy));
  await tester.pump(const Duration(milliseconds:600));
  status('Saved');
  await onAfter?.call('segmented-control');

  await open('slider');
  final slider = find.byType(SpanGlassSlider);
  await tester.ensureVisible(slider);
  final box = tester.getRect(slider);
  await tester.tapAt(Offset(box.right - 12, box.center.dy));
  await tester.pump(const Duration(milliseconds: 600));
  expect(tester.widget<SpanGlassSlider>(slider).value, greaterThan(.35));
  expect(tester.takeException(), isNull);
  await onAfter?.call('slider');

  await open('switch');
  await activate(find.byType(SpanGlassSwitch));
  status('On');
  await onAfter?.call('switch');

  await open('menu');
  await activate(find.text('Actions'));
  await activate(find.text('Rename').first);
  status('Rename');
  await onAfter?.call('menu');

  await open('card');
  await activate(find.text('Save collection'));
  status('Saved');
  await onAfter?.call('card');
}

void main() {
  testWidgets('glass search has an explicit accessible field label', (tester) async {
    final handle=tester.ensureSemantics();
    try {
      await tester.pumpWidget(const GalleryApp(initialComponent:'glass-search-bar'));
      await tester.pump(const Duration(milliseconds:400));
      final editable=tester.getSemantics(find.byType(TextField)).getSemanticsData();
      if(editable.label!='Find photos'){debugDumpSemanticsTree(DebugSemanticsDumpOrder.traversalOrder);}
      expect(editable.label,'Find photos');
      expect(editable.hasFlag(SemanticsFlag.isTextField),isTrue);
    } finally {handle.dispose();}
  });
  testWidgets('explicit plain quality follows the actual modal route', (tester) async {
    tester.view.devicePixelRatio=2.625;tester.view.physicalSize=const Size(1080,2400);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const GalleryApp(initialComponent:'glass-sheet'));
    await tester.pump(const Duration(milliseconds:400));
    await tester.tap(find.byKey(const ValueKey('glass-quality')));
    await tester.pump(const Duration(milliseconds:400));
    await tester.tap(find.text('Open sheet'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds:700));
    expect(find.ancestor(of:find.byType(SpanGlassSheet),matching:find.byType(GlassQualityScope)),findsOneWidget);
    await tester.ensureVisible(find.text('Dark'));
    await tester.tap(find.text('Dark'));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byType(SpanGlassSheet),findsNothing);
    expect(find.text('Dark'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });

  testWidgets('stock Flutter dark host and high-contrast fallback use explicit actual palette', (tester) async {
    await tester.pumpWidget(const GalleryApp(initialComponent:'glass-card',initialBrightness:Brightness.dark));
    await tester.pump(const Duration(milliseconds:400));
    final palette=tester.widget<LiquidGlassTheme>(find.byType(LiquidGlassTheme).first);
    expect(palette.colors,LiquidGlassColors.dark);
    await tester.pumpWidget(MaterialApp(theme:spanTheme(),home:MediaQuery(data:const MediaQueryData(highContrast:true),
      child:const Scaffold(body:GlassDemo(family:'button')))));
    await tester.pump(const Duration(milliseconds:400));
    expect(find.text('Translucent fallback'),findsOneWidget);
  });

  testWidgets('12 glass showcase families register and render in default and fallback', (tester) async {
    for (final family in glassFamilies) {
      await tester.pumpWidget(GalleryApp(
        key: ValueKey(family), initialComponent: 'glass-$family',
      ));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byKey(ValueKey('glass-stage/$family')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: family);
      final toggle = find.byKey(const ValueKey('glass-quality'));
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Translucent fallback'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: '$family fallback');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }
  });

  testWidgets('glass controls perform real state changes, menus, input and modal routes',
      verifyGlassInteractions);
}
