import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:span/span.dart';

Widget host(Widget child)=>MaterialApp(theme:spanTheme(),home:Scaffold(body:Align(
  alignment:Alignment.topLeft,child:SizedBox(width:300,child:child))));

void main(){
  testWidgets('beUI checkbox exact box dimensions and real controlled toggle', (tester)async{
    var checked=false;
    await tester.pumpWidget(host(StatefulBuilder(builder:(context,update)=>Align(
      alignment:Alignment.centerLeft,child:SpanBeUiCheckbox(checked:checked,label:'Accept',
        onChanged:(v)=>update(()=>checked=v)) ))));
    expect(tester.getSize(find.byKey(const ValueKey('beui-checkbox-box'))), const Size(20,20));
    final gesture=await tester.startGesture(tester.getCenter(find.byType(SpanBeUiCheckbox)));
    await tester.pump(const Duration(milliseconds:140));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(checked,true);
    await tester.tap(find.byType(SpanBeUiCheckbox));
    await tester.pumpAndSettle();
    expect(checked,false);
  });
  testWidgets('beUI accordion moves actual follower and closes again', (tester)async{
    String? opened;
    await tester.pumpWidget(host(StatefulBuilder(builder:(context,update)=>SpanBeUiAccordion(
      value:opened,onChanged:(v)=>update(()=>opened=v),items:const [
        SpanBeUiAccordionItem('probe','Probe',content:SizedBox(height:96)),
        SpanBeUiAccordionItem('follower','Follower',content:Text('Content')),
      ],
    ))));
    await tester.pumpAndSettle();
    final follower=find.text('Follower');
    final initial=tester.getTopLeft(follower).dy;
    await tester.tap(find.text('Probe'));
    await tester.pumpAndSettle();
    final expanded=tester.getTopLeft(follower).dy;
    expect(opened,'probe');
    expect(expanded-initial,greaterThan(96));
    await tester.tap(find.text('Probe'));
    await tester.pumpAndSettle();
    expect(opened,isNull);
    expect(tester.getTopLeft(follower).dy,closeTo(initial,.5));
  });
  testWidgets('beUI cart morphs actual width and all four quantity transitions', (tester)async{
    var quantity=0;
    await tester.pumpWidget(host(StatefulBuilder(builder:(context,update)=>Align(
      alignment:Alignment.centerLeft,child:SpanBeUiAddToCart(quantity:quantity,onChanged:(v)=>update(()=>quantity=v))))));
    final cart=find.byType(SpanBeUiAddToCart);
    await tester.pumpAndSettle();
    expect(tester.getSize(cart).height,40);
    await tester.tap(find.text('Add to cart'));
    await tester.pumpAndSettle();
    expect(quantity,1);
    expect(tester.getSize(cart).width,closeTo(112,.5));
    final bounds=tester.getRect(cart);
    await tester.tapAt(Offset(bounds.right-20,bounds.center.dy));
    await tester.pumpAndSettle();expect(quantity,2);
    await tester.tapAt(Offset(bounds.left+20,bounds.center.dy));
    await tester.pumpAndSettle();expect(quantity,1);
    await tester.tapAt(Offset(bounds.left+20,bounds.center.dy));
    await tester.pumpAndSettle();expect(quantity,0);
    expect(tester.getSize(cart).height,40);
  });
}
