import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:span/span.dart';

void main(){
  testWidgets('anchored popover has native 200ms enter/150ms exit and real dismissal', (tester)async{
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:Center(child:Builder(builder:(context)=>TextButton(
      onPressed:()=>SpanPopover.show<void>(context,builder:(route)=>TextButton(
        onPressed:()=>Navigator.of(route).pop(),child:const Text('Dismiss popover'),
      )),child:const Text('Open popover'),
    ))))));
    await tester.tap(find.text('Open popover'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds:80));
    final scale=find.byKey(const ValueKey('span-popup-scale'));
    expect(tester.widget<Transform>(scale).transform.storage[0],inExclusiveRange(.97,1));
    await tester.pumpAndSettle();
    expect(tester.widget<Transform>(scale).transform.storage[0],1);
    await tester.tap(find.text('Dismiss popover'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds:50));
    expect(find.text('Dismiss popover'),findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Dismiss popover'),findsNothing);
  });

  testWidgets('dialog short swipe returns, long swipe really dismisses', (tester)async{
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:Center(child:Builder(builder:(context)=>TextButton(
      onPressed:()=>SpanDialog.show<void>(context,builder:(route)=>const SizedBox(height:100,
        child:Center(child:Text('Dialog surface')))),child:const Text('Open dialog'),
    ))))));
    await tester.tap(find.text('Open dialog'));
    await tester.pumpAndSettle();
    expect(find.text('Dialog surface'),findsOneWidget);
    await tester.drag(find.text('Dialog surface'),const Offset(0,25));
    await tester.pumpAndSettle();
    expect(find.text('Dialog surface'),findsOneWidget);
    await tester.drag(find.text('Dialog surface'),const Offset(0,150));
    await tester.pump(const Duration(milliseconds:350));
    await tester.pumpAndSettle();
    expect(find.text('Dialog surface'),findsNothing);
  });

  testWidgets('menu action commits real selection', (tester)async{
    String? result;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:Center(child:Builder(builder:(context)=>TextButton(
      child:const Text('Open menu'),onPressed:()async{result=await SpanMenu.show<String>(
        context,items:const [SpanMenuItem(value:'a',title:'First'),SpanMenuItem(value:'b',title:'Second')]);},
    ))))));
    await tester.tap(find.text('Open menu'));
    await tester.pumpAndSettle();
    final press=await tester.startGesture(tester.getCenter(find.text('Second')));
    await tester.pump(const Duration(milliseconds:100));
    await press.up();
    await tester.pumpAndSettle();
    expect(result,'b');
  });

  testWidgets('radio selected thumb source changes scale 1.5 to 1 over 300ms', (tester)async{
    var selected=false;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:Center(child:StatefulBuilder(builder:(context,update)=>
      SpanRadio(isSelected:selected,onSelectedChange:(value)=>update(()=>selected=value)))))));
    final thumb=find.byKey(const ValueKey('span-radio-thumb-scale'));
    expect(tester.widget<AnimatedScale>(thumb).scale,1.5);
    await tester.tap(find.byType(SpanRadio));
    await tester.pump();
    expect(tester.widget<AnimatedScale>(thumb).duration,const Duration(milliseconds:300));
    expect(tester.widget<AnimatedScale>(thumb).scale,1);
    await tester.pumpAndSettle();
    expect(selected,isTrue);
  });
}
