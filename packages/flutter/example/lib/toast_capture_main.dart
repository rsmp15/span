import 'package:flutter/material.dart';
import 'package:span/span.dart';

void main()=>runApp(const MaterialApp(debugShowCheckedModeBanner:false,home:ToastFixture()));
class ToastFixture extends StatelessWidget{
 const ToastFixture({super.key});
 @override Widget build(BuildContext context)=>Scaffold(body:Center(child:Column(
    mainAxisSize:MainAxisSize.min,children:[
      const Text('Toast fixture ready',style:TextStyle(fontSize:18)),
      TextButton(onPressed:()=>SpanToast.show(context,label:'First notice',description:'A retained message',duration:const Duration(minutes:4)),child:const Text('Show first')),
      TextButton(onPressed:()=>SpanToast.show(context,label:'Second notice',duration:const Duration(minutes:4)),child:const Text('Show second')),
      TextButton(onPressed:()=>SpanToast.show(context,label:'Bottom notice',top:false,duration:const Duration(minutes:4)),child:const Text('Show bottom')),
    ])));
}
