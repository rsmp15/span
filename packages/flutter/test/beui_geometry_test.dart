import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:span/span.dart';

void main(){
 testWidgets('sortable row includes source border layout while leading grip stays 44dp',(tester)async{
  await tester.pumpWidget(MaterialApp(home:Scaffold(body:SpanBeUiSortableStack(items:const [
   SpanBeUiSortableItem('one','First',Text('First')),
   SpanBeUiSortableItem('two','Second',Text('Second')),
  ],onChanged:(_){}))));
  await tester.pumpAndSettle();
  final grip=find.byKey(const ValueKey('beui-sortable-grip/one'));
  final row=find.descendant(of:find.byKey(const ValueKey('one')),matching:find.byType(Material)).first;
  final a=tester.getRect(row),b=tester.getRect(grip);
  expect(a.height,closeTo(62,.01));expect(b.size,const Size(44,44));
  expect(b.center.dx-a.left,closeTo(27,.01));expect(b.center.dy-a.top,closeTo(31,.01));
 });
 testWidgets('selected card paints source external outline without changing layout or tap behavior',(tester)async{
  var selected=false;final changes=<bool>[];
  await tester.pumpWidget(MaterialApp(home:Scaffold(body:StatefulBuilder(builder:(context,setState)=>Align(alignment:Alignment.topLeft,
    child:SizedBox(width:300,child:SpanBeUiSelectableCard(selected:selected,onChanged:(v)=>setState((){selected=v;changes.add(v);}),
       child:const SizedBox(height:52,child:Text('Actual card')))))))));
  final card=find.byType(SpanBeUiSelectableCard),ring=find.byKey(const ValueKey('beui-card-selection-outline'));
  final initial=tester.getRect(card);
  expect(initial.height,closeTo(102,.1));expect(initial.width,300);
  await tester.tap(card);await tester.pump();await tester.pumpAndSettle();
  final root=tester.getRect(card),outline=tester.getRect(ring);
  expect(changes,[true]);expect(root.size,initial.size);
  expect(outline.left,closeTo(root.left-1,.1));expect(outline.top,closeTo(root.top-1,.1));
  expect(outline.width,closeTo(root.width+2,.1));expect(outline.height,closeTo(root.height+2,.1));
  await tester.tap(card);await tester.pumpAndSettle();expect(changes,[true,false]);
 });
}
