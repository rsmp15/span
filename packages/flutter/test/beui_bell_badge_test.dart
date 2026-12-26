import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:span/span.dart';

void main(){
 for(final brightness in Brightness.values){
  testWidgets('native bell uses source destructive badge palette and rolls actual count in ${brightness.name}',(tester) async{
   int count=2;final changes=<int>[];
   await tester.pumpWidget(MaterialApp(theme:ThemeData(brightness:brightness),home:Scaffold(body:
    StatefulBuilder(builder:(context,setState)=>Column(children:[
      SpanBeUiNotificationBell(count:count,onCountChange:(v)=>setState((){count=v;changes.add(v);})),
      TextButton(onPressed:()=>setState(()=>count++),child:const Text('New notification')),
    ])))));
   final badge=find.byKey(const ValueKey('beui-notification-badge'));
   final decoration=tester.widget<Container>(badge).decoration! as BoxDecoration;
   expect(decoration.color,brightness==Brightness.dark?const Color(0xfff87171):const Color(0xffdc2626));
   expect(tester.widget<Container>(badge).padding,const EdgeInsets.symmetric(horizontal:5));
   await tester.tap(find.text('New notification'));await tester.pump();await tester.pump(const Duration(milliseconds:60));
   expect(find.descendant(of:badge,matching:find.text('2')),findsWidgets);
   expect(find.descendant(of:badge,matching:find.text('3')),findsWidgets);
   await tester.pumpAndSettle();
   await tester.tap(find.byType(SpanBeUiNotificationBell));await tester.pumpAndSettle();
   expect(changes,[0]);expect(badge,findsNothing);expect(tester.takeException(),isNull);
  });
 }
}
