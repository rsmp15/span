import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:span/span.dart';

void main(){
 late BuildContext overlayContext;
 Widget host()=>MaterialApp(home:Scaffold(body:Builder(builder:(context){
   overlayContext=context;
   return const Center(child:Text('Home'));
 })));
 VoidCallback show(String name,{bool top=true,Duration duration=const Duration(seconds:30)}) =>
    SpanToast.show(overlayContext,label:name,top:top,duration:duration);

 testWidgets('newest toast fronts one shelf and actual hide reveals previous', (tester)async{
   await tester.pumpWidget(host());
   final a=show('First');await tester.pumpAndSettle();
   final b=show('Second');await tester.pumpAndSettle();
   final c=show('Third');await tester.pumpAndSettle();
   expect(find.text('First'),findsOneWidget);
   expect(find.text('Second'),findsOneWidget);
   expect(find.text('Third'),findsOneWidget);
   final d=show('Fourth');await tester.pumpAndSettle();
   expect(find.text('First'),findsNothing);
   expect(find.text('Fourth'),findsOneWidget);
   // Programmatic hide has the same idempotent path as close and expiry.
   d();await tester.pumpAndSettle();
   expect(find.text('Fourth'),findsNothing);
   expect(find.text('First'),findsOneWidget);
   c();await tester.pumpAndSettle();b();await tester.pumpAndSettle();a();await tester.pumpAndSettle();
   expect(find.text('First'),findsNothing);
 });

 testWidgets('actual downward bottom swipe dismisses; opposite top swipe returns', (tester)async{
   await tester.pumpWidget(host());
   final a=show('Top notice');await tester.pumpAndSettle();
   await tester.drag(find.text('Top notice'),const Offset(0,25));
   await tester.pumpAndSettle();
   expect(find.text('Top notice'),findsOneWidget);
   a();await tester.pumpAndSettle();
   show('Bottom notice',top:false);await tester.pumpAndSettle();
   await tester.drag(find.text('Bottom notice'),const Offset(0,95));
   await tester.pump(const Duration(milliseconds:300));await tester.pumpAndSettle();
   expect(find.text('Bottom notice'),findsNothing);
 });
}
