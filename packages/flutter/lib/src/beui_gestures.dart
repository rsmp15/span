// Independent native port of public beUI Native MIT gesture behavior.
// Pinned starc007/beui-native 2398ef944a08417486b57e2882cb7d887a8b1c3e.
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/semantics.dart';

const _curve=Cubic(.16,1,.3,1);
const _blue=Color(0xff0285f7),_green=Color(0xff059669),_red=Color(0xffdc2626);
Color _surface(BuildContext c)=>Theme.of(c).brightness==Brightness.dark?const Color(0xff1c1c1c):const Color(0xfff5f5f5);
Color _background(BuildContext c)=>Theme.of(c).brightness==Brightness.dark?const Color(0xff151515):const Color(0xfffcfcfc);
Color _sourceBorder(BuildContext c)=>Theme.of(c).brightness==Brightness.dark?Colors.white.withValues(alpha:.05):const Color(0xff0b0b0b).withValues(alpha:.06);
bool _reduce(BuildContext c,bool animated)=>!animated||MediaQuery.disableAnimationsOf(c);

void _spring(AnimationController controller,double to,{required double k,required double damping,required double mass,double? velocity}) {
  final v=velocity??controller.velocity;
  final from=controller.value;
  controller.animateWith(SpringSimulation(SpringDescription(mass:mass,stiffness:k,damping:damping),from,to,v));
}

enum SpanSwipeDirection{left,right}
class SpanBeUiDeckDecision{
  const SpanBeUiDeckDecision(this.id,this.direction);
  final String id;final SpanSwipeDirection direction;
  @override
  bool operator==(Object other)=>other is SpanBeUiDeckDecision&&other.id==id&&other.direction==direction;
  @override
  int get hashCode=>Object.hash(id,direction);
}

class SpanBeUiDeckItem{
  const SpanBeUiDeckItem(this.id,this.label,this.child);
  final String id,label;final Widget child;
}

/// A threshold/flick decision deck, not a carousel. Cards follow real pointer
/// motion, lower cards lean, exits preserve direction, and undo restores the
/// latest decision from its original side.
class SpanBeUiSwipeDeck extends StatefulWidget{
  const SpanBeUiSwipeDeck({
    super.key,required this.items,this.value,this.onChanged,this.onSwipe,this.onUndo,
    this.onThresholdChanged,this.threshold=110,this.visible=3,this.aspectRatio=.75,
    this.animated=true,this.controls=true,this.actionKey,
  }):assert(threshold>0),assert(visible>0),assert(aspectRatio>0);
  final List<SpanBeUiDeckItem> items;
  final List<SpanBeUiDeckDecision>? value;
  final ValueChanged<List<SpanBeUiDeckDecision>>? onChanged;
  final void Function(SpanBeUiDeckItem,SpanSwipeDirection)? onSwipe,onUndo;
  final ValueChanged<SpanSwipeDirection?>? onThresholdChanged;
  final double threshold,aspectRatio;
  final int visible;
  final bool animated,controls;
  final Key? actionKey;
  @override
  State<SpanBeUiSwipeDeck> createState()=>_SpanBeUiSwipeDeckState();
}

class _SpanBeUiSwipeDeckState extends State<SpanBeUiSwipeDeck> with TickerProviderStateMixin{
  late List<SpanBeUiDeckDecision> _history=List.of(widget.value??const []);
  late final _x=AnimationController.unbounded(vsync:this),_y=AnimationController.unbounded(vsync:this),
      _rotation=AnimationController.unbounded(vsync:this),_skew=AnimationController.unbounded(vsync:this);
  late final _fade=AnimationController(vsync:this,duration:const Duration(milliseconds:300));
  late final _stamp=AnimationController(vsync:this,value:0,duration:const Duration(milliseconds:150));
  SpanBeUiDeckItem? _leaving;
  SpanSwipeDirection? _armed;
  Offset? _pointerStart,_pointerLatest;
  Duration? _pointerTime;
  double _velocityY=0,_grab=1,_width=300,_height=400;
  bool _dragging=false;
  List<SpanBeUiDeckItem> get _remaining {
    final ids=_history.map((d)=>d.id).toSet();
    return widget.items.where((item)=>!ids.contains(item.id)).toList();
  }

  @override
  void initState(){
    super.initState();
    _x.addListener(_tilt);
    _fade.addStatusListener((status){
      if(status==AnimationStatus.completed&&_leaving!=null&&mounted){
        setState(()=>_leaving=null);
        _x.value=0;_y.value=0;_rotation.value=0;_skew.value=0;_stamp.value=0;
      }
    });
  }
  @override
  void didUpdateWidget(SpanBeUiSwipeDeck oldWidget){
    super.didUpdateWidget(oldWidget);
    if(widget.value!=null&&!listEquals(widget.value,_history))_history=List.of(widget.value!);
  }

  void _tilt(){
    if(!mounted||_reduce(context,widget.animated))return;
    _spring(_rotation,(_x.value*.07*_grab).clamp(-20.0,20.0).toDouble(),k:260,damping:12,mass:.6);
  }
  void _arm(SpanSwipeDirection? direction){
    if(_armed==direction)return;
    _armed=direction;widget.onThresholdChanged?.call(direction);
  }
  void _change(List<SpanBeUiDeckDecision> decisions){
    setState(()=>_history=decisions);
    widget.onChanged?.call(List.unmodifiable(decisions));
  }
  double _rubber(double y)=>y.sign*90*(1-1/(1+y.abs()*.55/90));
  void _pointerDown(PointerDownEvent event){
    _pointerStart=event.position;_pointerLatest=event.position;_pointerTime=event.timeStamp;_velocityY=0;
    _grab=event.localPosition.dy<_height/2?1:-1;
  }
  void _pointerMove(PointerMoveEvent event){
    if(_pointerLatest!=null&&_pointerTime!=null){
      final dt=(event.timeStamp-_pointerTime!).inMicroseconds/1e6;
      if(dt>0){
        _velocityY=(event.position.dy-_pointerLatest!.dy)/dt;
        if(_dragging&&!_reduce(context,widget.animated)){
          final vx=(event.position.dx-_pointerLatest!.dx)/dt;
          _spring(_skew,(-vx/1800*7*_grab).clamp(-7.0,7.0).toDouble(),k:260,damping:12,mass:.6);
        }
      }
    }
    _pointerLatest=event.position;_pointerTime=event.timeStamp;
    if(_dragging&&_pointerStart!=null){_y.value=event.position.dy-_pointerStart!.dy;}
  }
  void _start(DragStartDetails _){
    if(_leaving!=null)return;
    _dragging=true;_x.stop();_y.stop();_stamp.value=1;
  }
  void _update(DragUpdateDetails details){
    if(!_dragging)return;
    _x.value+=details.delta.dx;
    _arm(_x.value>widget.threshold?SpanSwipeDirection.right:_x.value< -widget.threshold?SpanSwipeDirection.left:null);
  }
  void _release(DragEndDetails details){
    if(!_dragging)return;
    _dragging=false;
    final vx=details.primaryVelocity??0,dx=_x.value;
    if(dx>widget.threshold||(vx>600&&dx>30)){_swipe(SpanSwipeDirection.right,vx: vx,vy:_velocityY);}
    else if(dx< -widget.threshold||(vx< -600&&dx< -30)){_swipe(SpanSwipeDirection.left,vx:vx,vy:_velocityY);}
    else{_return(vx,_velocityY);}
  }
  void _return(double vx,double vy){
    _dragging=false;_arm(null);_stamp.animateTo(0,duration:const Duration(milliseconds:150),curve:_curve);
    if(_reduce(context,widget.animated)){_x.value=0;_y.value=0;_rotation.value=0;_skew.value=0;return;}
    _spring(_x,0,k:320,damping:16,mass:.8,velocity:vx);
    _spring(_y,0,k:320,damping:16,mass:.8,velocity:vy);
    _spring(_skew,0,k:260,damping:12,mass:.6);
  }
  void _swipe(SpanSwipeDirection direction,{double vx=0,double vy=0}){
    final remaining=_remaining;
    if(remaining.isEmpty||_leaving!=null)return;
    final item=remaining.first,sign=direction==SpanSwipeDirection.right?1.0:-1.0;
    _dragging=false;_arm(null);_stamp.value=1;
    setState(()=>_leaving=item);
    _change([..._history,SpanBeUiDeckDecision(item.id,direction)]);
    widget.onSwipe?.call(item,direction);
    if(_reduce(context,widget.animated)){
      _fade.duration=const Duration(milliseconds:150);
    }else{
      _fade.duration=const Duration(milliseconds:300);
      _spring(_x,sign*_width*2,k:180,damping:30,mass:.6,velocity:vx==0?sign*900:vx);
      _spring(_y,_y.value+(vy==0?-_width*.25:vy*.12),k:180,damping:30,mass:.6,velocity:vy);
      _spring(_skew,0,k:260,damping:12,mass:.6);
    }
    _fade.forward(from:0);
  }
  void _undo(){
    if(_history.isEmpty)return;
    final last=_history.last;
    final matches=widget.items.where((i)=>i.id==last.id);
    final item=matches.isEmpty?null:matches.first;
    final currentlyLeaving=_leaving?.id==last.id;
    _fade.stop();setState(()=>_leaving=null);
    _change(_history.take(_history.length-1).toList());
    if(item!=null)widget.onUndo?.call(item,last.direction);
    if(!_reduce(context,widget.animated)&&!currentlyLeaving){
      _x.value=(last.direction==SpanSwipeDirection.right?1:-1)*_width*1.4;
    }
    _return(0,0);
  }

  @override
  void dispose(){_x.removeListener(_tilt);_x.dispose();_y.dispose();_rotation.dispose();_skew.dispose();_fade.dispose();_stamp.dispose();super.dispose();}

  Widget _chip(String text,Color color,double opacity,Alignment alignment,double angle)=>Align(alignment:alignment,
    child:Padding(padding:const EdgeInsets.all(16),child:Opacity(opacity:opacity.clamp(0.0,1.0).toDouble(),
      child:Transform.rotate(angle:angle,child:Container(
        padding:const EdgeInsets.symmetric(horizontal:10,vertical:2),
        decoration:BoxDecoration(color:_background(context),borderRadius:BorderRadius.circular(99),border:Border.all(color:color,width:2)),
        child:Text(text,style:TextStyle(fontSize:12,fontWeight:FontWeight.w600,color:color)),
      )))));

  Widget _card(SpanBeUiDeckItem item,{bool active=false,bool leaving=false}){
    final showMotion=active||leaving;
    final angle=showMotion?_rotation.value*math.pi/180:0.0;
    final skew=showMotion?_skew.value*math.pi/180:0.0;
    final opacity=leaving?1-(_reduce(context,widget.animated)?_curve.transform(_fade.value):
      const Interval(140/300,1,curve:_curve).transform(_fade.value)):1.0;
    final art=ClipRRect(borderRadius:BorderRadius.circular(16),child:DecoratedBox(
      decoration:BoxDecoration(color:_surface(context),border:Border.all(color:Colors.black.withValues(alpha:.06)),borderRadius:BorderRadius.circular(16)),
      child:Stack(fit:StackFit.expand,children:[
        item.child,
        if(showMotion)...[
          _chip('LIKE',_green,_stamp.value*((_x.value/widget.threshold-.25)/.75),Alignment.topLeft,-12*math.pi/180),
          _chip('PASS',_red,_stamp.value*((-_x.value/widget.threshold-.25)/.75),Alignment.topRight,12*math.pi/180),
        ],
      ]),
    ));
    return Transform.translate(offset:showMotion?Offset(_x.value,_rubber(_y.value)):Offset.zero,
      child:Transform(alignment:Alignment.center,transform:Matrix4.identity()..rotateZ(angle)..setEntry(0,1,math.tan(skew)),
        child:Opacity(opacity:opacity.clamp(0.0,1.0).toDouble(),
          child:active?Semantics(label:'${item.label}, card ${_history.length+1} of ${widget.items.length}',
            customSemanticsActions:{
              const CustomSemanticsAction(label:'Like'):()=>_swipe(SpanSwipeDirection.right),
              const CustomSemanticsAction(label:'Pass'):()=>_swipe(SpanSwipeDirection.left),
              if(_history.isNotEmpty)const CustomSemanticsAction(label:'Undo'):_undo,
            },
            child:Listener(onPointerDown:_pointerDown,onPointerMove:_pointerMove,
              child:GestureDetector(key:const ValueKey('beui-deck-gesture'),behavior:HitTestBehavior.opaque,
                onHorizontalDragStart:_start,onHorizontalDragUpdate:_update,onHorizontalDragEnd:_release,
                onHorizontalDragCancel:()=>_return(0,0),child:art))):
            IgnorePointer(child:ExcludeSemantics(child:art))),
      ));
  }

  @override
  Widget build(BuildContext context)=>LayoutBuilder(builder:(context,constraints){
    _width=constraints.maxWidth;_height=_width/widget.aspectRatio;
    final items=_remaining.take(widget.visible).toList();
    return Column(mainAxisSize:MainAxisSize.min,children:[
      SizedBox(height:_height+(widget.visible-1)*12,child:AnimatedBuilder(
        animation:Listenable.merge([_x,_y,_rotation,_skew,_stamp,_fade]),
        builder:(context,_)=>Stack(clipBehavior:Clip.none,children:[
          Positioned(top:0,left:0,right:0,height:_height,child:Center(
            child:Text(items.isEmpty?'No more cards':'',style:const TextStyle(fontSize:14)))),
          for(var i=items.length-1;i>=0;i--)
            Positioned(top:0,left:0,right:0,height:_height,
              child:Transform.translate(offset:Offset(0,math.max(0.0,i-(_leaving==null?_x.value.abs()/widget.threshold:0))*12),
                child:Transform.scale(alignment:Alignment.bottomCenter,
                  scale:1-math.max(0.0,i-(_leaving==null?_x.value.abs()/widget.threshold:0))*.05,
                  child:_card(items[i],active:i==0&&_leaving==null)))),
          if(_leaving!=null)Positioned(top:0,left:0,right:0,height:_height,child:_card(_leaving!,leaving:true)),
        ]),
      )),
      if(widget.controls)...[
        const SizedBox(height:8),
        Row(mainAxisAlignment:MainAxisAlignment.center,children:[
          IconButton.outlined(tooltip:'Pass',icon:const Icon(Icons.close,color:_red),
            onPressed:items.isEmpty||_leaving!=null?null:()=>_swipe(SpanSwipeDirection.left)),
          const SizedBox(width:12),
          IconButton.outlined(tooltip:'Undo',icon:const Icon(Icons.undo),onPressed:_history.isEmpty?null:_undo),
          const SizedBox(width:12),
          IconButton.outlined(key:widget.actionKey,tooltip:'Like',icon:const Icon(Icons.favorite_border,color:_green),
            onPressed:items.isEmpty||_leaving!=null?null:()=>_swipe(SpanSwipeDirection.right)),
        ]),
      ],
    ]);
  });
}

enum SpanBeUiSwipeSide{left,right}
class SpanBeUiSwipeAction {
  const SpanBeUiSwipeAction(this.id,this.label,this.icon,{this.color=_blue,this.disabled=false});
  final String id,label;final IconData icon;final Color color;final bool disabled;
}
class SpanBeUiSwipeItem{
  const SpanBeUiSwipeItem(this.id,this.title,{this.description,this.leading,
    this.leftActions=const [],this.rightActions=const [],this.disabled=false,this.actionKey});
  final String id,title;final String? description;final Widget? leading;
  final List<SpanBeUiSwipeAction> leftActions,rightActions;final bool disabled;final Key? actionKey;
}
class SpanBeUiSwipeResult{
  const SpanBeUiSwipeResult(this.item,this.action,this.side,this.fullSwipe);
  final SpanBeUiSwipeItem item;final SpanBeUiSwipeAction action;final SpanBeUiSwipeSide side;final bool fullSwipe;
}

/// Source-based two-sided reveal list with single-open-row state and armed
/// full-swipe threshold. Actual mutations are callback-owned.
class SpanBeUiSwipeableList extends StatefulWidget{
  const SpanBeUiSwipeableList({super.key,required this.items,required this.onAction,
    this.onItemPress,this.actionWidth=72,this.fullSwipe=true,this.animated=true});
  final List<SpanBeUiSwipeItem> items;
  final ValueChanged<SpanBeUiSwipeResult> onAction;
  final ValueChanged<SpanBeUiSwipeItem>? onItemPress;
  final double actionWidth;final bool fullSwipe,animated;
  @override
  State<SpanBeUiSwipeableList> createState()=>_SpanBeUiSwipeableListState();
}

class _SpanBeUiSwipeableListState extends State<SpanBeUiSwipeableList>{
  String? _open;
  SpanBeUiSwipeSide? _side;
  @override
  Widget build(BuildContext context)=>AnimatedSize(
    duration:_reduce(context,widget.animated)?Duration.zero:const Duration(milliseconds:260),
    curve:_curve,alignment:Alignment.topCenter,
    child:Column(mainAxisSize:MainAxisSize.min,children:[
      for(var i=0;i<widget.items.length;i++)...[
        if(i>0)const SizedBox(height:8),
        _BeSwipeRow(key:ValueKey(widget.items[i].id),item:widget.items[i],
          open:_open==widget.items[i].id?_side:null,otherOpen:_open!=null&&_open!=widget.items[i].id,
          actionWidth:widget.actionWidth,fullSwipe:widget.fullSwipe,animated:widget.animated,
          onOpen:(side)=>setState((){_open=side==null?null:widget.items[i].id;_side=side;}),
          onAction:widget.onAction,onPress:widget.onItemPress,
        ),
      ],
    ]),
  );
}

class _BeSwipeRow extends StatefulWidget{
  const _BeSwipeRow({super.key,required this.item,required this.open,required this.otherOpen,
    required this.actionWidth,required this.fullSwipe,required this.animated,required this.onOpen,
    required this.onAction,this.onPress});
  final SpanBeUiSwipeItem item;final SpanBeUiSwipeSide? open;final bool otherOpen;
  final double actionWidth;final bool fullSwipe,animated;
  final ValueChanged<SpanBeUiSwipeSide?> onOpen;
  final ValueChanged<SpanBeUiSwipeResult> onAction;
  final ValueChanged<SpanBeUiSwipeItem>? onPress;
  @override State<_BeSwipeRow> createState()=>_BeSwipeRowState();
}
class _BeSwipeRowState extends State<_BeSwipeRow> with TickerProviderStateMixin{
  late final _x=AnimationController.unbounded(vsync:this),_arm=AnimationController.unbounded(vsync:this);
  var _drag=false,_armed=false,_committed=false;
  double _width=1,_raw=0;
  double get _left=>widget.item.leftActions.length*widget.actionWidth;
  double get _right=>widget.item.rightActions.length*widget.actionWidth;
  bool get _reduceMotion=>_reduce(context,widget.animated);
  SpanBeUiSwipeSide? get _current=>_x.value>0?SpanBeUiSwipeSide.left:_x.value<0?SpanBeUiSwipeSide.right:null;

  void _settle(double target,[double v=0]){
    if(_reduceMotion){_x.value=target;}else{_spring(_x,target,k:420,damping:38,mass:.9,velocity:v*.6);}
  }
  @override
  void didUpdateWidget(_BeSwipeRow oldWidget){
    super.didUpdateWidget(oldWidget);
    if(oldWidget.open!=widget.open&&!_drag&&!_committed){
      _settle(widget.open==SpanBeUiSwipeSide.left?_left:widget.open==SpanBeUiSwipeSide.right?-_right:0);
    }
  }
  List<SpanBeUiSwipeAction> _actions(SpanBeUiSwipeSide side)=>side==SpanBeUiSwipeSide.left?widget.item.leftActions:widget.item.rightActions;
  SpanBeUiSwipeAction? _outer(SpanBeUiSwipeSide side){
    final actions=_actions(side);
    if(actions.isEmpty)return null;
    final outer=side==SpanBeUiSwipeSide.left?actions.first:actions.last;
    return outer.disabled?null:outer;
  }
  void _setArmed(bool value){
    if(_armed==value)return;
    _armed=value;
    if(_reduceMotion){_arm.value=value?1:0;}
    else{_spring(_arm,value?1:0,k:520,damping:30,mass:.7);}
  }
  double _rubber(double overflow){
    final distance=overflow.abs();
    return overflow.sign*(distance*_width*.55)/(_width+.55*distance);
  }
  void _start(DragStartDetails _){
    if(_committed)return;
    _drag=true;_x.stop();_raw=_x.value;
    if(widget.otherOpen)widget.onOpen(null);
  }
  void _update(DragUpdateDetails details){
    if(!_drag)return;
    final maxLeft=_left==0?0.0:(widget.fullSwipe&&_outer(SpanBeUiSwipeSide.left)!=null?_width:_left);
    final maxRight=_right==0?0.0:(widget.fullSwipe&&_outer(SpanBeUiSwipeSide.right)!=null?_width:_right);
    _raw+=details.delta.dx;
    final raw=_raw;
    _x.value=raw>maxLeft?maxLeft+_rubber(raw-maxLeft):raw< -maxRight?-maxRight+_rubber(raw+maxRight):raw;
    final side=_current;
    final threshold=math.max((side==SpanBeUiSwipeSide.left?_left:_right)+64,_width*.55);
    _setArmed(side!=null&&widget.fullSwipe&&_outer(side)!=null&&_x.value.abs()>threshold);
  }
  Future<void> _commitFull(SpanBeUiSwipeSide side)async{
    final action=_outer(side);if(action==null)return;
    _committed=true;_drag=false;
    final target=side==SpanBeUiSwipeSide.left?_width:-_width;
    if(_reduceMotion){_x.value=target;}else{_x.animateTo(target,duration:const Duration(milliseconds:220),curve:_curve);}
    widget.onAction(SpanBeUiSwipeResult(widget.item,action,side,true));
    widget.onOpen(null);
    await Future<void>.delayed(const Duration(milliseconds:320));
    if(!mounted)return;
    _committed=false;_setArmed(false);_settle(0);
  }
  void _end(DragEndDetails details){
    if(!_drag)return;
    _drag=false;
    final vx=details.primaryVelocity??0,latest=_x.value,side=_current;
    if(_armed&&side!=null){_commitFull(side);return;}
    SpanBeUiSwipeSide? next;
    if(widget.open==SpanBeUiSwipeSide.left){if(latest>=_left*.6&&vx>=-300)next=SpanBeUiSwipeSide.left;}
    else if(widget.open==SpanBeUiSwipeSide.right){if(-latest>=_right*.6&&vx<=300)next=SpanBeUiSwipeSide.right;}
    else if(_left>0&&latest>0&&(latest>_left*.4||(vx>600&&latest>14))){next=SpanBeUiSwipeSide.left;}
    else if(_right>0&&latest<0&&(-latest>_right*.4||(vx< -600&&-latest>14))){next=SpanBeUiSwipeSide.right;}
    _settle(next==SpanBeUiSwipeSide.left?_left:next==SpanBeUiSwipeSide.right?-_right:0,vx);
    widget.onOpen(next);_setArmed(false);
  }

  void _tapAction(SpanBeUiSwipeAction action,SpanBeUiSwipeSide side){
    if(action.disabled||_committed)return;
    widget.onAction(SpanBeUiSwipeResult(widget.item,action,side,false));
    widget.onOpen(null);_settle(0);
  }
  void _cancel(){_drag=false;_setArmed(false);_settle(widget.open==SpanBeUiSwipeSide.left?_left:widget.open==SpanBeUiSwipeSide.right?-_right:0);}
  @override void dispose(){_x.dispose();_arm.dispose();super.dispose();}

  Widget _panel(SpanBeUiSwipeSide side){
    final actions=_actions(side),extent=actions.length*widget.actionWidth;
    if(actions.isEmpty)return const SizedBox.shrink();
    final arm=_current==side?_arm.value.clamp(0.0,1.0).toDouble():0.0;
    final outerIndex=side==SpanBeUiSwipeSide.left?0:actions.length-1;
    return Row(children:[
      for(var i=0;i<actions.length;i++)
        SizedBox(width:i==outerIndex?widget.actionWidth+math.max(0.0,_width-extent)*arm:widget.actionWidth*(1-arm),
          child:Material(color:actions[i].color,child:InkWell(
            onTap:actions[i].disabled?null:()=>_tapAction(actions[i],side),
            child:ClipRect(child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
              Icon(actions[i].icon,size:20,color:Colors.white),const SizedBox(height:4),
              Text(actions[i].label,maxLines:1,overflow:TextOverflow.clip,style:const TextStyle(fontSize:11,color:Colors.white)),
            ])),
          ))),
    ]);
  }

  @override
  Widget build(BuildContext context)=>LayoutBuilder(builder:(context,constraints){
    _width=constraints.maxWidth;
    final scaler=MediaQuery.textScalerOf(context);
    final rowHeight=math.max(72.0,24+scaler.scale(20)+(widget.item.description==null?0:2+scaler.scale(16)));
    final ink=Theme.of(context).brightness==Brightness.dark?const Color(0xfff2f2f2):const Color(0xff0b0b0b);
    final muted=Theme.of(context).brightness==Brightness.dark?const Color(0xff868686):const Color(0xff636363);
    return ClipRRect(borderRadius:BorderRadius.circular(16),child:SizedBox(height:rowHeight,child:AnimatedBuilder(
      animation:Listenable.merge([_x,_arm]),builder:(context,_)=>Stack(clipBehavior:Clip.hardEdge,children:[
        if(_left>0)Positioned(left:0,top:0,bottom:0,child:_panel(SpanBeUiSwipeSide.left)),
        if(_right>0)Positioned(right:0,top:0,bottom:0,child:_panel(SpanBeUiSwipeSide.right)),
        Positioned.fill(child:Transform.translate(offset:Offset(_x.value,0),child:Semantics(
          label:widget.item.title,
          customSemanticsActions:{
            for(final side in SpanBeUiSwipeSide.values)for(final action in _actions(side))if(!action.disabled)
              CustomSemanticsAction(label:action.label):()=>_tapAction(action,side),
          },
          child:GestureDetector(key:widget.item.actionKey,behavior:HitTestBehavior.opaque,
            onHorizontalDragStart:widget.item.disabled?null:_start,onHorizontalDragUpdate:widget.item.disabled?null:_update,
            onHorizontalDragEnd:widget.item.disabled?null:_end,onHorizontalDragCancel:_cancel,
            onTap:widget.item.disabled?null:(){
              if(widget.open!=null){widget.onOpen(null);_settle(0);}else{widget.onPress?.call(widget.item);}
            },
            child:Material(color:_surface(context),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16),side:BorderSide(color:Theme.of(context).brightness==Brightness.dark?const Color(0xff343434):const Color(0xffe5e5e5))),child:Padding(padding:const EdgeInsets.symmetric(horizontal:16,vertical:12),
              child:Row(children:[
                if(widget.item.leading!=null)...[widget.item.leading!,const SizedBox(width:12)],
                Expanded(child:Column(mainAxisAlignment:MainAxisAlignment.center,crossAxisAlignment:CrossAxisAlignment.start,children:[
                  Text(widget.item.title,maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(color:ink,fontWeight:FontWeight.w500,fontSize:14,height:20/14)),
                  if(widget.item.description!=null)...[const SizedBox(height:2),Text(widget.item.description!,maxLines:1,overflow:TextOverflow.ellipsis,
                    style:TextStyle(color:muted,fontSize:12,height:16/12))],
                ])),
              ]),
            )),
          ),
        ))),
      ]),
    )));
  });
}

/// Controlled reorder list with a 220ms long-press or immediate drag handle.
/// Flutter's actual ReorderableListView measures slots and moves the row;
/// accessible move/undo actions alter the same order.
class SpanBeUiSortableItem {
  const SpanBeUiSortableItem(this.id,this.label,this.child);
  final String id,label;final Widget child;
}

class SpanBeUiSortableStack extends StatefulWidget {
  const SpanBeUiSortableStack({super.key,required this.items,required this.onChanged,
    this.animated=true,this.actionKey});
  final List<SpanBeUiSortableItem> items;
  final ValueChanged<List<SpanBeUiSortableItem>> onChanged;
  final bool animated;
  final Key? actionKey;
  @override State<SpanBeUiSortableStack> createState()=>_SpanBeUiSortableStackState();
}
class _SpanBeUiSortableStackState extends State<SpanBeUiSortableStack>{
  late List<SpanBeUiSortableItem> _items=List.of(widget.items);
  List<SpanBeUiSortableItem>? _previous;
  @override void didUpdateWidget(SpanBeUiSortableStack oldWidget){
    super.didUpdateWidget(oldWidget);
    if(!listEquals(oldWidget.items.map((i)=>i.id).toList(),widget.items.map((i)=>i.id).toList())&&
       !listEquals(_items.map((i)=>i.id).toList(),widget.items.map((i)=>i.id).toList()))_items=List.of(widget.items);
  }

  void _move(int from,int to){
    if(from==to||from<0||to<0||from>=_items.length||to>=_items.length)return;
    final next=List<SpanBeUiSortableItem>.of(_items);
    final item=next.removeAt(from);next.insert(to,item);
    setState((){_previous=List.of(_items);_items=next;});
    widget.onChanged(List.unmodifiable(_items));
  }
  void _undo(){
    if(_previous==null)return;
    setState((){_items=_previous!;_previous=null;});
    widget.onChanged(List.unmodifiable(_items));
  }

  @override
  Widget build(BuildContext context)=>Column(mainAxisSize:MainAxisSize.min,children:[
    ReorderableListView(
      shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),buildDefaultDragHandles:false,
      proxyDecorator:(child,index,animation)=>AnimatedBuilder(animation:animation,builder:(context,_)=>Transform.scale(
        scale:_reduce(context,widget.animated)?1:1+.03*_curve.transform(animation.value),
        child:Material(type:MaterialType.transparency,elevation:_reduce(context,widget.animated)?0:6*animation.value,
          borderRadius:BorderRadius.circular(16),child:child),
      )),
      onReorderItem:_move,
      children:[
        for(var i=0;i<_items.length;i++)
          Container(key:ValueKey(_items[i].id),margin:const EdgeInsets.only(bottom:8),
            child:Semantics(label:_items[i].label,
              customSemanticsActions:{
                if(i>0)const CustomSemanticsAction(label:'Move up'):()=>_move(i,i-1),
                if(i+1<_items.length)const CustomSemanticsAction(label:'Move down'):()=>_move(i,i+1),
                if(i>0)const CustomSemanticsAction(label:'Move to top'):()=>_move(i,0),
                if(i+1<_items.length)const CustomSemanticsAction(label:'Move to bottom'):()=>_move(i,_items.length-1),
              },
              child:Material(color:_background(context),shape:RoundedRectangleBorder(
                borderRadius:BorderRadius.circular(16),side:BorderSide(color:_sourceBorder(context))),
                // RN's 1dp border contributes to the 44dp grip + 8dp vertical
                // padding on each side. Material.shape paints but does not
                // add layout; include the source border in the inner inset.
                child:Padding(padding:const EdgeInsetsDirectional.fromSTEB(5,9,13,9),child:Row(children:[
                  Semantics(label:'Drag item ${_items[i].label}',child:MediaQuery(data:MediaQuery.of(context).copyWith(gestureSettings:const DeviceGestureSettings(touchSlop:4)),child:ReorderableDragStartListener(index:i,
                    key:ValueKey('beui-sortable-grip/${_items[i].id}'),
                    child:SizedBox.square(dimension:44,child:Center(child:CustomPaint(
                      size:const Size(18,18),painter:_BeGripPainter(Theme.of(context).brightness==Brightness.dark?const Color(0xff868686):const Color(0xff636363)),
                    )))))),
                  const SizedBox(width:4),
                  Expanded(child:_ShortLongPressListener(index:i,child:_items[i].child)),
                ])),
              ),
            ),
          ),
      ],
    ),
    Wrap(alignment:WrapAlignment.end,spacing:4,runSpacing:4,children:[
      TextButton(key:widget.actionKey,onPressed:_items.length>1?()=>_move(0,_items.length-1):null,child:const Text('Move first to last')),
      TextButton(onPressed:_previous==null?null:_undo,child:const Text('Undo')),
    ]),
  ]);
}

class _BeGripPainter extends CustomPainter{
  const _BeGripPainter(this.color);final Color color;
  @override void paint(Canvas canvas,Size size){canvas.scale(size.width/24,size.height/24);final paint=Paint()..color=color;
    for(final x in [9.0,15.0]){for(final y in [5.0,12.0,19.0]){canvas.drawCircle(Offset(x,y),1.6,paint);}}}
  @override bool shouldRepaint(_BeGripPainter old)=>old.color!=color;
}

class _ShortLongPressListener extends ReorderableDragStartListener{
  const _ShortLongPressListener({required super.index,required super.child});
  @override
  MultiDragGestureRecognizer createRecognizer()=>DelayedMultiDragGestureRecognizer(delay:const Duration(milliseconds:220),debugOwner:this);
}

/// Default outlined and compact card surfaces: native press spring at .985
/// and a 200ms controlled selected outline, 16dp geometry.
class SpanBeUiSelectableCard extends StatefulWidget{
  const SpanBeUiSelectableCard({super.key,required this.child,required this.selected,
    required this.onChanged,this.compact=false,this.muted=false,this.animated=true});
  final Widget child;final bool selected,compact,muted,animated;final ValueChanged<bool>? onChanged;
  @override State<SpanBeUiSelectableCard> createState()=>_SpanBeUiSelectableCardState();
}
class _SpanBeUiSelectableCardState extends State<SpanBeUiSelectableCard> with TickerProviderStateMixin{
  late final _scale=AnimationController.unbounded(vsync:this,value:1);
  void _press(bool down){
    if(widget.onChanged==null||_reduce(context,widget.animated)){_scale.value=1;return;}
    _spring(_scale,down ? .985 : 1,k:500,damping:30,mass:.6);
  }
  @override void dispose(){_scale.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Semantics(
    button:true,selected:widget.selected,enabled:widget.onChanged!=null,
    onTap:widget.onChanged==null?null:()=>widget.onChanged!(!widget.selected),
    child:Listener(behavior:HitTestBehavior.opaque,onPointerDown:(_)=>_press(true),
      onPointerUp:(_)=>_press(false),onPointerCancel:(_)=>_press(false),
      child:GestureDetector(onTapCancel:()=>_press(false),
        onTap:widget.onChanged==null?null:()=>widget.onChanged!(!widget.selected),
        child:AnimatedBuilder(animation:_scale,builder:(context,child)=>Transform.scale(scale:_scale.value,child:child),
          child:Stack(fit:StackFit.passthrough,clipBehavior:Clip.none,children:[
            // The source always owns a 1dp layout border (transparent for
            // muted). Container's decoration padding preserves that inset.
            Container(padding:EdgeInsets.all(widget.compact?16:24),
              decoration:BoxDecoration(color:widget.muted?_surface(context):_background(context),
                borderRadius:BorderRadius.circular(16),border:Border.all(color:widget.muted?Colors.transparent:_sourceBorder(context))),
              child:widget.child),
            // Pinned selected outline overlaps the base border by 1dp and
            // paints 1dp outside. Animate its opacity independently rather
            // than changing the underlying layout border or clipping it.
            Positioned(left:-1,top:-1,right:-1,bottom:-1,key:const ValueKey('beui-card-selection-outline'),
              child:IgnorePointer(child:AnimatedOpacity(opacity:widget.selected?1:0,
                duration:_reduce(context,widget.animated)?Duration.zero:const Duration(milliseconds:200),
                curve:Curves.easeInOutQuad,child:DecoratedBox(decoration:BoxDecoration(
                  borderRadius:BorderRadius.circular(17),border:Border.all(color:_blue,width:2)))))),
          ]),
        ),
      ),
    ),
  );
}
