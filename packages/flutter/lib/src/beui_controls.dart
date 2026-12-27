// Source-specific behavioral adaptations: MIT beUI Native 2398ef944a08417486b57e2882cb7d887a8b1c3e.
// See MOTION-LICENSE, BEUI-CONTROLS.md, REANIMATED-LICENSE-MIT.
import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'source_motion.dart';

const _primary=Color(0xff0285f7);
const _out=Cubic(.16,1,.3,1);
const _sourceTiming=Curves.easeInOutQuad;
bool _dark(BuildContext context)=>Theme.of(context).brightness==Brightness.dark;
Color _fg(BuildContext context)=>_dark(context)?const Color(0xfff2f2f2):const Color(0xff0b0b0b);
Color _muted(BuildContext context)=>_dark(context)?const Color(0xff868686):const Color(0xff636363);
Color _surface(BuildContext context)=>_dark(context)?const Color(0xff1c1c1c):const Color(0xfff5f5f5);
Color _background(BuildContext context)=>_dark(context)?const Color(0xff151515):const Color(0xfffcfcfc);
Color _border(BuildContext context)=>_dark(context)?Colors.white.withValues(alpha:.05):_fg(context).withValues(alpha:.06);
double _unit(double value)=>value.clamp(0.0,1.0).toDouble();
Color _mix(Color a,Color b,double p) {
  final t=_unit(p);
  double channel(double x,double y)=>math.pow(math.pow(x,2.2)*(1-t)+math.pow(y,2.2)*t,1/2.2).toDouble();
  return Color.from(alpha:a.a+(b.a-a.a)*t,red:channel(a.r,b.r),green:channel(a.g,b.g),blue:channel(a.b,b.b));
}
SpanSourceSpring _spring(TickerProvider vsync,double position,double stiffness,double damping,double mass)=>
  SpanSourceSpring(vsync:vsync,position:position,stiffness:stiffness,damping:damping,mass:mass);
void _target(SpanSourceSpring spring,double value,bool animate){
  if(spring.target==value && (animate||spring.position==value))return;
  if(animate){spring.animateTo(value);}else{spring.snap(value);}
}

/// A native single-selection row. The group owns one traveling dot, rather
/// than independently toggling a dot in every row.
class SpanBeUiRadioItem {
  const SpanBeUiRadioItem(this.value,this.label,{this.description,this.disabled=false,this.actionKey});
  final String value,label;
  final String? description;
  final bool disabled;
  final Key? actionKey;
}

class SpanBeUiRadioGroup extends StatefulWidget {
  const SpanBeUiRadioGroup({
    super.key,required this.items,required this.value,required this.onChanged,
    this.horizontal=false,this.disableAnimation=false,
  });
  final List<SpanBeUiRadioItem> items;
  final String value;
  final ValueChanged<String>? onChanged;
  final bool horizontal,disableAnimation;
  @override State<SpanBeUiRadioGroup> createState()=>_SpanBeUiRadioGroupState();
}

class _SpanBeUiRadioGroupState extends State<SpanBeUiRadioGroup> with TickerProviderStateMixin{
  final _root=GlobalKey();
  final _rings=<String,GlobalKey>{};
  final _rows=<String,GlobalKey>{};
  final _presses=<String,SpanSourceSpring>{};
  late final _x=_spring(this,0,360,32,.6),_y=_spring(this,0,360,32,.6),_dot=_spring(this,1,500,30,.6);
  String? _pressed;
  bool _visible=false,_measureQueued=false,_active=true,_reduced=false;
  bool get _animate=>!widget.disableAnimation&&!_reduced;
  @override void didChangeDependencies(){super.didChangeDependencies();_reduced=MediaQuery.disableAnimationsOf(context);}
  @override void deactivate(){_active=false;super.deactivate();}
  @override void activate(){super.activate();_active=true;_release();}
  @override void initState(){super.initState();_sync();}
  @override void didUpdateWidget(covariant SpanBeUiRadioGroup old){super.didUpdateWidget(old);_sync();}
  void _sync(){
    final values=widget.items.map((item)=>item.value).toSet();
    for(final key in _presses.keys.toList()){
      if(!values.contains(key)){_presses.remove(key)?.dispose();_rings.remove(key);_rows.remove(key);}
    }
    for(final item in widget.items){
      _rings.putIfAbsent(item.value,GlobalKey.new);
      _rows.putIfAbsent(item.value,GlobalKey.new);
      _presses.putIfAbsent(item.value,()=>_spring(this,1,500,30,.6));
    }
  }
  Rect? _rect(GlobalKey? key){
    final root=_root.currentContext?.findRenderObject(),box=key?.currentContext?.findRenderObject();
    if(root is! RenderBox||box is! RenderBox||!box.hasSize||!root.hasSize)return null;
    return (root.globalToLocal(box.localToGlobal(Offset.zero)))&box.size;
  }
  void _queueMeasure(){
    if(_measureQueued)return;
    _measureQueued=true;
    WidgetsBinding.instance.addPostFrameCallback((_){
      _measureQueued=false;
      if(!mounted||!_active)return;
      final box=_rect(_rings[widget.value]);
      if(box==null){if(_visible)setState(()=>_visible=false);return;}
      final left=box.left+6,top=box.top+6;
      final animate=_animate&&_visible;
      _target(_x,left,animate);_target(_y,top,animate);
      if(!_visible)setState(()=>_visible=true);
    });
  }
  SpanBeUiRadioItem? _at(Offset position){
    SpanBeUiRadioItem? best;var distance=double.infinity;
    for(final item in widget.items){
      if(item.disabled||widget.onChanged==null)continue;
      final rect=_rect(_rows[item.value]);if(rect==null)continue;
      // Source hit slop expands the 20pt row vertically by 14pt, without
      // moving the visible rings. In overlaps, the nearest actual row wins.
      if(position.dx<rect.left||position.dx>rect.right||position.dy<rect.top-14||position.dy>rect.bottom+14)continue;
      final d=(rect.center.dy-position.dy).abs();
      if(d<distance){distance=d;best=item;}
    }
    return best;
  }
  void _down(Offset position){
    if(!_active||!_animate)return;
    final item=_at(position);if(item==null)return;
    _pressed=item.value;_target(_presses[item.value]!, .92,_animate);
    if(widget.value==item.value)_target(_dot,.92,_animate);
  }
  void _release(){
    if(!_active)return;
    final previous=_pressed;_pressed=null;
    if(previous!=null&&_presses.containsKey(previous))_target(_presses[previous]!,1,_animate);
    _target(_dot,1,_animate);
  }
  void _choose(SpanBeUiRadioItem item){
    if(!item.disabled&&item.value!=widget.value)widget.onChanged?.call(item.value);
  }
  Widget _row(SpanBeUiRadioItem item,BuildContext context){
    final selected=widget.value==item.value,enabled=!item.disabled&&widget.onChanged!=null;
    final ring=_presses[item.value]!;
    final child=Row(key:_rows[item.value],mainAxisSize:MainAxisSize.min,
      crossAxisAlignment:item.description==null?CrossAxisAlignment.center:CrossAxisAlignment.start,
      children:[
        SizedBox(key:_rings[item.value],width:20,height:20,
          child:AnimatedBuilder(animation:ring,builder:(context,child)=>Transform.scale(scale:ring.position,child:child),
            child:TweenAnimationBuilder<double>(tween:Tween(end:selected?1:0),duration:_animate?const Duration(milliseconds:200):Duration.zero,
              curve:_sourceTiming,builder:(context,p,_)=>DecoratedBox(decoration:BoxDecoration(
                shape:BoxShape.circle,border:Border.all(width:2,color:_mix(_muted(context).withValues(alpha:.5),_primary,p))))))),
        const SizedBox(width:12),
        Flexible(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(item.label,style:TextStyle(fontSize:14,height:20/14,color:_fg(context))),
          if(item.description!=null)...[const SizedBox(height:2),Text(item.description!,style:TextStyle(fontSize:12,color:_muted(context)))],
        ])),
      ]);
    return Semantics(key:item.actionKey,container:true,checked:selected,inMutuallyExclusiveGroup:true,
      enabled:enabled,label:item.label,hint:item.description,onTap:enabled?()=>_choose(item):null,
      child:FocusableActionDetector(enabled:enabled,
        shortcuts:const {SingleActivator(LogicalKeyboardKey.enter):ActivateIntent(),SingleActivator(LogicalKeyboardKey.space):ActivateIntent()},
        actions:{ActivateIntent:CallbackAction<ActivateIntent>(onInvoke:(_){_choose(item);return null;})},
        child:ExcludeSemantics(child:Opacity(opacity:item.disabled ? .6 : 1,child:child))));
  }
  @override Widget build(BuildContext context){
    _queueMeasure();
    if(!_animate){
      for(final ring in _presses.values){_target(ring,1,false);}
      _target(_dot,1,false);
    }
    final rows=[for(final item in widget.items)_row(item,context)];
    final group=widget.horizontal?Wrap(spacing:12,runSpacing:12,children:rows):
      Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,
        children:[for(var i=0;i<rows.length;i++)...[if(i>0)const SizedBox(height:12),rows[i]]]);
    return Listener(behavior:HitTestBehavior.translucent,onPointerDown:(e)=>_down(e.localPosition),
      onPointerUp:(_)=>_release(),onPointerCancel:(_)=>_release(),child:GestureDetector(excludeFromSemantics:true,behavior:HitTestBehavior.translucent,
      onTapCancel:_release,onTapUp:(e){if(!_active)return;final item=_at(e.localPosition);_release();if(item!=null)_choose(item);},
      child:Stack(key:_root,clipBehavior:Clip.none,children:[
        group,
        if(_visible)AnimatedBuilder(animation:Listenable.merge([_x,_y,_dot]),builder:(context,_)=>Positioned(
          key:const ValueKey('beui-radio-dot'),left:_x.position,top:_y.position,
          child:IgnorePointer(child:ExcludeSemantics(child:Transform.scale(scale:_dot.position,
            child:const SizedBox(width:8,height:8,child:DecoratedBox(decoration:BoxDecoration(color:_primary,shape:BoxShape.circle)))))))),
      ])));
  }
  @override void dispose(){_active=false;for(final spring in _presses.values){spring.dispose();}_x.dispose();_y.dispose();_dot.dispose();super.dispose();}
}

enum SpanBeUiSwitchSize { sm, md }

/// Native controlled switch: source optical geometry and independent travel,
/// press-stretch and track-color motion. Disabled touches shake but never toggle.
class SpanBeUiSwitch extends StatefulWidget {
  const SpanBeUiSwitch({super.key,required this.checked,required this.onChanged,
    this.label,this.size=SpanBeUiSwitchSize.md,this.disabled=false,this.disableAnimation=false});
  final bool checked,disabled,disableAnimation;
  final ValueChanged<bool>? onChanged;
  final String? label;
  final SpanBeUiSwitchSize size;
  @override State<SpanBeUiSwitch> createState()=>_SpanBeUiSwitchState();
}

class _SpanBeUiSwitchState extends State<SpanBeUiSwitch> with TickerProviderStateMixin{
  late final _travel=_spring(this,widget.checked?1:0,800,80,4),_press=_spring(this,0,800,80,4);
  late final _shake=AnimationController(vsync:this,duration:const Duration(milliseconds:800));
  late final _shakeValue=TweenSequence<double>([
    TweenSequenceItem(tween:ConstantTween<double>(0),weight:200),
    TweenSequenceItem(tween:Tween<double>(begin:0,end:-2).chain(CurveTween(curve:_sourceTiming)),weight:150),
    TweenSequenceItem(tween:Tween<double>(begin:-2,end:2).chain(CurveTween(curve:_sourceTiming)),weight:150),
    TweenSequenceItem(tween:Tween<double>(begin:2,end:-1).chain(CurveTween(curve:_sourceTiming)),weight:150),
    TweenSequenceItem(tween:Tween<double>(begin:-1,end:0).chain(CurveTween(curve:_sourceTiming)),weight:150),
  ]).animate(_shake);
  bool _active=true,_reduced=false;
  bool get _animate=>!widget.disableAnimation&&!_reduced;
  bool get _enabled=>!widget.disabled&&widget.onChanged!=null;
  @override void deactivate(){_active=false;super.deactivate();}
  @override void activate(){super.activate();_active=true;_up();}
  @override void didUpdateWidget(covariant SpanBeUiSwitch old){super.didUpdateWidget(old);_target(_travel,widget.checked?1:0,_animate);if(!_enabled)_target(_press,0,false);}
  @override void didChangeDependencies(){super.didChangeDependencies();_reduced=MediaQuery.disableAnimationsOf(context);if(!_animate){_target(_travel,widget.checked?1:0,false);_target(_press,0,false);_shake.reset();}}
  void _down(){
    if(!_active||!_animate)return;
    if(!_enabled){_shake.forward(from:0);}else{_target(_press,1,true);}
  }
  void _up(){if(_active)_target(_press,0,_animate);}
  void _toggle(){if(_active&&_enabled)widget.onChanged?.call(!widget.checked);}
  @override Widget build(BuildContext context){
    final small=widget.size==SpanBeUiSwitchSize.sm;
    final width=small?40.0:48.0,height=small?24.0:28.0,pad=small?3.0:4.0,thumb=small?18.0:20.0,stretch=small?3.0:4.0;
    final distance=width-2*pad-thumb;
    final rtl=Directionality.of(context)==TextDirection.rtl;
    final control=TweenAnimationBuilder<double>(tween:Tween(end:widget.checked?1:0),duration:_animate?const Duration(milliseconds:200):Duration.zero,
      curve:_sourceTiming,builder:(context,p,_)=>SizedBox(width:width,height:height,child:DecoratedBox(
        key:const ValueKey('beui-switch-track'),decoration:BoxDecoration(borderRadius:BorderRadius.circular(height/2),
          color:_mix(_muted(context).withValues(alpha:.6),_primary,p)),
        child:AnimatedBuilder(animation:Listenable.merge([_travel,_press,_shakeValue]),builder:(context,_){
          final grow=stretch*_press.position,lead=widget.checked?-grow:0.0;
          final logical=pad+_travel.position*distance+lead;
          final left=rtl?width-logical-thumb-grow:logical;
          return Stack(clipBehavior:Clip.none,children:[Positioned(left:left+_shakeValue.value,top:pad,
            child:Transform.scale(scale:1-.1*_press.position,child:Container(
              key:const ValueKey('beui-switch-thumb'),width:thumb+grow,height:thumb,
              decoration:BoxDecoration(color:_background(context),borderRadius:BorderRadius.circular(thumb/2),
                boxShadow:const [BoxShadow(offset:Offset(0,2),blurRadius:4,color:Color(0x2e000000))]))))]);
        }))));
    return Semantics(toggled:widget.checked,enabled:_enabled,label:widget.label??'Switch',onTap:_enabled?_toggle:null,
      child:FocusableActionDetector(enabled:_enabled,
        shortcuts:const {SingleActivator(LogicalKeyboardKey.enter):ActivateIntent(),SingleActivator(LogicalKeyboardKey.space):ActivateIntent()},
        actions:{ActivateIntent:CallbackAction<ActivateIntent>(onInvoke:(_){_toggle();return null;})},
        child:Listener(behavior:HitTestBehavior.opaque,onPointerDown:(_)=>_down(),onPointerUp:(_)=>_up(),onPointerCancel:(_)=>_up(),
          child:GestureDetector(excludeFromSemantics:true,behavior:HitTestBehavior.opaque,onTapCancel:_up,onTap:_toggle,
          child:Opacity(opacity:widget.disabled ? .6 : 1,child:ConstrainedBox(constraints:const BoxConstraints(minHeight:48),
            child:Row(mainAxisSize:MainAxisSize.min,children:[control,
              if(widget.label!=null)...[const SizedBox(width:12),Flexible(child:ExcludeSemantics(child:Text(widget.label!,style:TextStyle(fontSize:14,color:_fg(context)))))]])))))));
  }
  @override void dispose(){_active=false;_travel.dispose();_press.dispose();_shake.dispose();super.dispose();}
}

/// Source six-decimal nearest step, including an uneven terminal max.
double spanBeUiSnapSliderValue(double next,double min,double max,double step){
  if(!(max>min))return min;
  if(!(step>0))return next.clamp(min,max).toDouble();
  double fixed(double x)=>double.parse(x.toStringAsFixed(6));
  final whole=fixed((max-min)/step).floor();
  final last=fixed(min+whole*step);
  final grid=((next-min)/step).round()*step+min;
  final nearest=grid.clamp(min,last).toDouble();
  return fixed(last<max&&(next-max).abs()<=(next-nearest).abs()?max:nearest);
}

/// Native bar-thumb stepped range slider. This is the pinned source's single
/// value range control, not a two-thumb interval slider.
class SpanBeUiRangeSlider extends StatefulWidget {
  const SpanBeUiRangeSlider({super.key,required this.value,required this.onChanged,
    this.onSlidingComplete,this.min=0,this.max=100,this.step=1,this.showTicks=true,
    this.disabled=false,this.disableAnimation=false,this.label='Range slider',this.formatValue});
  final double value,min,max,step;
  final ValueChanged<double>? onChanged,onSlidingComplete;
  final bool showTicks,disabled,disableAnimation;
  final String label;
  final String Function(double)? formatValue;
  @override State<SpanBeUiRangeSlider> createState()=>_SpanBeUiRangeSliderState();
}

class _SliderIntent extends Intent{
  const _SliderIntent(this.delta,{this.edge=false});
  final double delta;final bool edge;
}

class _SpanBeUiRangeSliderState extends State<SpanBeUiRangeSlider> with TickerProviderStateMixin{
  double get _lo=>widget.min;
  double get _hi=>math.max(widget.min,widget.max);
  double get _step=>widget.step>0?widget.step:1;
  double get _current=>widget.value.clamp(_lo,_hi).toDouble();
  double _fraction(double value)=>_hi>_lo?(value-_lo)/(_hi-_lo):0;
  late double _reported=_current;
  late final _position=_spring(this,_fraction(_current),700,50,.5),_stretch=_spring(this,1,500,14,.7);
  bool _active=true,_reduced=false;
  bool get _animate=>!widget.disableAnimation&&!_reduced;
  bool get _enabled=>!widget.disabled&&widget.onChanged!=null;
  @override void deactivate(){_active=false;super.deactivate();}
  @override void activate(){super.activate();_active=true;_grab(false);}
  @override void didUpdateWidget(covariant SpanBeUiRangeSlider old){super.didUpdateWidget(old);
    if(widget.value!=old.value||widget.min!=old.min||widget.max!=old.max){_reported=_current;_target(_position,_fraction(_current),_animate);}
  }
  @override void didChangeDependencies(){super.didChangeDependencies();_reduced=MediaQuery.disableAnimationsOf(context);if(!_animate){_target(_position,_fraction(_current),false);_target(_stretch,1,false);}}
  void _grab(bool active){if(_active&&_enabled)_target(_stretch,active&&_animate?1.35:1,_animate);}
  void _commit(double value){
    if(!_active||!_enabled)return;
    final next=spanBeUiSnapSliderValue(value,_lo,_hi,_step);
    if(next==_reported)return;
    _reported=next;_target(_position,_fraction(next),_animate);widget.onChanged?.call(next);
  }
  void _move(double x,double width){if(width>20)_commit(_lo+_unit((x-10)/(width-20))*(_hi-_lo));}
  void _complete(){if(!_active)return;_grab(false);if(_enabled)widget.onSlidingComplete?.call(_reported);}
  String _format(double value)=>widget.formatValue?.call(value)??(value==value.roundToDouble()?value.toInt().toString():value.toString());
  @override Widget build(BuildContext context){
    final count=double.parse(((_hi-_lo)/_step).toStringAsFixed(6)).floor();
    final ticks=widget.showTicks&&count>0&&count<=50?[for(var i=0;i<=count;i++)_fraction(_lo+i*_step)]:<double>[];
    return Semantics(slider:true,enabled:_enabled,label:widget.label,value:_format(_current),
      increasedValue:_format(spanBeUiSnapSliderValue(_current+_step,_lo,_hi,_step)),
      decreasedValue:_format(spanBeUiSnapSliderValue(_current-_step,_lo,_hi,_step)),
      onIncrease:_enabled?()=>_commit(_current+_step):null,onDecrease:_enabled?()=>_commit(_current-_step):null,
      child:FocusableActionDetector(enabled:_enabled,
        shortcuts:const {SingleActivator(LogicalKeyboardKey.arrowRight):_SliderIntent(1),SingleActivator(LogicalKeyboardKey.arrowUp):_SliderIntent(1),
          SingleActivator(LogicalKeyboardKey.arrowLeft):_SliderIntent(-1),SingleActivator(LogicalKeyboardKey.arrowDown):_SliderIntent(-1),
          SingleActivator(LogicalKeyboardKey.pageUp):_SliderIntent(10),SingleActivator(LogicalKeyboardKey.pageDown):_SliderIntent(-10),
          SingleActivator(LogicalKeyboardKey.home):_SliderIntent(-1,edge:true),SingleActivator(LogicalKeyboardKey.end):_SliderIntent(1,edge:true)},
        actions:{_SliderIntent:CallbackAction<_SliderIntent>(onInvoke:(i){_commit(i.edge?(i.delta>0?_hi:_lo):_current+i.delta*_step);return null;})},
        child:LayoutBuilder(builder:(context,limits){
          final width=limits.hasBoundedWidth?limits.maxWidth:240.0;
          return SizedBox(width:width,height:48,child:Listener(
            onPointerDown:_enabled?(_)=>_grab(true):null,onPointerUp:(_)=>_grab(false),onPointerCancel:(_)=>_grab(false),
            child:RawGestureDetector(behavior:HitTestBehavior.opaque,excludeFromSemantics:true,
              gestures:_enabled?<Type,GestureRecognizerFactory>{
                HorizontalDragGestureRecognizer:GestureRecognizerFactoryWithHandlers<HorizontalDragGestureRecognizer>(
                  ()=>HorizontalDragGestureRecognizer(),(r){r.gestureSettings=const DeviceGestureSettings(touchSlop:4);r.dragStartBehavior=DragStartBehavior.down;
                    r.onStart=(e)=>_move(e.localPosition.dx,width);r.onUpdate=(e)=>_move(e.localPosition.dx,width);
                    r.onEnd=(_)=>_complete();r.onCancel=()=>_grab(false);}),
                TapGestureRecognizer:GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                  ()=>TapGestureRecognizer(),(r){r.gestureSettings=const DeviceGestureSettings(touchSlop:10);
                    r.onTapUp=(e){_move(e.localPosition.dx,width);_complete();};r.onTapCancel=()=>_grab(false);}),
              }:const <Type,GestureRecognizerFactory>{},
              child:Center(child:Opacity(opacity:widget.disabled ? .5 : 1,child:AnimatedBuilder(animation:Listenable.merge([_position,_stretch]),builder:(context,_)=>CustomPaint(
                key:const ValueKey('beui-range-track'),size:Size(width,40),painter:_RangePaint(_position.position,_stretch.position,ticks,_surface(context),_fg(context)))))),
            )));
        })));
  }
  @override void dispose(){_active=false;_position.dispose();_stretch.dispose();super.dispose();}
}

class _RangePaint extends CustomPainter{
  const _RangePaint(this.p,this.stretch,this.ticks,this.surface,this.foreground);
  final double p,stretch;final List<double> ticks;final Color surface,foreground;
  @override void paint(Canvas canvas,Size size){
    final clip=RRect.fromRectAndRadius(Offset.zero&size,const Radius.circular(8));
    canvas.drawRRect(clip,Paint()..color=surface);canvas.save();canvas.clipRRect(clip);
    final fillWidth=math.max(0.0,size.width-4),percent=p*100;
    final translation=percent>=100?0.0:((percent-100)/100)*fillWidth+14-.16*percent;
    final fillClip=RRect.fromRectAndRadius(Rect.fromLTWH(2,0,fillWidth,size.height),const Radius.circular(8));
    canvas.save();canvas.clipRRect(fillClip);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(2+translation,0,fillWidth,size.height),const Radius.circular(8)),Paint()..color=foreground.withValues(alpha:.15));canvas.restore();
    for(final tick in ticks){canvas.drawCircle(Offset(10+tick*(size.width-20),size.height/2),2,Paint()..color=foreground.withValues(alpha:.25));}
    final h=24*stretch;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(8+(size.width-20)*p,(size.height-h)/2,4,h),const Radius.circular(2)),Paint()..color=foreground);
    canvas.restore();
  }
  @override bool shouldRepaint(covariant _RangePaint old)=>old.p!=p||old.stretch!=stretch||old.foreground!=foreground||old.surface!=surface||old.ticks!=ticks;
}

enum SpanBeUiTabsVariant { pill, segment, underline }

class SpanBeUiTab {
  const SpanBeUiTab(this.value,this.label,{this.icon,this.disabled=false,this.actionKey});
  final String value,label;
  final IconData? icon;
  final bool disabled;
  final Key? actionKey;
}

/// Native tabs with one moving indicator, synchronized clipped on-indicator
/// text colors, and optional selected-only icons whose widths spring open.
class SpanBeUiTabs extends StatefulWidget {
  const SpanBeUiTabs({super.key,required this.tabs,required this.value,required this.onChanged,
    this.variant=SpanBeUiTabsVariant.pill,this.selectedIconsOnly=false,this.disableAnimation=false,
    this.contentBuilder});
  final List<SpanBeUiTab> tabs;
  final String value;
  final ValueChanged<String>? onChanged;
  final SpanBeUiTabsVariant variant;
  final bool selectedIconsOnly,disableAnimation;
  final Widget Function(BuildContext,String)? contentBuilder;
  @override State<SpanBeUiTabs> createState()=>_SpanBeUiTabsState();
}
class _SpanBeUiTabsState extends State<SpanBeUiTabs> with TickerProviderStateMixin{
  final _scroll=ScrollController();
  final _icons=<String,SpanSourceSpring>{};
  late final _x=_spring(this,0,245,36,1.2),_width=_spring(this,0,245,36,1.2);
  bool _indicator=false,_leftFade=false,_rightFade=false,_revealQueued=false;
  double _targetStart=0,_targetWidth=0;
  bool get _animate=>!widget.disableAnimation&&!MediaQuery.disableAnimationsOf(context);
  bool get _underline=>widget.variant==SpanBeUiTabsVariant.underline;
  double get _pad=>widget.variant==SpanBeUiTabsVariant.pill?4:widget.variant==SpanBeUiTabsVariant.segment?2:0;
  double get _gap=>widget.variant==SpanBeUiTabsVariant.segment?0:4;
  double get _horizontal=>_underline?12:14;
  double get _radius=>widget.variant==SpanBeUiTabsVariant.pill?9999:8;
  @override void initState(){super.initState();_sync();_scroll.addListener(_edges);}
  @override void didUpdateWidget(covariant SpanBeUiTabs old){super.didUpdateWidget(old);_sync();}
  void _sync(){
    final values=widget.tabs.map((t)=>t.value).toSet();
    for(final key in _icons.keys.toList()){
      if(!values.contains(key))_icons.remove(key)?.dispose();
    }
    for(final tab in widget.tabs){
      _icons.putIfAbsent(tab.value,()=>_spring(this,!widget.selectedIconsOnly||tab.value==widget.value?1:0,460,30,.55));
    }
  }
  double _textWidth(SpanBeUiTab tab,TextStyle style,BuildContext context){
    final p=TextPainter(text:TextSpan(text:tab.label,style:style),maxLines:1,
      textDirection:Directionality.of(context),textScaler:MediaQuery.textScalerOf(context))..layout();
    final result=p.width.ceilToDouble();p.dispose();return result;
  }
  void _edges(){
    if(!mounted||!_scroll.hasClients||!_scroll.position.hasContentDimensions)return;
    final left=_scroll.offset>1,right=_scroll.offset<_scroll.position.maxScrollExtent-1;
    if(left!=_leftFade||right!=_rightFade)setState((){_leftFade=left;_rightFade=right;});
  }
  void _queueReveal(double start,double width){
    _targetStart=start;_targetWidth=width;
    if(_revealQueued)return;
    _revealQueued=true;
    WidgetsBinding.instance.addPostFrameCallback((_){
      _revealQueued=false;if(!mounted||!_scroll.hasClients||!_scroll.position.hasContentDimensions)return;
      final p=_scroll.position,offset=_scroll.offset;
      if(p.maxScrollExtent>1){
        double next=offset;
        if(_targetStart<offset+32){next=_targetStart-32;}
        else if(_targetStart+_targetWidth>offset+p.viewportDimension-32){next=_targetStart+_targetWidth-p.viewportDimension+32;}
        next=next.clamp(p.minScrollExtent,p.maxScrollExtent).toDouble();
        if((next-offset).abs()>1){
          if(_animate){_scroll.animateTo(next,duration:const Duration(milliseconds:250),curve:_out);}
          else{_scroll.jumpTo(next);}
        }
      }
      _edges();
    });
  }
  void _prepare(List<double> base){
    double x=_pad;
    double? selectedWidth,selectedX;
    for(var i=0;i<widget.tabs.length;i++){
      final tab=widget.tabs[i],shown=!widget.selectedIconsOnly||tab.value==widget.value;
      _target(_icons[tab.value]!,shown?1:0,_animate);
      final w=base[i]+(tab.icon!=null&&shown?20:0);
      if(tab.value==widget.value){selectedX=x;selectedWidth=w;}
      x+=w+_gap;
    }
    if(selectedX==null||selectedWidth==null){_indicator=false;return;}
    final changed=(!_indicator||(_x.target-selectedX).abs()>.5||(_width.target-selectedWidth).abs()>.5);
    _target(_x,selectedX,_animate&&_indicator);_target(_width,selectedWidth,_animate&&_indicator);
    _indicator=true;if(changed)_queueReveal(selectedX,selectedWidth);
  }
  void _select(SpanBeUiTab tab){if(!tab.disabled&&tab.value!=widget.value)widget.onChanged?.call(tab.value);}
  Widget _label(SpanBeUiTab tab,TextStyle style,Color color,double reveal){
    final open=_unit(reveal);
    return Row(mainAxisSize:MainAxisSize.min,children:[
      if(tab.icon!=null)...[
        SizedBox(width:14*open,height:14,child:ClipRect(child:OverflowBox(minWidth:14,maxWidth:14,
          child:Opacity(opacity:open,child:Transform.scale(scale:.6+.4*reveal,
            child:Icon(tab.icon,size:14,color:color)))))),
        SizedBox(width:6*open),
      ],
      Text(tab.label,maxLines:1,softWrap:false,style:style.copyWith(color:color)),
    ]);
  }
  Widget _tab(BuildContext context,SpanBeUiTab tab,TextStyle style,double tabX,double width,double height,double reveal){
    final enabled=!tab.disabled&&widget.onChanged!=null,selected=widget.value==tab.value;
    final start=math.max(0.0,_x.position-tabX);
    final end=math.min(width,_x.position+_width.position-tabX);
    final shadow=tab.disabled ? .5 : 1.0;
    final inner=Stack(fit:StackFit.expand,children:[
      Center(child:_label(tab,style,_underline&&selected?_fg(context):_muted(context),reveal)),
      if(!_underline&&_indicator&&end>start)IgnorePointer(child:ExcludeSemantics(child:ClipRect(
        clipper:_TabOverlap(start,end),child:Center(child:_label(tab,style,Colors.white,reveal))))),
    ]);
    return Positioned(left:tabX,top:_pad,width:width,height:height,
      child:Semantics(key:tab.actionKey,label:tab.label,button:true,selected:selected,enabled:enabled,onTap:enabled?()=>_select(tab):null,
        child:FocusableActionDetector(enabled:enabled,
          shortcuts:const {SingleActivator(LogicalKeyboardKey.enter):ActivateIntent(),SingleActivator(LogicalKeyboardKey.space):ActivateIntent()},
          actions:{ActivateIntent:CallbackAction<ActivateIntent>(onInvoke:(_){_select(tab);return null;})},
          child:GestureDetector(excludeFromSemantics:true,behavior:HitTestBehavior.opaque,onTap:enabled?()=>_select(tab):null,
            child:ExcludeSemantics(child:Opacity(opacity:shadow,child:inner))))));
  }
  @override Widget build(BuildContext context){
    if(widget.tabs.isEmpty)return const SizedBox.shrink();
    const style=TextStyle(fontSize:14,fontWeight:FontWeight.w500,height:20/14);
    final base=[for(final t in widget.tabs)_textWidth(t,style,context)+_horizontal*2];
    final scaledLine=MediaQuery.textScalerOf(context).scale(20);
    final height=_underline?math.max(44.0,scaledLine+14):scaledLine+12;
    _prepare(base);
    final list=AnimatedBuilder(animation:Listenable.merge([_x,_width,..._icons.values]),builder:(context,_){
      final live=<double>[];final lefts=<double>[];double x=_pad;
      for(var i=0;i<widget.tabs.length;i++){
        final t=widget.tabs[i];final icon=t.icon!=null?20*_unit(_icons[t.value]!.position):0.0;
        lefts.add(x);final width=base[i]+icon;live.add(width);x+=width+_gap;
      }
      final total=x-_gap+_pad;
      final surface=_underline?_background(context):_surface(context);
      return Align(alignment:Alignment.centerLeft,child:ClipRRect(borderRadius:BorderRadius.circular(_underline?0:_radius),
        child:Stack(children:[
          SingleChildScrollView(controller:_scroll,scrollDirection:Axis.horizontal,
            child:Container(width:total,height:height+2*_pad,decoration:BoxDecoration(color:_underline?Colors.transparent:surface,
              border:_underline?Border(bottom:BorderSide(color:_border(context))):null),
              child:Stack(clipBehavior:Clip.hardEdge,children:[
                if(_indicator)Positioned(key:const ValueKey('beui-tabs-indicator'),left:_x.position,top:_underline?height-1:_pad,
                  width:math.max(0.0,_width.position),height:_underline?1:height,
                  child:IgnorePointer(child:DecoratedBox(decoration:BoxDecoration(color:_primary,
                    borderRadius:BorderRadius.circular(_underline?0:_radius))))),
                for(var i=0;i<widget.tabs.length;i++)_tab(context,widget.tabs[i],style,lefts[i],live[i],height,_icons[widget.tabs[i].value]!.position),
              ]),
            )),
          if(_leftFade)Positioned(left:0,top:0,bottom:0,width:24,child:IgnorePointer(child:DecoratedBox(decoration:BoxDecoration(
            gradient:LinearGradient(colors:[surface,surface.withValues(alpha:0)]))))),
          if(_rightFade)Positioned(right:0,top:0,bottom:0,width:24,child:IgnorePointer(child:DecoratedBox(decoration:BoxDecoration(
            gradient:LinearGradient(colors:[surface.withValues(alpha:0),surface]))))),
        ])));
    });
    return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[list,
      if(widget.contentBuilder!=null&&widget.tabs.any((t)=>t.value==widget.value))...[
        const SizedBox(height:16),
        TweenAnimationBuilder<double>(key:ValueKey('beui-tabs-content/${widget.value}'),
          tween:Tween(begin:_animate?0:1,end:1),duration:_animate?const Duration(milliseconds:180):Duration.zero,
          curve:_out,builder:(context,p,child)=>Opacity(opacity:p,child:Transform.translate(offset:Offset(0,4*(1-p)),child:child)),
          child:widget.contentBuilder!(context,widget.value)),
      ],
    ]);
  }
  @override void dispose(){_scroll.removeListener(_edges);_scroll.dispose();_x.dispose();_width.dispose();for(final spring in _icons.values){spring.dispose();}super.dispose();}
}
class _TabOverlap extends CustomClipper<Rect>{
  const _TabOverlap(this.start,this.end);final double start,end;
  @override Rect getClip(Size size)=>Rect.fromLTRB(start,0,end,size.height);
  @override bool shouldReclip(covariant _TabOverlap old)=>old.start!=start||old.end!=end;
}
