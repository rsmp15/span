import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:span/span.dart';

void main(){
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(MaterialApp(theme:spanTheme(),debugShowCheckedModeBanner:false,home:const _Fixture()));
}
class _Section extends StatelessWidget{
  const _Section(this.title,this.state,this.child);
  final String title,state;final Widget child;
  @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
      Text(title,style:const TextStyle(fontSize:18)),
      Semantics(label:'$title state: $state',excludeSemantics:true,child:Text(state,style:const TextStyle(fontSize:14))),
    ]),const SizedBox(height:8),child,
  ]);
}
class _Fixture extends StatefulWidget{
  const _Fixture();
  @override State<_Fixture> createState()=>_FixtureState();
}
class _FixtureState extends State<_Fixture>{
  bool radio=false,popover=false,dialog=false;
  String menu='Closed';
  @override Widget build(BuildContext context)=>Scaffold(body:SafeArea(child:SingleChildScrollView(
    padding:const EdgeInsets.fromLTRB(20,50,20,20),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      _Section('Radio',radio?'B':'A',Row(children:[
        SpanRadio(label:'radio a',isSelected:!radio,onSelectedChange:(_)=>setState(()=>radio=false)),
        const SizedBox(width:12),const Text('A'),const SizedBox(width:30),
        SpanRadio(label:'radio b',isSelected:radio,onSelectedChange:(_)=>setState(()=>radio=true)),
        const SizedBox(width:12),const Text('B'),
      ])),
      const SizedBox(height:24),
      _Section('Popover',popover?'Open':'Closed',Builder(builder:(anchor)=>SpanButton(fullWidth:true,label:'Open popover',onPressed:()async{
        setState(()=>popover=true);
        await SpanPopover.show<void>(anchor,width:240,estimatedHeight:120,builder:(route)=>Column(mainAxisSize:MainAxisSize.min,children:[
          const Text('Popover content'),TextButton(onPressed:()=>Navigator.of(route).pop(),child:const Text('Close popover')),
        ]));
        if(mounted)setState(()=>popover=false);
      }))),
      const SizedBox(height:24),
      _Section('Menu',menu,Builder(builder:(anchor)=>SpanButton(fullWidth:true,label:'Open menu',onPressed:()async{
        setState(()=>menu='Open');
        final result=await SpanMenu.show<String>(anchor,items:const [
          SpanMenuItem(value:'First',title:'First option'),SpanMenuItem(value:'Second',title:'Second option'),
        ]);
        if(mounted)setState(()=>menu=result??'Closed');
      }))),
      const SizedBox(height:24),
      _Section('Dialog',dialog?'Open':'Closed',SpanButton(fullWidth:true,label:'Open dialog',onPressed:()async{
        setState(()=>dialog=true);
        await SpanDialog.show<void>(context,semanticLabel:'motion dialog panel',builder:(route)=>Column(mainAxisSize:MainAxisSize.min,children:[
          const SizedBox(height:80,child:Center(child:Text('Dialog surface'))),
          TextButton(onPressed:()=>Navigator.of(route).pop(),child:const Text('Close dialog')),
        ]));
        if(mounted)setState(()=>dialog=false);
      })),
    ]),
  )));
}
