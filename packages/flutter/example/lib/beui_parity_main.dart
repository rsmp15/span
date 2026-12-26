// Matched measurement fixture for the public pinned MIT beUI source controls.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:span/span.dart';

void main(){
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor:Colors.transparent,statusBarIconBrightness:Brightness.dark,
    statusBarBrightness:Brightness.light,systemNavigationBarColor:Colors.transparent,
    systemNavigationBarIconBrightness:Brightness.dark,
  ));
  runApp(MaterialApp(debugShowCheckedModeBanner:false,theme:spanTheme(),home:const _Fixture()));
}

class _Section extends StatelessWidget {
  const _Section({required this.title,required this.state,required this.child});
  final String title,state;final Widget child;
  @override
  Widget build(BuildContext context)=>Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
      Text(title,style:const TextStyle(fontSize:18,height:24.76/18,color:Color(0xff111111),fontWeight:FontWeight.w400)),
      Semantics(label:'$title state: $state',excludeSemantics:true,
        child:Text(state,style:const TextStyle(fontSize:14,height:19.43/14,color:Color(0xff111111),fontWeight:FontWeight.w400))),
    ]),
    const SizedBox(height:8),child,
  ]);
}

class _Fixture extends StatefulWidget{
  const _Fixture();
  @override
  State<_Fixture> createState()=>_FixtureState();
}

class _FixtureState extends State<_Fixture>{
  bool checked=false;String? opened;int quantity=0;
  @override
  Widget build(BuildContext context)=>Scaffold(backgroundColor:Colors.white,
    body:Stack(fit:StackFit.expand,children:[
      Positioned(left:20,right:20,top:90,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        _Section(title:'Checkbox',state:checked?'Selected':'Unselected',child:Align(
          alignment:Alignment.centerLeft,
          child:SpanBeUiCheckbox(checked:checked,label:'Accept',semanticLabel:'motion beui checkbox',
            onChanged:(v)=>setState(()=>checked=v)),
        )),
        const SizedBox(height:24),
        _Section(title:'Accordion',state:opened=='probe'?'Expanded':'Collapsed',
          child:SpanBeUiAccordion(value:opened,onChanged:(v)=>setState(()=>opened=v),items:const [
            SpanBeUiAccordionItem('probe','Motion accordion probe',content:SizedBox(height:96,child:ColoredBox(color:Color(0xffd600a6)))),
            SpanBeUiAccordionItem('follower','Motion follower',content:Text('Follower content')),
          ])),
        const SizedBox(height:24),
        _Section(title:'Cart',state:'$quantity',child:Align(
          alignment:Alignment.centerLeft,
          child:SpanBeUiAddToCart(quantity:quantity,onChanged:(v)=>setState(()=>quantity=v)),
        )),
      ])),
    ]),
  );
}
