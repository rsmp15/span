import 'package:flutter/material.dart';
import 'package:span/span.dart';
const families=['button','bookmark-button','like-button','follow-button','lock-toggle','mute-toggle','notification-bell','copy-button','upvote-button'];
void main()=>runApp(const MaterialApp(debugShowCheckedModeBanner:false,home:ActionFixture()));
class ActionFixture extends StatefulWidget{
 const ActionFixture({super.key});
 @override State<ActionFixture> createState()=>_ActionFixtureState();
}
class _ActionFixtureState extends State<ActionFixture>{
 int index=0;String state='Ready';
 @override Widget build(BuildContext context)=>Scaffold(
  appBar:AppBar(title:Text('motion-${families[index]}'),actions:[
    IconButton(tooltip:'Next action demo',onPressed:index+1==families.length?null:()=>setState((){index++;state='Ready';}),icon:const Icon(Icons.navigate_next))]),
  body:SafeArea(child:SingleChildScrollView(padding:const EdgeInsets.all(20),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    SpanMotionFamily(key:ValueKey(index),family:families[index],onChanged:(value)=>setState(()=>state=value)),
    const SizedBox(height:16),Text('Action state: $state'),
  ]))));
}
