import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui_flutter_example/main.dart';
void main() {
  testWidgets('gallery exposes component list and filtering', (tester) async {
    await tester.pumpWidget(const GalleryApp());
    expect(componentDemos.length, greaterThanOrEqualTo(40));
    expect(find.text('Component library'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('component-search')), 'button');
    await tester.pump();
    expect(find.text('Button'), findsOneWidget);
  });
}

