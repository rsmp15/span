// Public Apache-2.0 HeroUI Native 13a45304e source toast motion adaptation.
// Native Flutter overlay ownership, timers, gestures and real frame animation.
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/physics.dart';
import 'source_motion.dart';

const _exitCurve=Cubic(.4,0,1,1);

typedef SpanToastContentBuilder=Widget Function(BuildContext context,VoidCallback hide);

/// One live shelf for each native Overlay and placement. Calls do not create
/// coincident independent portals; the most recent toast is actually front.
class SpanToastShelf extends ChangeNotifier{
  static final _shelves=Expando<Map<bool,SpanToastShelf>>();
  static VoidCallback show(BuildContext context,{required bool top,required bool swipeDismiss,
    required Duration duration,required Color coverColor,required SpanToastContentBuilder builder}){
    final overlay=Overlay.of(context,rootOverlay:true);
    final map=_shelves[overlay]??=<bool,SpanToastShelf>{};
    final shelf=map.putIfAbsent(top,()=>SpanToastShelf._(overlay,top,()=>map.remove(top)));
    return shelf._add(duration,swipeDismiss,coverColor,builder,MediaQuery.disableAnimationsOf(context));
  }
  SpanToastShelf._(this._overlay,this.top,this._onEmpty);
  final OverlayState _overlay;
  final bool top;
  final VoidCallback _onEmpty;
  final _items=<_ToastItem>[];
  OverlayEntry? _entry;
  bool frontDrag=false;
  _ToastItem? get front=>_items.isEmpty?null:_items.last;
  List<_ToastItem> get shown=>_items.reversed.take(3).toList();

  VoidCallback _add(Duration duration,bool swipeDismiss,Color coverColor,
      SpanToastContentBuilder builder,bool reduce){
    late final _ToastItem record;
    record=_ToastItem(duration,swipeDismiss,coverColor,builder,reduce,()=>_hide(record));
    _items.add(record);
    if(_entry==null){
      final entry=OverlayEntry(builder:(context){
        final padding=MediaQuery.paddingOf(context);
        return Positioned(left:16,right:16,top:top?padding.top+12:null,bottom:top?null:padding.bottom+12,
          child:_ToastShelfView(shelf:this));
      });
      _entry=entry;_overlay.insert(entry);
    }
    record.resume();notifyListeners();
    return record.hide;
  }
  void _hide(_ToastItem item){
    if(!_items.contains(item)||item.closing)return;
    item.pause();
    if(item!=front||item.reduce){_remove(item);return;}
    item.closing=true;notifyListeners();
  }
  void _remove(_ToastItem item){
    if(!_items.remove(item))return;
    item.dispose();
    frontDrag=false;
    if(_items.isEmpty){
      final entry=_entry;_entry=null;
      _onEmpty();if(entry!=null){entry.remove();entry.dispose();}
      return;
    }
    notifyListeners();
  }
  void drag(bool active){if(frontDrag!=active){frontDrag=active;notifyListeners();}}
}

class _ToastItem{
  _ToastItem(this.remaining,this.swipeDismiss,this.coverColor,this.builder,this.reduce,this.hide);
  Duration remaining;
  final bool swipeDismiss,reduce;
  final Color coverColor;
  final SpanToastContentBuilder builder;
  final VoidCallback hide;
  bool closing=false;
  Timer? _timer;
  DateTime? _start;
  void resume(){
    if(closing||_timer!=null)return;
    _start=DateTime.now();
    _timer=Timer(remaining.isNegative?Duration.zero:remaining,hide);
  }
  void pause(){
    if(_timer==null)return;
    _timer?.cancel();_timer=null;
    if(_start!=null)remaining-=DateTime.now().difference(_start!);
    _start=null;
  }
  void dispose(){_timer?.cancel();_timer=null;}
}

class _ToastShelfView extends StatefulWidget{
  const _ToastShelfView({required this.shelf});
  final SpanToastShelf shelf;
  @override State<_ToastShelfView> createState()=>_ToastShelfViewState();
}
class _ToastShelfViewState extends State<_ToastShelfView>{
  double? _frontHeight;
  void _height(_ToastItem item,double value){
    if(mounted&&widget.shelf.front==item&&_frontHeight!=value)setState(()=>_frontHeight=value);
  }
  @override
  Widget build(BuildContext context)=>ListenableBuilder(listenable:widget.shelf,builder:(context,_){
    final shelf=widget.shelf,shown=shelf.shown;
    return Stack(alignment:shelf.top?Alignment.topCenter:Alignment.bottomCenter,clipBehavior:Clip.none,children:[
      for(var i=shown.length-1;i>=0;i--)
        _ToastCard(
          key:ObjectKey(shown[i]),record:shown[i],top:shelf.top,front:i==0,
          frontDrag:shelf.frontDrag,frontHeight:_frontHeight,
          onHeight:(value)=>_height(shown[i],value),onDrag:shelf.drag,
          onExited:()=>shelf._remove(shown[i]),
        ),
    ]);
  });
}

class _ToastCard extends StatefulWidget{
  const _ToastCard({super.key,required this.record,required this.top,required this.front,
    required this.frontDrag,required this.frontHeight,required this.onHeight,required this.onDrag,required this.onExited});
  final _ToastItem record;
  final bool top,front,frontDrag;
  final double? frontHeight;
  final ValueChanged<double> onHeight;
  final ValueChanged<bool> onDrag;
  final VoidCallback onExited;
  @override State<_ToastCard> createState()=>_ToastCardState();
}
class _ToastCardState extends State<_ToastCard> with TickerProviderStateMixin{
  double get _sign=>widget.top?-1:1;
  bool get _reduce=>widget.record.reduce;
  late final _entry=SpanSourceSpring(vsync:this,position:_reduce?0:_sign*100,mass:3,damping:120,stiffness:900);
  late final _height=SpanSourceSpring(vsync:this,position:0,mass:3,damping:100,stiffness:1200);
  late final _press=SpanSourceSpring(vsync:this,position:1,mass:4,damping:120,stiffness:900);
  late final _stack=AnimationController(vsync:this,value:widget.front?0:1);
  late final _cover=AnimationController(vsync:this,value:widget.front||widget.frontDrag?0:1);
  late final _exit=AnimationController(vsync:this,duration:_reduce?Duration.zero:const Duration(milliseconds:150));
  late final _drag=AnimationController.unbounded(vsync:this);
  bool _dragging=false,_heightFree=true;
  double _own=0,_raw=0;
  Timer? _delayHide;

  @override
  void initState(){
    super.initState();
    _heightFree=widget.front;
    _height.addListener(_onHeightTick);
    _exit.addStatusListener((status){if(status==AnimationStatus.completed&&mounted)widget.onExited();});
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(!mounted)return;
      if(!_reduce&&widget.front)_entry.animateTo(0);else _entry.snap(0);
      _updateHeight();
    });
  }
  void _onHeightTick(){
    if(mounted&&widget.front&&!_height.active&&!_heightFree&&(_height.position-_own).abs()<.1){
      setState(()=>_heightFree=true);
    }
  }
  void _measure(Size size){
    if(!mounted||size.height<=0)return;
    final first=_own==0;
    _own=size.height;widget.onHeight(_own);
    if(first){_height.snap(widget.front?_own:(widget.frontHeight??_own));}
    _updateHeight();
  }
  void _updateHeight(){
    if(_own<=0)return;
    final target=widget.front?_own:(widget.frontHeight??_own);
    if(_reduce){_height.snap(target);return;}
    if((_height.target-target).abs()>.01)_height.animateTo(target);
  }
  @override
  void didUpdateWidget(_ToastCard oldWidget){
    super.didUpdateWidget(oldWidget);
    if(widget.front!=oldWidget.front){
      _heightFree=false;
      _stack.animateTo(widget.front?0:1,duration:_reduce?Duration.zero:const Duration(milliseconds:300),curve:Curves.easeInOutQuad);
      _updateHeight();
      if(widget.front&&_reduce)_heightFree=true;
    }else if(widget.frontHeight!=oldWidget.frontHeight){_updateHeight();}
    if(widget.front!=oldWidget.front||widget.frontDrag!=oldWidget.frontDrag){
      _cover.animateTo(widget.front||widget.frontDrag?0:1,duration:_reduce?Duration.zero:const Duration(milliseconds:150));
    }
    if(widget.record.closing&&!_exit.isAnimating&&_exit.value==0){
      _dragging=false;_exit.forward();
    }
  }
  void _pointerDown(PointerDownEvent _){
    if(!widget.front)return;widget.record.pause();
    if(!_reduce)_press.animateTo(.995);
  }
  void _pointerUp(PointerEvent _){
    if(!_dragging){
      if(!widget.record.closing)widget.record.resume();
      _press.animateTo(1);
    }
  }
  void _start(DragStartDetails _){
    _dragging=true;_raw=0;_drag.stop();
    widget.onDrag(true);widget.record.pause();if(!_reduce)_press.animateTo(.995);
  }
  void _update(DragUpdateDetails details){
    _raw+=details.delta.dy;
    _drag.value=_raw*_sign>0?_raw:
      _raw.sign*40*(_raw.abs()/math.max(1.0,MediaQuery.sizeOf(context).height)).clamp(0.0,1.0).toDouble();
  }
  void _cancel(){
    _dragging=false;widget.onDrag(false);_press.animateTo(1);
    if(_reduce){_drag.value=0;}else _drag.animateWith(SpringSimulation(const SpringDescription(mass:4,stiffness:900,damping:120),_drag.value,0,_drag.velocity));
    if(!widget.record.closing)widget.record.resume();
  }
  void _end(DragEndDetails details){
    final v=details.primaryVelocity??0;
    if(_raw*_sign>0&&(_raw.abs()>50||v.abs()>500)){
      final outward=v*_sign>0?v*1.5:0.0;
      if(!_reduce)_drag.animateWith(FrictionSimulation(.135,_drag.value,outward));
      _dragging=false;_press.animateTo(1);
      _delayHide?.cancel();
      if(_reduce){widget.record.hide();}else _delayHide=Timer(Duration(milliseconds:math.min(200,v.abs().round())),widget.record.hide);
    }else{_cancel();}
  }
  @override
  void dispose(){
    _delayHide?.cancel();_height.removeListener(_onHeightTick);_entry.dispose();_height.dispose();
    _press.dispose();_stack.dispose();_cover.dispose();_exit.dispose();_drag.dispose();super.dispose();
  }

  @override
  Widget build(BuildContext context){
    final content=_ToastMeasure(onChange:_measure,child:Material(type:MaterialType.transparency,
      child:widget.record.builder(context,widget.record.hide)));
    return AnimatedBuilder(animation:Listenable.merge([_entry,_height,_press,_stack,_cover,_exit,_drag]),
      builder:(context,_){
        final e=_exitCurve.transform(_exit.value),position=_stack.value;
        final panel=_heightFree?content:ClipRect(child:SizedBox(height:math.max(0.0,_height.position),
          child:OverflowBox(alignment:widget.top?Alignment.topCenter:Alignment.bottomCenter,minHeight:0,maxHeight:double.infinity,
            child:content))));
        return IgnorePointer(ignoring:!widget.front||widget.record.closing,
          child:ExcludeSemantics(excluding:!widget.front,child:Listener(
            onPointerDown:_pointerDown,onPointerUp:_pointerUp,onPointerCancel:_pointerUp,
            child:GestureDetector(
              behavior:HitTestBehavior.translucent,
              onVerticalDragStart:widget.front&&widget.record.swipeDismiss?_start:null,
              onVerticalDragUpdate:widget.front&&widget.record.swipeDismiss?_update:null,
              onVerticalDragEnd:widget.front&&widget.record.swipeDismiss?_end:null,
              onVerticalDragCancel:widget.front&&widget.record.swipeDismiss?_cancel:null,
              child:Transform.translate(offset:Offset(0,_entry.position+_drag.value+_sign*100*e-_sign*10*position),
                child:Transform.scale(scale:_press.position*(1-.03*e)*(1-.03*position),
                  alignment:widget.top?Alignment.topCenter:Alignment.bottomCenter,
                  child:Opacity(opacity:(1-.5*e).clamp(0.0,1.0).toDouble(),
                    child:Stack(children:[
                      panel,
                      if(!widget.front||_cover.value>0)
                        Positioned.fill(child:IgnorePointer(child:Opacity(opacity:_cover.value,
                          child:DecoratedBox(decoration:BoxDecoration(color:widget.record.coverColor,borderRadius:BorderRadius.circular(16)))))),
                    ]),
                  ),
                ),
              ),
            ),
          )),
        );
      },
    );
  }
}
class _ToastMeasure extends SingleChildRenderObjectWidget{
  const _ToastMeasure({required this.onChange,required super.child});
  final ValueChanged<Size> onChange;
  @override RenderObject createRenderObject(BuildContext context)=>_ToastMeasureRender(onChange);
  @override void updateRenderObject(BuildContext context,covariant _ToastMeasureRender renderObject){renderObject.onChange=onChange;}
}
class _ToastMeasureRender extends RenderProxyBox{
  _ToastMeasureRender(this.onChange);
  ValueChanged<Size> onChange;Size? _last;
  @override void performLayout(){
    super.performLayout();
    if(size!=_last){_last=size;final value=size;WidgetsBinding.instance.addPostFrameCallback((_)=>onChange(value));}
  }
}
