// beUI Native behavioral adaptation: MIT, Copyright (c) 2026 beUI and Saurabh.
// Upstream: starc007/beui-native @ 2398ef944a08417486b57e2882cb7d887a8b1c3e.
// See MOTION-LICENSE and MOTION.md for scope and attribution.
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'motion_effects.dart';
import 'beui_fidelity.dart';
import 'beui_gestures.dart';
import 'beui_actions.dart';
import 'beui_controls.dart';

/// Independently named native Flutter motion families in the public source tree.
const spanMotionFamilies = <String>[
  'add-to-cart',
  'agent-activity',
  'alert',
  'animated-badge',
  'approval-card',
  'avatar-group',
  'before-after',
  'bookmark-button',
  'bottom-sheet',
  'bouncy-accordion',
  'button',
  'card',
  'checkbox',
  'citations',
  'code-block',
  'color-picker',
  'confetti',
  'copy-button',
  'donut',
  'expandable-control',
  'file-diff',
  'follow-button',
  'image-generation',
  'image-viewer',
  'input',
  'keypad',
  'like-button',
  'line-chart',
  'loader',
  'loading-states',
  'lock-toggle',
  'menu',
  'message',
  'message-bubble',
  'message-scroller',
  'morphing-modal',
  'multi-select',
  'mute-toggle',
  'notification-bell',
  'number',
  'otp-input',
  'prompt-input',
  'radio',
  'range-slider',
  'select',
  'slide-button',
  'sortable-stack',
  'sparkline',
  'star-rating',
  'streaming-response',
  'swipe-deck',
  'swipeable-list',
  'switch',
  'tabs',
  'text-animation',
  'toast',
  'todo-list',
  'tool-approval',
  'tool-result',
  'upvote-button',
  'voice-orb',
  'wheel-picker',
];

const _motionDuration = Duration(milliseconds: 340);
const _motionCurve = Curves.easeOutBack;

/// A reusable pressable surface with native semantics and spring press feedback.
class SpanMotionPress extends StatefulWidget {
  const SpanMotionPress({super.key, required this.child, this.onPressed, this.color, this.padding = const EdgeInsets.all(14)});
  final Widget child;
  final VoidCallback? onPressed;
  final Color? color;
  final EdgeInsetsGeometry padding;
  @override State<SpanMotionPress> createState()=>_SpanMotionPressState();
}
class _SpanMotionPressState extends State<SpanMotionPress> {
  bool down=false;
  @override Widget build(BuildContext context) => Semantics(button:true,enabled:widget.onPressed!=null, child: GestureDetector(
    onTapDown:widget.onPressed==null?null:(_)=>setState(()=>down=true),
    onTapUp:widget.onPressed==null?null:(_)=>setState(()=>down=false),
    onTapCancel:widget.onPressed==null?null:()=>setState(()=>down=false),
    onTap:widget.onPressed,
    child: AnimatedScale(scale:down ? .94 : 1,duration:_motionDuration,curve:_motionCurve,
      child:AnimatedContainer(duration:_motionDuration, padding:widget.padding, decoration:BoxDecoration(
        color: widget.color??Theme.of(context).colorScheme.surfaceContainerHighest,borderRadius:BorderRadius.circular(20)),
        child:widget.child)),
  ));
}

/// A reusable rolling number primitive. Individual value changes animate in from below.
class SpanMotionNumber extends StatelessWidget {
  const SpanMotionNumber({super.key,required this.value,this.style});
  final num value;
  final TextStyle? style;
  @override Widget build(BuildContext context)=>AnimatedSwitcher(duration:_motionDuration,
    transitionBuilder:(child,a)=>ClipRect(child:SlideTransition(position:Tween(begin:const Offset(0,.7),end:Offset.zero).animate(a),child:FadeTransition(opacity:a,child:child))),
    child:Text(value.toString(),key:ValueKey(value),style:style??const TextStyle(fontSize:28,fontWeight:FontWeight.w700)));
}

/// Shared series drawing and horizontal scrubbing for line, sparkline and donut.
class SpanMotionChart extends StatelessWidget {
  const SpanMotionChart({super.key,required this.values,this.kind='line-chart',this.selected=-1,this.onSelect,this.height=170});
  final List<double> values;
  final String kind;
  final int selected;
  final ValueChanged<int>? onSelect;
  final double height;
  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(context,c)=>GestureDetector(
    behavior:HitTestBehavior.opaque,
    onTapDown:(d)=>_select(d.localPosition,Size(c.maxWidth,height)),
    onHorizontalDragUpdate:(d)=>_select(d.localPosition,Size(c.maxWidth,height)),
    child:TweenAnimationBuilder<double>(tween:Tween(begin:0,end:1),duration:const Duration(milliseconds:650),builder:(context,a,_)=>CustomPaint(
      size:Size(c.maxWidth,height),painter:_ChartPainter(values,kind,selected,a,Theme.of(context).colorScheme.primary))),
  ));
  void _select(Offset p,Size size) {
    if(values.isEmpty||onSelect==null)return;
    if(kind=='donut') {
      final delta=p-Offset(size.width/2,size.height/2);
      final angle=(math.atan2(delta.dy,delta.dx)+math.pi/2+math.pi*2)%(math.pi*2);
      final total=values.fold<double>(0,(a,b)=>a+b);
      double end=0; for(var i=0;i<values.length;i++){end+=values[i]/total*math.pi*2;if(angle<=end){onSelect!(i);return;}}
    } else {onSelect!((p.dx/size.width*(values.length-1)).round().clamp(0,values.length-1).toInt());}
  }
}
class _ChartPainter extends CustomPainter {
  _ChartPainter(this.values,this.kind,this.selected,this.reveal,this.color);
  final List<double> values;final String kind;final int selected;final double reveal;final Color color;
  @override void paint(Canvas canvas,Size size) {
    if(values.isEmpty)return;
    final p=Paint()..color=color..style=PaintingStyle.stroke..strokeCap=StrokeCap.round..strokeWidth=3;
    if(kind=='donut'){final total=values.fold<double>(0,(a,b)=>a+b);if(total<=0)return;
      var start=-math.pi/2;for(var i=0;i<values.length;i++){final sweep=values[i]/total*math.pi*2; p.color=([color,Colors.orange,Colors.teal,Colors.purple])[i%4].withValues(alpha:selected<0||selected==i?1:.28);p.strokeWidth=selected==i?21:14;canvas.drawArc(Rect.fromCircle(center:size.center(Offset.zero),radius:math.min(size.width,size.height)*.35),start+.04,math.max(0,sweep-.08)*reveal,false,p);start+=sweep;}return;}
    final lo=values.reduce(math.min);final hi=values.reduce(math.max);final span=math.max(1.0,hi-lo);
    final path=Path(); for(var i=0;i<values.length;i++){final x=i/math.max(1,values.length-1)*size.width;final y=size.height-12-(values[i]-lo)/span*(size.height-24);if(i==0){path.moveTo(x,y);}else{path.lineTo(x,y);}}
    canvas.save();canvas.clipRect(Rect.fromLTWH(0,0,size.width*reveal,size.height));final fill=Path.from(path)..lineTo(size.width,size.height)..lineTo(0,size.height)..close();canvas.drawPath(fill,Paint()..color=color.withValues(alpha:.12));canvas.drawPath(path,p);canvas.restore();if(selected>=0&&selected<values.length){final x=selected/math.max(1,values.length-1)*size.width;final y=size.height-12-(values[selected]-lo)/span*(size.height-24);canvas.drawLine(Offset(x,0),Offset(x,size.height),p..color=color.withValues(alpha:.4));canvas.drawCircle(Offset(x,y),5,Paint()..color=color);}
  }
  @override bool shouldRepaint(_ChartPainter old)=>true;
}

/// Split/reveal view for caller-provided before and after content. Position is controlled.
class SpanMotionBeforeAfter extends StatelessWidget {
  const SpanMotionBeforeAfter({super.key,required this.before,required this.after,required this.position,required this.onChanged});
  final Widget before,after;
  final double position;
  final ValueChanged<double> onChanged;
  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(context,c)=>GestureDetector(
    behavior:HitTestBehavior.opaque,onTapDown:(d)=>onChanged((d.localPosition.dx/c.maxWidth).clamp(0,1).toDouble()),onHorizontalDragUpdate:(d)=>onChanged((position+d.delta.dx/c.maxWidth).clamp(0,1).toDouble()),
    child:ClipRRect(borderRadius:BorderRadius.circular(16),child:Stack(children:[
      SizedBox(height:170,width:double.infinity,child:after),
      ClipRect(clipper:_SplitClip(position),child:SizedBox(height:170,width:double.infinity,child:before)),
      Positioned(left:position*c.maxWidth-2,top:0,bottom:0,child:Container(width:4,color:Colors.white)),
      Positioned(left:(position*c.maxWidth-16).clamp(0,math.max(0,c.maxWidth-32)).toDouble(),top:68,child:const CircleAvatar(radius:16,child:Icon(Icons.swap_horiz,size:18))),
    ])),
  ));
}
class _SplitClip extends CustomClipper<Rect>{
  const _SplitClip(this.position);final double position;
  @override Rect getClip(Size size)=>Rect.fromLTWH(0,0,size.width*position,size.height);
  @override bool shouldReclip(_SplitClip old)=>old.position!=position;
}

/// A repeating motion stage for loaders, shimmering text, voice and particles.
class SpanMotionStage extends StatefulWidget {
  const SpanMotionStage({super.key,required this.kind,this.active=true,this.level=.6,this.height=120});
  final String kind;final bool active;final double level,height;
  @override State<SpanMotionStage> createState()=>_StageState();
}
class _StageState extends State<SpanMotionStage> with SingleTickerProviderStateMixin {
  late final AnimationController timer=AnimationController(vsync:this,duration:const Duration(milliseconds:1600));
  @override void initState(){super.initState();if(widget.active)timer.repeat();}
  @override void didUpdateWidget(SpanMotionStage old){super.didUpdateWidget(old);if(old.active!=widget.active){if(widget.active){timer.repeat();}else{timer.stop();}}}
  @override void dispose(){timer.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:timer,builder:(context,_)=>CustomPaint(size:Size(double.infinity,widget.height),painter:_StagePainter(widget.kind,timer.value,widget.level,Theme.of(context).colorScheme.primary)));
}
class _StagePainter extends CustomPainter{
  const _StagePainter(this.kind,this.t,this.level,this.color);final String kind;final double t,level;final Color color;
  @override void paint(Canvas canvas,Size size){
    final center=size.center(Offset.zero);final p=Paint();
    if(kind=='voice-orb') {for(var i=0;i<5;i++){final r=25+i*6+math.sin(t*math.pi*2+i)*level*5;p.color=color.withValues(alpha:.15+i*.1);canvas.drawCircle(center+Offset(math.cos(t*6+i)*4,math.sin(t*6+i)*4),r,p);}return;}
    if(kind=='confetti'){for(var i=0;i<32;i++){p.color=[color,Colors.orange,Colors.pink,Colors.teal][i%4].withValues(alpha:(1-t*.8));final angle=i*2.4;final dx=math.cos(angle)*t*size.width*.4;final dy=math.sin(angle)*t*40+t*t*60;canvas.save();canvas.translate(center.dx+dx,center.dy+dy);canvas.rotate(t*8+i);canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-3,-5,6,10),const Radius.circular(2)),p);canvas.restore();}return;}
    if(kind=='image-generation'){for(var y=0;y<12;y++){for(var x=0;x<24;x++){p.color=color.withValues(alpha:.16+.28*(1+math.sin(x+y+t*6))/2);canvas.drawRect(Rect.fromLTWH(x*size.width/24,y*size.height/12,size.width/24-1,size.height/12-1),p);}}return;}
    for(var i=0;i<7;i++){p.color=color.withValues(alpha:.35+.65*(1+math.sin(t*math.pi*2-i*.65))/2);canvas.drawCircle(center+Offset((i-3)*17,math.sin(t*math.pi*2-i*.65)*11),4+2*(1+math.sin(t*math.pi*2-i*.65))/2,p);}
  }
  @override bool shouldRepaint(_StagePainter old)=>old.t!=t||old.level!=level||old.kind!=kind||old.color!=color;
}

/// Interactive native preview for a public beUI motion family. Pass [onChanged]
/// to receive semantic state changes (e.g. selected item, quantity, rating,
/// or confirmation). The family widgets are intentionally independent of the
/// original 44 Span core components.
class SpanMotionFamily extends StatefulWidget {
  const SpanMotionFamily({super.key,required this.family,this.onChanged,this.before,this.after});
  final String family;
  final ValueChanged<String>? onChanged;
  final Widget? before,after;
  @override State<SpanMotionFamily> createState()=>_FamilyState();
}
class _FamilyState extends State<SpanMotionFamily> {
  bool selected=false,opened=false,busy=false;
  int quantity=0,index=0,rating=0,count=2;
  double position=.5,rangeValue=25;
  String state='Ready';
  String text='';
  final controller=TextEditingController();
  final names=['Maya','Kai','Noor','Ravi','Lee'];
  final List<String> items=['Inspect data flow','Build component','Verify behavior'];
  final Set<String> picked={};
  final List<String> messages=['How can I help?','Make this easier to use.'];
  List<double> series=[6,8,7,10,9,12,10];
  Color get accent=>Theme.of(context).colorScheme.primary;
  @override void dispose(){controller.dispose();super.dispose();}
  void change(String s, [VoidCallback? update]){setState((){update?.call();state=s;});widget.onChanged?.call(s);}
  Widget action(String label,VoidCallback tap,{IconData? icon, bool active=false})=>SpanMotionPress(
    key:const ValueKey('motion-action'),onPressed:tap,color:active?accent.withValues(alpha:.18):null,
    child:Row(mainAxisSize:MainAxisSize.min,mainAxisAlignment:MainAxisAlignment.center,children:[if(icon!=null)...[AnimatedSwitcher(duration:_motionDuration,transitionBuilder:(c,a)=>ScaleTransition(scale:a,child:c),child:Icon(icon,key:ValueKey(icon),size:20)),const SizedBox(width:8)],Flexible(child:AnimatedSwitcher(duration:_motionDuration,child:Text(label,key:ValueKey(label),style:const TextStyle(fontWeight:FontWeight.w600))))]));
  Widget status(String s)=>Text(s,key:ValueKey(s),style:const TextStyle(fontWeight:FontWeight.w600,fontSize:16));
  Widget panel(Widget child)=>AnimatedContainer(duration:_motionDuration,curve:Curves.easeOutCubic,padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:Theme.of(context).colorScheme.surfaceContainerHighest,borderRadius:BorderRadius.circular(16),border:Border.all(color:accent.withValues(alpha:selected ? .7 : .12))),child:Material(type:MaterialType.transparency,child:child));
  Widget col(List<Widget> c)=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[for(var i=0;i<c.length;i++)... [if(i>0)const SizedBox(height:10),c[i]]]);
  Widget toggle(String off,String on,IconData a,IconData b)=>action(selected?on:off,()=>change(selected?off:on,()=>selected=!selected),icon:selected?b:a,active:selected);
  Widget disclosure(String heading,Widget content)=>col([action(heading,()=>change(opened?'Collapsed':'Expanded',()=>opened=!opened),icon:opened?Icons.expand_less:Icons.expand_more),AnimatedSize(duration:_motionDuration,curve:_motionCurve,alignment:Alignment.topCenter,child:opened?panel(content):const SizedBox.shrink())]);
  Widget progress(String title)=>col([status(title),LinearProgressIndicator(value:busy?null:position),action(busy?'Complete':'Start',()=>change(busy?'Complete':'Working',()=>busy=!busy),icon:busy?Icons.check:Icons.play_arrow)]);
  Widget roll(String title)=>col([status(title),SpanMotionNumber(value:quantity),action('Increase',()=>change('Value: ${quantity+1}',()=>quantity++),icon:Icons.add)]);
  Widget chatBubble(String s,{bool user=false})=>Align(alignment:user?Alignment.centerRight:Alignment.centerLeft,child:AnimatedContainer(duration:_motionDuration,padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:user?accent.withValues(alpha:.18):Theme.of(context).colorScheme.surfaceContainerHighest,borderRadius:BorderRadius.circular(18)),child:Text(s)));
  Widget chat()=>col([for(var i=0;i<messages.length;i++)chatBubble(messages[i],user:i.isOdd),action('Receive message',()=>change('Message received',()=>messages.add('Here is the next step.')))]);
  Widget input({String hint='Email',int? digits,bool prompt=false})=>col([
    TextField(key:const ValueKey('motion-input'),controller:controller,keyboardType:digits!=null?TextInputType.number:TextInputType.text,maxLength:digits,style:const TextStyle(fontSize:16),maxLines:prompt?3:1,inputFormatters:digits!=null?[FilteringTextInputFormatter.digitsOnly]:null,decoration:InputDecoration(labelText:hint,border:OutlineInputBorder(borderRadius:BorderRadius.circular(14)),suffixIcon:animatedStatus()),onChanged:(v)=>change(v.isEmpty?'Ready':v,()=>text=v)),
    action(prompt?'Send':'Validate',()=>change(prompt?'Sent':text.isEmpty?'Invalid':'Success',()=>selected=text.isNotEmpty),icon:prompt?Icons.send:Icons.check),
  ]);
  Widget animatedStatus()=>AnimatedSwitcher(duration:_motionDuration,child:Icon(selected?Icons.check_circle:Icons.edit,key:ValueKey(selected),color:selected?Colors.green:null));
  Widget choices({bool multiple=false,bool tabs=false,bool radio=false})=>col([
    if(tabs) SizedBox(height:44,child:LayoutBuilder(builder:(context,c)=>Stack(children:[
      AnimatedPositioned(left:index*c.maxWidth/3,top:0,bottom:0,width:c.maxWidth/3,duration:_motionDuration,curve:_motionCurve,child:Container(decoration:BoxDecoration(color:accent.withValues(alpha:.2),borderRadius:BorderRadius.circular(16)))),
      Row(children:[for(var i=0;i<3;i++)Expanded(child:InkWell(onTap:()=>change(names[i],()=>index=i),child:Center(child:Text(names[i]))))]),
    ]))) else ...[for(var i=0;i<3;i++)ListTile(
      title:Text(names[i]),leading:Icon(multiple?(picked.contains(names[i])?Icons.check_box:Icons.check_box_outline_blank):(index==i?Icons.radio_button_checked:Icons.radio_button_unchecked),color:accent),
      onTap:()=>change(names[i],(){if(multiple){if(!picked.add(names[i]))picked.remove(names[i]);}else{index=i;}}),
    )],
    if(multiple)Wrap(spacing:6,children:[for(final n in picked)InputChip(label:Text(n),onDeleted:()=>change('Removed $n',()=>picked.remove(n)))]),
    action('Next option',()=>change(names[(index+1)%3],(){index=(index+1)%3;if(multiple)picked.add(names[index]);})),
    if(!multiple)AnimatedSwitcher(duration:_motionDuration,child:Text(names[index],key:ValueKey(index)))
  ]);
  Widget chart(String kind)=>col([SpanMotionChart(values:series,kind:kind,selected:selected?index:-1,onSelect:(v)=>change('Point ${v+1}: ${series[v]}',(){selected=true;index=v;}),height:kind=='sparkline'?70:170),action('Change values',()=>change('Values changed',(){series=series.reversed.toList();index=0;}))]);
  Widget stage(String kind,String label)=>col([SpanMotionStage(kind:kind,active:busy,level:position),action(busy?'Stop $label':'Start $label',()=>change(busy?'Stopped':'Running',()=>busy=!busy),icon:busy?Icons.stop:Icons.play_arrow)]);
  Widget approval(String title)=>panel(col([status(title),Text('Review the details and choose before continuing.'),AnimatedSwitcher(duration:_motionDuration,child:Text(selected?'Approved':opened?'Declined':'Awaiting approval',key:ValueKey('$selected/$opened'))),Row(children:[Expanded(child:action('Approve',()=>change('Approved',(){selected=true;opened=false;}),icon:Icons.check)),const SizedBox(width:8),Expanded(child:SpanMotionPress(onPressed:()=>change('Declined',(){opened=true;selected=false;}),child:const Text('Decline')))])]));
  Widget sheet(String title,{bool morph=false})=>action('Open $title',() async {change('Opened');if(!mounted)return;await showModalBottomSheet<void>(context:context,showDragHandle:true,isScrollControlled:true,builder:(ctx)=>_MotionSheet(title:title,morph:morph));if(mounted)change('Closed');});
  Widget swipeList()=>SpanBeUiSwipeableList(
    items:[for(var i=0;i<items.length;i++)SpanBeUiSwipeItem(items[i],items[i],
      description:'Swipe to reveal actions',actionKey:i==0?const ValueKey('motion-action'):null,
      leftActions:const [SpanBeUiSwipeAction('pin','Pin',Icons.push_pin_outlined)],
      rightActions:const [SpanBeUiSwipeAction('archive','Archive',Icons.archive_outlined,color:Color(0xff059669)),SpanBeUiSwipeAction('delete','Delete',Icons.delete_outline,color:Color(0xffdc2626))])],
    onItemPress:(item)=>change('Opened ${item.title}'),
    onAction:(result)=>change('${result.action.label} ${result.item.title}',(){if(result.action.id!='pin')items.remove(result.item.id);}),
  );
  Widget reorder()=>SpanBeUiSortableStack(
    actionKey:const ValueKey('motion-action'),
    items:[for(final item in items)SpanBeUiSortableItem(item,item,Text(item))],
    onChanged:(ordered)=>change('Reordered',(){items..clear()..addAll(ordered.map((item)=>item.id));}),
  );
  Widget swipeDeck()=>Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:300),child:SpanBeUiSwipeDeck(
    actionKey:const ValueKey('motion-action'),
    items:[for(var i=0;i<names.length;i++)SpanBeUiDeckItem('$i',names[i],
      DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,
        colors:[[const Color(0xff315f91),const Color(0xff087c86),const Color(0xff98516b),const Color(0xff6151a1),const Color(0xff527a5f)][i],const Color(0xff1d2836)])),
        child:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.landscape_outlined,color:Colors.white,size:52),
          const SizedBox(height:12),Text(names[i],style:const TextStyle(color:Colors.white,fontSize:24,fontWeight:FontWeight.w600))]))))],
    onSwipe:(item,direction)=>change(direction==SpanSwipeDirection.right?'Liked ${item.label}':'Passed ${item.label}'),
    onUndo:(item,direction)=>change('Restored ${item.label}'),
  )));
  Widget slide()=>LayoutBuilder(builder:(context,c)=>GestureDetector(onHorizontalDragUpdate:(d)=>setState(()=>position=(position+d.delta.dx/c.maxWidth).clamp(0,1).toDouble()),onHorizontalDragEnd:(_)=>change(position>.8?'Confirmed':'Cancelled',(){selected=position>.8;position=selected?1:0;}),child:Stack(children:[
    Container(height:52,decoration:BoxDecoration(color:Theme.of(context).colorScheme.surfaceContainerHighest,borderRadius:BorderRadius.circular(28)),alignment:Alignment.center,child:Text(selected?'Confirmed':'Slide to confirm')),
    AnimatedPositioned(duration:_motionDuration,left:position*math.max(0,c.maxWidth-52),top:0,child:GestureDetector(key:const ValueKey('motion-action'),onTap:()=>change('Confirmed',(){position=1;selected=true;}),child:CircleAvatar(radius:26,backgroundColor:accent,child:Icon(selected?Icons.check:Icons.arrow_forward,color:Colors.white)))),
  ])));
  Widget toast()=>col([action('Show toast',()=>change('Toast shown',()=>count++),icon:Icons.notifications),AnimatedSize(duration:_motionDuration,child:Column(children:[for(var i=0;i<math.min(count-2,3);i++)Dismissible(key:ValueKey(i+count),onDismissed:(_)=>change('Dismissed',()=>count--),child:panel(Row(children:[const Icon(Icons.check),const SizedBox(width:8),Expanded(child:Text('Changes saved ${i+1}'))])))]))]);
  Widget buildFamily(){switch(widget.family){
    case 'add-to-cart':return Align(alignment:Alignment.centerLeft,child:SpanBeUiAddToCart(key:const ValueKey('motion-action'),quantity:quantity,onChanged:(v)=>change('Quantity: $v',()=>quantity=v)));
    case 'agent-activity':return col([progress('Agent activity'),for(var i=0;i<3;i++)ListTile(leading:Icon(busy&&i==1?Icons.sync:Icons.check_circle_outline),title:Text(items[i]))]);
    case 'alert':return col([action(opened?'Show alert':'Dismiss alert',()=>change(opened?'Shown':'Dismissed',()=>opened=!opened)),AnimatedSize(duration:_motionDuration,child:opened?const SizedBox.shrink():panel(const Text('Your changes have been saved.')))]);
    case 'animated-badge':return col([Center(child:AnimatedContainer(duration:_motionDuration,padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:selected?Colors.green.shade100:Colors.orange.shade100,borderRadius:BorderRadius.circular(20)),child:AnimatedSwitcher(duration:_motionDuration,child:Text(selected?'Synced':'Syncing',key:ValueKey(selected),style:const TextStyle(color:Colors.black))))),toggle('Sync','Synced',Icons.sync,Icons.check)]);
    case 'approval-card':return approval('How focused should the release be?');
    case 'avatar-group':return col([Row(mainAxisAlignment:MainAxisAlignment.center,children:[for(var i=0;i<4;i++)GestureDetector(onTap:()=>change(names[i],()=>index=i),child:AnimatedContainer(duration:_motionDuration,transform:Matrix4.translationValues(0,index==i?-12:0,0),child:CircleAvatar(backgroundColor:accent.withValues(alpha:.2+i*.15),child:Text(names[i][0]))))]),action('+1 member',()=>change(names[(index+1)%names.length],()=>index=(index+1)%names.length)),Text(names[index])]);
    case 'before-after':return col([SpanMotionBeforeAfter(before:widget.before??Container(color:Colors.blueGrey,alignment:Alignment.centerLeft,child:const Text('Before')),after:widget.after??Container(color:Colors.teal,alignment:Alignment.centerRight,child:const Text('After')),position:position,onChanged:(v)=>change('Reveal ${(v*100).round()}%',()=>position=v)),action('Reveal after',()=>change('Revealed',()=>position=0))]);
    case 'bookmark-button':return Align(alignment:Alignment.centerLeft,child:SpanBeUiBookmarkButton(key:const ValueKey('motion-action'),saved:selected,onSavedChange:(v)=>change(v?'Saved':'Unsaved',()=>selected=v)));
    case 'bottom-sheet':return sheet('Bottom sheet');
    case 'bouncy-accordion':return SpanBeUiAccordion(value:opened?(index==0?'one':'two'):null,onChanged:(v)=>change(v==null?'Collapsed':'Expanded',(){opened=v!=null;index=v=='two'?1:0;}),items:const [
      SpanBeUiAccordionItem('one','Does it work in Flutter?',actionKey:ValueKey('motion-action'),content:Text('This native motion surface expands with a spring curve.')),
      SpanBeUiAccordionItem('two','Can I use it in my app?',content:Text('Use the native component and supply your own content.'))
    ]);
    case 'button':return col([Align(alignment:Alignment.centerLeft,child:SpanBeUiButton(key:const ValueKey('motion-action'),label:selected?'Saved':'Save changes',icon:selected?Icons.check:Icons.save_outlined,ripple:true,onPressed:()=>change(selected?'Restore':'Saved',()=>selected=!selected))),Align(alignment:Alignment.centerLeft,child:SpanBeUiButton(label:'Secondary button',variant:SpanBeUiButtonVariant.secondary,onPressed:()=>change('Secondary')))]);
    case 'card':return SpanBeUiSelectableCard(key:const ValueKey('motion-action'),selected:selected,onChanged:(v)=>change(v?'Selected':'Unselected',()=>selected=v),child:col([status('Project card'),const Text('Press to select this surface.') ]));
    case 'checkbox':return Align(alignment:Alignment.centerLeft,child:SpanBeUiCheckbox(key:const ValueKey('motion-action'),checked:selected,label:'Accept terms',onChanged:(v)=>change(v?'Accepted':'Unchecked',()=>selected=v)));
    case 'citations':return disclosure('Sources · 3',col([for(var i=0;i<3;i++)ListTile(leading:Text('${i+1}'),title:Text(['Flutter documentation','Dart language guide','Accessibility reference'][i]))]));
    case 'code-block':return col([panel(const Text('main.dart\nvoid main() {\n  runApp(const App());\n}',style:TextStyle(fontFamily:'monospace'))),action('Copy code',(){Clipboard.setData(const ClipboardData(text:'void main() {}'));change('Copied');},icon:Icons.copy)]);
    case 'color-picker':return col([AnimatedContainer(duration:_motionDuration,height:80,decoration:BoxDecoration(color:HSVColor.fromAHSV(1,position*360,.75,.9).toColor(),borderRadius:BorderRadius.circular(12))),Slider(value:position,onChanged:(v)=>change('Hue ${(v*360).round()}',()=>position=v)),action('Next hue',()=>change('Hue changed',()=>position=(position+.25)%1))]);
    case 'confetti':return stage('confetti','celebration');
    case 'copy-button':return Align(alignment:Alignment.centerLeft,child:SpanBeUiCopyButton(key:const ValueKey('motion-action'),showLabel:true,onCopy:()=>Clipboard.setData(const ClipboardData(text:'Span motion')),onConfirmed:()=>change('Copied')));
    case 'donut':return chart('donut');
    case 'expandable-control':return disclosure('Notifications',const Text('Expanded action control'));
    case 'file-diff':return col([progress('main.dart · changes'),panel(const Text('- old value\n+ new value',style:TextStyle(fontFamily:'monospace')))]);
    case 'follow-button':return col([Align(alignment:Alignment.centerLeft,child:SpanBeUiFollowButton(key:const ValueKey('motion-action'),following:selected,onFollowingChange:(v)=>change(v?'Following':'Unfollowed',()=>selected=v))),if(selected)const Text('Following Maya')]);
    case 'image-generation':return stage('image-generation','generation');
    case 'image-viewer':return action('View image',() async {change('Opened');await showDialog<void>(context:context,builder:(ctx)=>Dialog(child:InteractiveViewer(child:widget.after??Container(height:250,color:accent,alignment:Alignment.center,child:const Icon(Icons.image,size:100,color:Colors.white)))));if(mounted)change('Closed');});
    case 'input':return input();
    case 'keypad':return col([Text(text.isEmpty?'0':text,style:const TextStyle(fontSize:32)),Wrap(spacing:8,runSpacing:8,children:[for(final key in ['1','2','3','4','5','6','7','8','9','.','0','⌫'])SizedBox(width:70,child:OutlinedButton(onPressed:()=>change('Key $key',()=>text=key=='⌫'?(text.isEmpty?'':text.substring(0,text.length-1)):text+key),child:Text(key)))]),action('Clear',()=>change('Cleared',()=>text=''))]);
    case 'like-button':return Align(alignment:Alignment.centerLeft,child:SpanBeUiLikeButton(key:const ValueKey('motion-action'),liked:selected,count:128,onLikedChange:(v)=>change(v?'Liked':'Unliked',()=>selected=v)));
    case 'line-chart':return chart('line-chart');
    case 'loader':return col([Center(child:SpanMotionLoaderEffect(variant:SpanMotionLoaderVariant.values[index%SpanMotionLoaderVariant.values.length],active:busy,size:48)),Text(SpanMotionLoaderVariant.values[index%SpanMotionLoaderVariant.values.length].name),action('Next loader',()=>change('Loader changed',(){index=(index+1)%SpanMotionLoaderVariant.values.length;busy=true;}),icon:Icons.refresh)]);
    case 'loading-states':return col([stage('loading-states','thinking'),progress('Reasoning')]);
    case 'lock-toggle':return Align(alignment:Alignment.centerLeft,child:SpanBeUiLockToggle(key:const ValueKey('motion-action'),locked:selected,onLockedChange:(v)=>change(v?'Locked':'Unlocked',()=>selected=v)));
    case 'menu':return disclosure('Actions',col([TextButton(onPressed:()=>change('Edit'),child:const Text('Edit')),TextButton(onPressed:()=>change('Duplicate'),child:const Text('Duplicate'))]));
    case 'message':return col([ListTile(leading:const CircleAvatar(child:Icon(Icons.person)),title:const Text('Assistant'),subtitle:const Text('Just now')),chat()]);
    case 'message-bubble':return chat();
    case 'message-scroller':return col([SizedBox(height:180,child:ListView(reverse:true,children:[for(final s in messages.reversed)chatBubble(s)])),action('Receive message',()=>change('Received',()=>messages.add('Another message ${messages.length}')))]);
    case 'morphing-modal':return sheet('Morphing modal',morph:true);
    case 'multi-select':return choices(multiple:true);
    case 'mute-toggle':return Align(alignment:Alignment.centerLeft,child:SpanBeUiMuteToggle(key:const ValueKey('motion-action'),muted:selected,onMutedChange:(v)=>change(v?'Muted':'Sound on',()=>selected=v)));
    case 'notification-bell':return col([Align(alignment:Alignment.centerLeft,child:SpanBeUiNotificationBell(count:count,onCountChange:(v)=>change('Cleared',()=>count=v))),Align(alignment:Alignment.centerLeft,child:SpanBeUiButton(key:const ValueKey('motion-action'),label:'New notification',variant:SpanBeUiButtonVariant.outline,onPressed:()=>change('Unread ${count+1}',()=>count++)))]);
    case 'number':return roll('Rolling number');
    case 'otp-input':return col([SpanMotionOtpSlots(controller:controller,invalid:state=='Invalid',success:state=='Success',onChanged:(v)=>change(v.isEmpty?'Ready':v,()=>text=v)),action('Validate',()=>change(text.length==6?'Success':'Invalid',()=>selected=text.length==6),icon:Icons.check)]);
    case 'prompt-input':return input(hint:'Ask anything',prompt:true);
    case 'radio':return Align(alignment:Alignment.centerLeft,child:SpanBeUiRadioGroup(value:names[index%3],onChanged:(v)=>change(v,()=>index=names.indexOf(v)),items:[for(var i=0;i<3;i++)SpanBeUiRadioItem(names[i],names[i],actionKey:i==1?const ValueKey('motion-action'):null)]));
    case 'range-slider':return col([SpanMotionNumber(value:rangeValue.round()),SpanBeUiRangeSlider(key:const ValueKey('motion-action'),value:rangeValue,step:5,onChanged:(v)=>change('Value ${v.round()}',()=>rangeValue=v),label:'Volume',formatValue:(v)=>'${v.round()}%')]);
    case 'select':return disclosure('Select option',choices());
    case 'slide-button':return slide();
    case 'sortable-stack':return reorder();
    case 'sparkline':return chart('sparkline');
    case 'star-rating':return col([Row(mainAxisAlignment:MainAxisAlignment.center,children:[for(var i=1;i<=5;i++)IconButton(onPressed:()=>change('Rating $i',()=>rating=i),icon:AnimatedScale(duration:_motionDuration,curve:_motionCurve,scale:rating==i?1.18:1,child:Icon(i<=rating?Icons.star:Icons.star_border,color:Colors.amber)))]),action('Rate next',()=>change('Rating ${rating%5+1}',()=>rating=rating%5+1))]);
    case 'streaming-response':return col([AnimatedSwitcher(duration:_motionDuration,child:Text(busy?'Generating a response…':'Here is the completed response.',key:ValueKey(busy))),progress('Assistant response')]);
    case 'swipe-deck':return swipeDeck();
    case 'swipeable-list':return swipeList();
    case 'switch':return Align(alignment:Alignment.centerLeft,child:SpanBeUiSwitch(key:const ValueKey('motion-action'),checked:selected,label:'Enable notifications',onChanged:(v)=>change(v?'Enabled':'Disabled',()=>selected=v)));
    case 'tabs':return SpanBeUiTabs(value:names[index%3],onChanged:(v)=>change(v,()=>index=names.indexOf(v)),tabs:[for(var i=0;i<3;i++)SpanBeUiTab(names[i],names[i],actionKey:i==1?const ValueKey('motion-action'):null)],contentBuilder:(_,v)=>Text(v));
    case 'text-animation':return col([SpanMotionTextEffect(text:'Motion belongs in context.',variant:SpanMotionTextVariant.values[index%SpanMotionTextVariant.values.length]),Text(SpanMotionTextVariant.values[index%SpanMotionTextVariant.values.length].name),action('Next text treatment',()=>change('Text treatment changed',()=>index=(index+1)%SpanMotionTextVariant.values.length),icon:Icons.replay)]);
    case 'toast':return toast();
    case 'todo-list':return col([for(var i=0;i<items.length;i++)CheckboxListTile(value:i<index,onChanged:(_)=>change('Completed ${i+1}',()=>index=i+1),title:Text(items[i])),action('Complete next',()=>change('Completed',()=>index=math.min(index+1,items.length)))]);
    case 'tool-approval':return approval('Run the test suite?');
    case 'tool-result':return col([progress('terminal.run'),panel(Text(busy?'Running…':'Finished with exit code 0'))]);
    case 'upvote-button':return Align(alignment:Alignment.centerLeft,child:SpanBeUiUpvoteButton(key:const ValueKey('motion-action'),voted:selected,count:412,onVotedChange:(v)=>change(v?'Voted':'Unvoted',()=>selected=v)));
    case 'voice-orb':return col([SpanMotionStage(kind:'voice-orb',active:busy,level:position),action(busy?'Stop listening':'Listen',()=>change(busy?'Stopped':'Listening',()=>busy=!busy),icon:busy?Icons.stop:Icons.mic),Slider(value:position,onChanged:(v)=>change('Level ${(v*100).round()}',()=>position=v))]);
    case 'wheel-picker':return col([SizedBox(height:156,child:ListWheelScrollView.useDelegate(itemExtent:42,physics:const FixedExtentScrollPhysics(),onSelectedItemChanged:(i)=>change(names[i],()=>index=i),childDelegate:ListWheelChildListDelegate(children:[for(final n in names)Center(child:Text(n,style:const TextStyle(fontSize:20)))]))),action('Next value',()=>change(names[(index+1)%names.length],()=>index=(index+1)%names.length))]);
    default:throw ArgumentError.value(widget.family,'family','Unknown motion family');
  }}
  @override Widget build(BuildContext context)=>col([buildFamily(),Semantics(liveRegion:true,child:Text(state,key:const ValueKey('motion-state')))]);
}

class _MotionSheet extends StatefulWidget {
 const _MotionSheet({required this.title,required this.morph});final String title;final bool morph;
 @override State<_MotionSheet> createState()=>_MotionSheetState();
}
class _MotionSheetState extends State<_MotionSheet>{
 bool detail=false;
 @override Widget build(BuildContext context)=>SafeArea(child:AnimatedSize(duration:_motionDuration,curve:_motionCurve,child:Padding(padding:const EdgeInsets.all(20),child:Column(mainAxisSize:MainAxisSize.min,children:[Text(widget.title,style:const TextStyle(fontSize:20)),if(detail)const SizedBox(height:120,child:Center(child:Text('Details view'))),if(widget.morph)TextButton(onPressed:()=>setState(()=>detail=!detail),child:Text(detail?'Back':'Details')),TextButton(onPressed:()=>Navigator.of(context).pop(),child:const Text('Close'))]))));
}

/// Native adaptation of beUI add-to-cart; see MOTION.md.
class SpanMotionAddToCart extends SpanMotionFamily {
  const SpanMotionAddToCart({super.key, super.onChanged, super.before, super.after}) : super(family: 'add-to-cart');
}
/// Native adaptation of beUI agent-activity; see MOTION.md.
class SpanMotionAgentActivity extends SpanMotionFamily {
  const SpanMotionAgentActivity({super.key, super.onChanged, super.before, super.after}) : super(family: 'agent-activity');
}
/// Native adaptation of beUI alert; see MOTION.md.
class SpanMotionAlert extends SpanMotionFamily {
  const SpanMotionAlert({super.key, super.onChanged, super.before, super.after}) : super(family: 'alert');
}
/// Native adaptation of beUI animated-badge; see MOTION.md.
class SpanMotionAnimatedBadge extends SpanMotionFamily {
  const SpanMotionAnimatedBadge({super.key, super.onChanged, super.before, super.after}) : super(family: 'animated-badge');
}
/// Native adaptation of beUI approval-card; see MOTION.md.
class SpanMotionApprovalCard extends SpanMotionFamily {
  const SpanMotionApprovalCard({super.key, super.onChanged, super.before, super.after}) : super(family: 'approval-card');
}
/// Native adaptation of beUI avatar-group; see MOTION.md.
class SpanMotionAvatarGroup extends SpanMotionFamily {
  const SpanMotionAvatarGroup({super.key, super.onChanged, super.before, super.after}) : super(family: 'avatar-group');
}
/// Native adaptation of beUI bookmark-button; see MOTION.md.
class SpanMotionBookmarkButton extends SpanMotionFamily {
  const SpanMotionBookmarkButton({super.key, super.onChanged, super.before, super.after}) : super(family: 'bookmark-button');
}
/// Native adaptation of beUI bottom-sheet; see MOTION.md.
class SpanMotionBottomSheet extends SpanMotionFamily {
  const SpanMotionBottomSheet({super.key, super.onChanged, super.before, super.after}) : super(family: 'bottom-sheet');
}
/// Native adaptation of beUI bouncy-accordion; see MOTION.md.
class SpanMotionBouncyAccordion extends SpanMotionFamily {
  const SpanMotionBouncyAccordion({super.key, super.onChanged, super.before, super.after}) : super(family: 'bouncy-accordion');
}
/// Native adaptation of beUI button; see MOTION.md.
class SpanMotionButton extends SpanMotionFamily {
  const SpanMotionButton({super.key, super.onChanged, super.before, super.after}) : super(family: 'button');
}
/// Native adaptation of beUI card; see MOTION.md.
class SpanMotionCard extends SpanMotionFamily {
  const SpanMotionCard({super.key, super.onChanged, super.before, super.after}) : super(family: 'card');
}
/// Native adaptation of beUI checkbox; see MOTION.md.
class SpanMotionCheckbox extends SpanMotionFamily {
  const SpanMotionCheckbox({super.key, super.onChanged, super.before, super.after}) : super(family: 'checkbox');
}
/// Native adaptation of beUI citations; see MOTION.md.
class SpanMotionCitations extends SpanMotionFamily {
  const SpanMotionCitations({super.key, super.onChanged, super.before, super.after}) : super(family: 'citations');
}
/// Native adaptation of beUI code-block; see MOTION.md.
class SpanMotionCodeBlock extends SpanMotionFamily {
  const SpanMotionCodeBlock({super.key, super.onChanged, super.before, super.after}) : super(family: 'code-block');
}
/// Native adaptation of beUI color-picker; see MOTION.md.
class SpanMotionColorPicker extends SpanMotionFamily {
  const SpanMotionColorPicker({super.key, super.onChanged, super.before, super.after}) : super(family: 'color-picker');
}
/// Native adaptation of beUI confetti; see MOTION.md.
class SpanMotionConfetti extends SpanMotionFamily {
  const SpanMotionConfetti({super.key, super.onChanged, super.before, super.after}) : super(family: 'confetti');
}
/// Native adaptation of beUI copy-button; see MOTION.md.
class SpanMotionCopyButton extends SpanMotionFamily {
  const SpanMotionCopyButton({super.key, super.onChanged, super.before, super.after}) : super(family: 'copy-button');
}
/// Native adaptation of beUI donut; see MOTION.md.
class SpanMotionDonut extends SpanMotionFamily {
  const SpanMotionDonut({super.key, super.onChanged, super.before, super.after}) : super(family: 'donut');
}
/// Native adaptation of beUI expandable-control; see MOTION.md.
class SpanMotionExpandableControl extends SpanMotionFamily {
  const SpanMotionExpandableControl({super.key, super.onChanged, super.before, super.after}) : super(family: 'expandable-control');
}
/// Native adaptation of beUI file-diff; see MOTION.md.
class SpanMotionFileDiff extends SpanMotionFamily {
  const SpanMotionFileDiff({super.key, super.onChanged, super.before, super.after}) : super(family: 'file-diff');
}
/// Native adaptation of beUI follow-button; see MOTION.md.
class SpanMotionFollowButton extends SpanMotionFamily {
  const SpanMotionFollowButton({super.key, super.onChanged, super.before, super.after}) : super(family: 'follow-button');
}
/// Native adaptation of beUI image-generation; see MOTION.md.
class SpanMotionImageGeneration extends SpanMotionFamily {
  const SpanMotionImageGeneration({super.key, super.onChanged, super.before, super.after}) : super(family: 'image-generation');
}
/// Native adaptation of beUI image-viewer; see MOTION.md.
class SpanMotionImageViewer extends SpanMotionFamily {
  const SpanMotionImageViewer({super.key, super.onChanged, super.before, super.after}) : super(family: 'image-viewer');
}
/// Native adaptation of beUI input; see MOTION.md.
class SpanMotionInput extends SpanMotionFamily {
  const SpanMotionInput({super.key, super.onChanged, super.before, super.after}) : super(family: 'input');
}
/// Native adaptation of beUI keypad; see MOTION.md.
class SpanMotionKeypad extends SpanMotionFamily {
  const SpanMotionKeypad({super.key, super.onChanged, super.before, super.after}) : super(family: 'keypad');
}
/// Native adaptation of beUI like-button; see MOTION.md.
class SpanMotionLikeButton extends SpanMotionFamily {
  const SpanMotionLikeButton({super.key, super.onChanged, super.before, super.after}) : super(family: 'like-button');
}
/// Native adaptation of beUI line-chart; see MOTION.md.
class SpanMotionLineChart extends SpanMotionFamily {
  const SpanMotionLineChart({super.key, super.onChanged, super.before, super.after}) : super(family: 'line-chart');
}
/// Native adaptation of beUI loader; see MOTION.md.
class SpanMotionLoader extends SpanMotionFamily {
  const SpanMotionLoader({super.key, super.onChanged, super.before, super.after}) : super(family: 'loader');
}
/// Native adaptation of beUI loading-states; see MOTION.md.
class SpanMotionLoadingStates extends SpanMotionFamily {
  const SpanMotionLoadingStates({super.key, super.onChanged, super.before, super.after}) : super(family: 'loading-states');
}
/// Native adaptation of beUI lock-toggle; see MOTION.md.
class SpanMotionLockToggle extends SpanMotionFamily {
  const SpanMotionLockToggle({super.key, super.onChanged, super.before, super.after}) : super(family: 'lock-toggle');
}
/// Native adaptation of beUI menu; see MOTION.md.
class SpanMotionMenu extends SpanMotionFamily {
  const SpanMotionMenu({super.key, super.onChanged, super.before, super.after}) : super(family: 'menu');
}
/// Native adaptation of beUI message; see MOTION.md.
class SpanMotionMessage extends SpanMotionFamily {
  const SpanMotionMessage({super.key, super.onChanged, super.before, super.after}) : super(family: 'message');
}
/// Native adaptation of beUI message-bubble; see MOTION.md.
class SpanMotionMessageBubble extends SpanMotionFamily {
  const SpanMotionMessageBubble({super.key, super.onChanged, super.before, super.after}) : super(family: 'message-bubble');
}
/// Native adaptation of beUI message-scroller; see MOTION.md.
class SpanMotionMessageScroller extends SpanMotionFamily {
  const SpanMotionMessageScroller({super.key, super.onChanged, super.before, super.after}) : super(family: 'message-scroller');
}
/// Native adaptation of beUI morphing-modal; see MOTION.md.
class SpanMotionMorphingModal extends SpanMotionFamily {
  const SpanMotionMorphingModal({super.key, super.onChanged, super.before, super.after}) : super(family: 'morphing-modal');
}
/// Native adaptation of beUI multi-select; see MOTION.md.
class SpanMotionMultiSelect extends SpanMotionFamily {
  const SpanMotionMultiSelect({super.key, super.onChanged, super.before, super.after}) : super(family: 'multi-select');
}
/// Native adaptation of beUI mute-toggle; see MOTION.md.
class SpanMotionMuteToggle extends SpanMotionFamily {
  const SpanMotionMuteToggle({super.key, super.onChanged, super.before, super.after}) : super(family: 'mute-toggle');
}
/// Native adaptation of beUI notification-bell; see MOTION.md.
class SpanMotionNotificationBell extends SpanMotionFamily {
  const SpanMotionNotificationBell({super.key, super.onChanged, super.before, super.after}) : super(family: 'notification-bell');
}
/// Native adaptation of beUI otp-input; see MOTION.md.
class SpanMotionOtpInput extends SpanMotionFamily {
  const SpanMotionOtpInput({super.key, super.onChanged, super.before, super.after}) : super(family: 'otp-input');
}
/// Native adaptation of beUI prompt-input; see MOTION.md.
class SpanMotionPromptInput extends SpanMotionFamily {
  const SpanMotionPromptInput({super.key, super.onChanged, super.before, super.after}) : super(family: 'prompt-input');
}
/// Native adaptation of beUI radio; see MOTION.md.
class SpanMotionRadio extends SpanMotionFamily {
  const SpanMotionRadio({super.key, super.onChanged, super.before, super.after}) : super(family: 'radio');
}
/// Native adaptation of beUI range-slider; see MOTION.md.
class SpanMotionRangeSlider extends SpanMotionFamily {
  const SpanMotionRangeSlider({super.key, super.onChanged, super.before, super.after}) : super(family: 'range-slider');
}
/// Native adaptation of beUI select; see MOTION.md.
class SpanMotionSelect extends SpanMotionFamily {
  const SpanMotionSelect({super.key, super.onChanged, super.before, super.after}) : super(family: 'select');
}
/// Native adaptation of beUI slide-button; see MOTION.md.
class SpanMotionSlideButton extends SpanMotionFamily {
  const SpanMotionSlideButton({super.key, super.onChanged, super.before, super.after}) : super(family: 'slide-button');
}
/// Native adaptation of beUI sortable-stack; see MOTION.md.
class SpanMotionSortableStack extends SpanMotionFamily {
  const SpanMotionSortableStack({super.key, super.onChanged, super.before, super.after}) : super(family: 'sortable-stack');
}
/// Native adaptation of beUI sparkline; see MOTION.md.
class SpanMotionSparkline extends SpanMotionFamily {
  const SpanMotionSparkline({super.key, super.onChanged, super.before, super.after}) : super(family: 'sparkline');
}
/// Native adaptation of beUI star-rating; see MOTION.md.
class SpanMotionStarRating extends SpanMotionFamily {
  const SpanMotionStarRating({super.key, super.onChanged, super.before, super.after}) : super(family: 'star-rating');
}
/// Native adaptation of beUI streaming-response; see MOTION.md.
class SpanMotionStreamingResponse extends SpanMotionFamily {
  const SpanMotionStreamingResponse({super.key, super.onChanged, super.before, super.after}) : super(family: 'streaming-response');
}
/// Native adaptation of beUI swipe-deck; see MOTION.md.
class SpanMotionSwipeDeck extends SpanMotionFamily {
  const SpanMotionSwipeDeck({super.key, super.onChanged, super.before, super.after}) : super(family: 'swipe-deck');
}
/// Native adaptation of beUI swipeable-list; see MOTION.md.
class SpanMotionSwipeableList extends SpanMotionFamily {
  const SpanMotionSwipeableList({super.key, super.onChanged, super.before, super.after}) : super(family: 'swipeable-list');
}
/// Native adaptation of beUI switch; see MOTION.md.
class SpanMotionSwitch extends SpanMotionFamily {
  const SpanMotionSwitch({super.key, super.onChanged, super.before, super.after}) : super(family: 'switch');
}
/// Native adaptation of beUI tabs; see MOTION.md.
class SpanMotionTabs extends SpanMotionFamily {
  const SpanMotionTabs({super.key, super.onChanged, super.before, super.after}) : super(family: 'tabs');
}
/// Native adaptation of beUI text-animation; see MOTION.md.
class SpanMotionTextAnimation extends SpanMotionFamily {
  const SpanMotionTextAnimation({super.key, super.onChanged, super.before, super.after}) : super(family: 'text-animation');
}
/// Native adaptation of beUI toast; see MOTION.md.
class SpanMotionToast extends SpanMotionFamily {
  const SpanMotionToast({super.key, super.onChanged, super.before, super.after}) : super(family: 'toast');
}
/// Native adaptation of beUI todo-list; see MOTION.md.
class SpanMotionTodoList extends SpanMotionFamily {
  const SpanMotionTodoList({super.key, super.onChanged, super.before, super.after}) : super(family: 'todo-list');
}
/// Native adaptation of beUI tool-approval; see MOTION.md.
class SpanMotionToolApproval extends SpanMotionFamily {
  const SpanMotionToolApproval({super.key, super.onChanged, super.before, super.after}) : super(family: 'tool-approval');
}
/// Native adaptation of beUI tool-result; see MOTION.md.
class SpanMotionToolResult extends SpanMotionFamily {
  const SpanMotionToolResult({super.key, super.onChanged, super.before, super.after}) : super(family: 'tool-result');
}
/// Native adaptation of beUI upvote-button; see MOTION.md.
class SpanMotionUpvoteButton extends SpanMotionFamily {
  const SpanMotionUpvoteButton({super.key, super.onChanged, super.before, super.after}) : super(family: 'upvote-button');
}
/// Native adaptation of beUI voice-orb; see MOTION.md.
class SpanMotionVoiceOrb extends SpanMotionFamily {
  const SpanMotionVoiceOrb({super.key, super.onChanged, super.before, super.after}) : super(family: 'voice-orb');
}
/// Native adaptation of beUI wheel-picker; see MOTION.md.
class SpanMotionWheelPicker extends SpanMotionFamily {
  const SpanMotionWheelPicker({super.key, super.onChanged, super.before, super.after}) : super(family: 'wheel-picker');
}