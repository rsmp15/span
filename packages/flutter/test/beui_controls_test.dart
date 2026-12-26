import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:span/span.dart';

void main(){
  testWidgets('radio keeps one 8dp traveling dot and source ring spacing', (tester) async{
    var selected='a';final changes=<String>[];
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:StatefulBuilder(builder:(context,setState)=>Align(alignment:Alignment.topLeft,
      child:SpanBeUiRadioGroup(value:selected,onChanged:(v)=>setState((){selected=v;changes.add(v);}),items:const [
        SpanBeUiRadioItem('a','First',actionKey:ValueKey('radio-a')),
        SpanBeUiRadioItem('b','Second',actionKey:ValueKey('radio-b')),
        SpanBeUiRadioItem('c','Disabled',disabled:true,actionKey:ValueKey('radio-c')),
      ]))))));
    await tester.pumpAndSettle();
    final dot=find.byKey(const ValueKey('beui-radio-dot'));
    expect(dot,findsOneWidget);expect(tester.getSize(dot),const Size(8,8));
    final first=tester.getCenter(dot).dy;
    await tester.tap(find.byKey(const ValueKey('radio-b')));expect(changes,['b']);await tester.pump();
    await tester.pump(); // post-layout source spring starts on the next frame
    await tester.pump(const Duration(milliseconds:80));
    final moving=tester.getCenter(dot).dy;
    expect(moving,greaterThan(first));expect(moving,lessThan(first+32));
    await tester.pumpAndSettle();expect(tester.getCenter(dot).dy-first,closeTo(32,.5));
    expect(changes,['b']);
    await tester.tap(find.byKey(const ValueKey('radio-c')));await tester.pumpAndSettle();expect(changes,['b']);
  });
  testWidgets('switch source geometry, press width and real controlled toggle', (tester) async{
    var on=false;final changes=<bool>[];
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:StatefulBuilder(builder:(context,setState)=>Align(alignment:Alignment.topLeft,
      child:SpanBeUiSwitch(checked:on,label:'Alerts',onChanged:(v)=>setState((){on=v;changes.add(v);})))),
    )));
    final track=find.byKey(const ValueKey('beui-switch-track')),thumb=find.byKey(const ValueKey('beui-switch-thumb'));
    expect(tester.getSize(track),const Size(48,28));expect(tester.getSize(thumb),const Size(20,20));
    final first=tester.getCenter(thumb).dx;
    final press=await tester.startGesture(tester.getCenter(track));
    try {
      await tester.pump();await tester.pump(const Duration(milliseconds:180));
      expect(tester.getSize(thumb).width,greaterThan(20));
    } finally {await press.up();}
    await tester.pumpAndSettle();
    expect(changes,[true]);expect(tester.getCenter(thumb).dx-first,closeTo(20,.6));
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:SpanBeUiSwitch(checked:true,onChanged:null,disabled:true,label:'Disabled'))));
    expect(tester.getSize(track),const Size(48,28));
    await tester.tap(track);await tester.pump(const Duration(milliseconds:450));await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
  });
  testWidgets('unmount during native switch press does not use dead state',(tester) async{
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:SpanBeUiSwitch(checked:false,onChanged:(_){},label:'Held'))));
    final press=await tester.startGesture(tester.getCenter(find.byKey(const ValueKey('beui-switch-track'))));
    await tester.pump();await tester.pump(const Duration(milliseconds:80));
    await tester.pumpWidget(const SizedBox.shrink());await press.cancel();
    expect(tester.takeException(),isNull);
  });
  test('range slider terminal max participates in uneven steps', (){
    expect(spanBeUiSnapSliderValue(.96,0,1,.3),1);
    expect(spanBeUiSnapSliderValue(.76,0,1,.3),.9);
    expect(spanBeUiSnapSliderValue(10,20,20,5),20);
    expect(spanBeUiSnapSliderValue(5,0,10,0),5);
  });
  testWidgets('range slider real native tap/drag and completion, source track size', (tester) async{
    var value=25.0;final changes=<double>[],complete=<double>[];
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:StatefulBuilder(builder:(context,setState)=>Align(alignment:Alignment.topLeft,
      child:SizedBox(width:240,child:SpanBeUiRangeSlider(value:value,step:5,onChanged:(v)=>setState((){value=v;changes.add(v);}),
        onSlidingComplete:complete.add)))))));
    final track=find.byKey(const ValueKey('beui-range-track'));
    expect(tester.getSize(track),const Size(240,40));
    final rect=tester.getRect(track);
    await tester.tapAt(Offset(rect.left+10+220*.75,rect.center.dy));await tester.pumpAndSettle();
    expect(value,75);expect(complete.last,75);
    await tester.dragFrom(Offset(rect.left+10+220*.75,rect.center.dy),const Offset(-110,0));await tester.pumpAndSettle();
    expect(value,25);expect(complete.last,25);expect(changes,isNotEmpty);
  });
  testWidgets('tabs real selection glides one indicator across unequal targets', (tester) async{
    var value='short';final selected=<String>[];
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:StatefulBuilder(builder:(context,setState)=>SpanBeUiTabs(
      value:value,onChanged:(v)=>setState((){value=v;selected.add(v);}),
      tabs:const [SpanBeUiTab('short','Short',actionKey:ValueKey('tab-short')),
        SpanBeUiTab('long','Longer tab',actionKey:ValueKey('tab-long')),
        SpanBeUiTab('third','Disabled',disabled:true,actionKey:ValueKey('tab-disabled'))],
      contentBuilder:(_,v)=>Text('Content $v'))))));
    await tester.pumpAndSettle();
    final indicator=find.byKey(const ValueKey('beui-tabs-indicator'));
    final initial=tester.getRect(indicator);
    await tester.tap(find.byKey(const ValueKey('tab-long')));await tester.pump();
    await tester.pump(const Duration(milliseconds:80));
    final moving=tester.getRect(indicator);
    expect(moving.left,greaterThan(initial.left));expect(moving.width,greaterThan(initial.width));
    await tester.pumpAndSettle();
    final end=tester.getRect(indicator);expect(end.left,closeTo(tester.getRect(find.byKey(const ValueKey('tab-long'))).left,.6));
    expect(end.width,closeTo(tester.getSize(find.byKey(const ValueKey('tab-long'))).width,.6));
    expect(selected,['long']);expect(find.text('Content long'),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('tab-disabled')));await tester.pumpAndSettle();expect(selected,['long']);
  });
  testWidgets('reduced motion and selected-only tab icons stay functional in each variant',(tester)async{
    for(final variant in SpanBeUiTabsVariant.values){
      var value='short';await tester.pumpWidget(MaterialApp(home:MediaQuery(data:const MediaQueryData(disableAnimations:true),
        child:Scaffold(body:StatefulBuilder(builder:(context,setState)=>SpanBeUiTabs(value:value,
          onChanged:(v)=>setState(()=>value=v),variant:variant,selectedIconsOnly:true,
          tabs:const [SpanBeUiTab('short','Short',icon:Icons.home,actionKey:ValueKey('reduced-a')),
            SpanBeUiTab('long','Longer tab',icon:Icons.list,actionKey:ValueKey('reduced-b'))]))))));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('reduced-b')));await tester.pump();
      final indicator=tester.getRect(find.byKey(const ValueKey('beui-tabs-indicator')));
      expect(indicator.width,closeTo(tester.getSize(find.byKey(const ValueKey('reduced-b'))).width,.6));
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });
}
