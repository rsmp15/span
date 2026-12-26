import 'package:flutter/material.dart';
import 'package:span/span.dart';
void main()=>runApp(MaterialApp(theme:spanTheme(),debugShowCheckedModeBanner:false,home:const _Capture()));
class _Capture extends StatefulWidget{
  const _Capture();
  @override State<_Capture> createState()=>_CaptureState();
}
class _CaptureState extends State<_Capture>{
  final families=['swipe-deck','swipeable-list','sortable-stack','card'];
  var index=0;
  @override
  Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Text('motion-${families[index]}'),actions:[
      IconButton(tooltip:'Next gesture demo',onPressed:index+1<families.length?()=>setState(()=>index++):null,
        icon:const Icon(Icons.navigate_next)),
    ]),
    body:SafeArea(child:SingleChildScrollView(padding:const EdgeInsets.all(20),child:
      SpanMotionFamily(key:ValueKey(index),family:families[index]))),
  );
}
