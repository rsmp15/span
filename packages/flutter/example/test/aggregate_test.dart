import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:span_example/main.dart';
import 'package:span_example/glass_demo.dart';
import 'package:span_example/advanced_demo.dart';
import 'package:span/span.dart';
void main(){
 testWidgets('aggregate exposes 133 distinct native component routes', (tester) async{
   expect(componentDemos.length,133);
   for(final id in glassFamilies){expect(componentDemos.containsKey('glass-$id'),isTrue);}
   for(final id in advancedFamilies){expect(componentDemos.containsKey(id),isTrue);}
   for(final id in spanMotionFamilies){expect(componentDemos.containsKey('motion-$id'),isTrue);}
   await tester.pumpWidget(const GalleryApp());
   expect(find.text('133 native Flutter component previews'),findsOneWidget);
   await tester.enterText(find.byKey(const ValueKey('component-search')),'number stepper');
   await tester.pumpAndSettle();
   await tester.tap(find.byKey(const ValueKey('nav/number-stepper')));
   await tester.pumpAndSettle();
   await tester.tap(find.byTooltip('Increase'));
   await tester.pumpAndSettle();
   expect(find.text('Quantity 3'),findsOneWidget);
 });
}
