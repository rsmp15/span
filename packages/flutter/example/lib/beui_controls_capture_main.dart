import 'package:flutter/material.dart';
import 'package:span/span.dart';

void main()=>runApp(const MaterialApp(debugShowCheckedModeBanner:false,home:ControlFixture()));

const families=['radio','switch','range-slider','tabs'];
class ControlFixture extends StatefulWidget{
  const ControlFixture({super.key});
  @override State<ControlFixture> createState()=>_ControlFixtureState();
}
class _ControlFixtureState extends State<ControlFixture>{
  int family=0;String radio='a',tab='short';bool enabled=false;double slider=25;
  String get status=>switch(families[family]){
    'radio'=>'Radio state: ${radio.toUpperCase()}',
    'switch'=>'Switch state: ${enabled?'On':'Off'}',
    'range-slider'=>'Slider state: ${slider.round()}',
    _=>'Tabs state: ${tab=='short'?'Short':'Longer tab'}',
  };
  @override Widget build(BuildContext context)=>Scaffold(
    backgroundColor:const Color(0xfffcfcfc),
    appBar:AppBar(title:Text('motion-${families[family]}'),actions:[IconButton(tooltip:'Next control demo',
      onPressed:()=>setState(()=>family=(family+1)%families.length),icon:const Icon(Icons.arrow_forward))]),
    body:SafeArea(child:SingleChildScrollView(padding:const EdgeInsets.all(20),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(status,style:const TextStyle(fontSize:18,fontWeight:FontWeight.w600)),
      const SizedBox(height:16),
      switch(families[family]){
        'radio'=>SpanBeUiRadioGroup(value:radio,onChanged:(v)=>setState(()=>radio=v),items:const [
          SpanBeUiRadioItem('a','Option A'),SpanBeUiRadioItem('b','Option B'),SpanBeUiRadioItem('c','Unavailable',disabled:true)]),
        'switch'=>SpanBeUiSwitch(checked:enabled,label:'Enable notifications',onChanged:(v)=>setState(()=>enabled=v)),
        'range-slider'=>SpanBeUiRangeSlider(value:slider,step:5,label:'Volume',formatValue:(v)=>'${v.round()}%',
          onChanged:(v)=>setState(()=>slider=v)),
        _=>SpanBeUiTabs(value:tab,onChanged:(v)=>setState(()=>tab=v),tabs:const [
          SpanBeUiTab('short','Short'),SpanBeUiTab('long','Longer tab')],
          contentBuilder:(_,v)=>Text(v=='short'?'Short content':'Longer content')),
      },
    ]))),
  );
}
