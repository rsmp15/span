import 'package:flutter/material.dart';
import 'package:span/span.dart';

void main()=>runApp(const BellFixture());
class BellFixture extends StatefulWidget{
 const BellFixture({super.key});
 @override State<BellFixture> createState()=>_BellFixtureState();
}
class _BellFixtureState extends State<BellFixture>{
 bool dark=false;int count=0;
 @override Widget build(BuildContext context)=>MaterialApp(
   debugShowCheckedModeBanner:false,
   theme:ThemeData(brightness:Brightness.light,scaffoldBackgroundColor:Colors.white),
   darkTheme:ThemeData(brightness:Brightness.dark,scaffoldBackgroundColor:const Color(0xff151515)),
   themeMode:dark?ThemeMode.dark:ThemeMode.light,
   home:Scaffold(appBar:AppBar(title:const Text('motion-notification-bell'),actions:[
     IconButton(tooltip:dark?'Light theme':'Dark theme',onPressed:()=>setState(()=>dark=!dark),icon:Icon(dark?Icons.light_mode_outlined:Icons.dark_mode_outlined))]),
     body:SafeArea(child:Padding(padding:const EdgeInsets.all(20),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
       Text(dark?'Theme: Dark':'Theme: Light'),const SizedBox(height:8),
       Text('Bell state: $count',style:const TextStyle(fontSize:18,fontWeight:FontWeight.w600)),
       const SizedBox(height:16),SpanBeUiNotificationBell(count:count,onCountChange:(v)=>setState(()=>count=v)),
       const SizedBox(height:16),SpanBeUiButton(label:'New notification',variant:SpanBeUiButtonVariant.outline,onPressed:()=>setState(()=>count++)),
     ])))),
 );
}
