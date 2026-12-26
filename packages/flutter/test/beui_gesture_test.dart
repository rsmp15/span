import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:span/span.dart';

Widget _host(Widget child)=>MaterialApp(theme:spanTheme(),home:Scaffold(body:SingleChildScrollView(
  child:Center(child:SizedBox(width:300,child:child)),
)));

Future<void> verifyGestures(WidgetTester tester) async {
  final decisions=<SpanBeUiDeckDecision>[];
  await tester.pumpWidget(_host(SpanBeUiSwipeDeck(
    items:const [
      SpanBeUiDeckItem('a','Alpha',Center(child:Text('Alpha'))),
      SpanBeUiDeckItem('b','Beta',Center(child:Text('Beta'))),
      SpanBeUiDeckItem('c','Gamma',Center(child:Text('Gamma'))),
    ],
    onChanged:(value){decisions..clear()..addAll(value);},
  )));
  final card=find.byKey(const ValueKey('beui-deck-gesture'));
  await tester.drag(card,const Offset(160,0));
  await tester.pumpAndSettle();
  expect(decisions.single.id,'a');
  expect(decisions.single.direction,SpanSwipeDirection.right);
  await tester.tap(find.byTooltip('Undo'));
  await tester.pumpAndSettle();
  expect(decisions,isEmpty);

  SpanBeUiSwipeResult? result;
  await tester.pumpWidget(_host(SpanBeUiSwipeableList(
    items:const [SpanBeUiSwipeItem('review','Review',actionKey:ValueKey('test-row'),
      rightActions:[SpanBeUiSwipeAction('archive','Archive',Icons.archive_outlined)])],
    onAction:(value)=>result=value,
  )));
  await tester.pumpAndSettle();
  await tester.drag(find.byKey(const ValueKey('test-row')),const Offset(-55,0));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Archive'));
  await tester.pumpAndSettle();
  expect(result?.action.id,'archive');
  expect(result?.fullSwipe,isFalse);
  await tester.drag(find.byKey(const ValueKey('test-row')),const Offset(-230,0));
  await tester.pump(const Duration(milliseconds:400));
  await tester.pumpAndSettle();
  expect(result?.fullSwipe,isTrue);

  var ids=['a','b','c'];
  await tester.pumpWidget(_host(SpanBeUiSortableStack(
    items:const [
      SpanBeUiSortableItem('a','Alpha',Text('Alpha')),
      SpanBeUiSortableItem('b','Beta',Text('Beta')),
      SpanBeUiSortableItem('c','Gamma',Text('Gamma')),
    ],
    onChanged:(items)=>ids=items.map((item)=>item.id).toList(),
  )));
  await tester.pumpAndSettle();
  final handle=find.byKey(const ValueKey('beui-sortable-grip/a'));
  expect(tester.getSize(handle),const Size(44,44));
  expect(tester.getCenter(handle).dx,lessThan(tester.getCenter(find.text('Alpha')).dx));
  final drag=await tester.startGesture(tester.getCenter(handle));
  await tester.pump(const Duration(milliseconds:100));
  await drag.moveBy(const Offset(0,160));
  await tester.pump(const Duration(milliseconds:300));
  await drag.up();
  await tester.pumpAndSettle();
  expect(ids.first,isNot('a'));
  await tester.tap(find.text('Undo'));
  await tester.pumpAndSettle();
  expect(ids,['a','b','c']);

  var selected=false;
  await tester.pumpWidget(_host(StatefulBuilder(builder:(context,update)=>SpanBeUiSelectableCard(
    child:const Text('Select this card'),selected:selected,onChanged:(value)=>update(()=>selected=value),
  ))));
  await tester.tap(find.text('Select this card'));
  await tester.pumpAndSettle();
  expect(selected,isTrue);
}
void main(){
  testWidgets('actual directional deck swipe/undo, two-sided reveal/full swipe, handle reorder/undo, card selection',verifyGestures);
}
