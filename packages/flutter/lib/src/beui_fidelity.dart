// Native beUI behavioral port, MIT, Copyright (c) 2026 beUI and Saurabh.
// Pinned starc007/beui-native 2398ef944a08417486b57e2882cb7d887a8b1c3e.
// Duration/energy spring adaptation: Reanimated 4.7.1, Software Mansion, MIT.
// See MOTION-LICENSE and REANIMATED-LICENSE-MIT.
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

const _easeOut = Cubic(.16, 1, .3, 1);
const _primary = Color(0xff0285f7);
Color _background(BuildContext c) => Theme.of(c).brightness == Brightness.dark
    ? const Color(0xff151515) : const Color(0xfffcfcfc);
Color _surface(BuildContext c) => Theme.of(c).brightness == Brightness.dark
    ? const Color(0xff1c1c1c) : const Color(0xfff5f5f5);
Color _foreground(BuildContext c) => Theme.of(c).brightness == Brightness.dark
    ? const Color(0xfff2f2f2) : const Color(0xff0b0b0b);
Color _muted(BuildContext c) => Theme.of(c).brightness == Brightness.dark
    ? const Color(0xff868686) : const Color(0xff636363);

/// Source duration is perceptual; actual energy settling uses ×1.5 and
/// threshold 6e-9. Integrate the continuous damped solution per real frame.
class _BeSpring extends ChangeNotifier {
  _BeSpring(this.position, TickerProvider provider) : target = position {
    _ticker = provider.createTicker(_tick);
  }
  late final Ticker _ticker;
  double position, target;
  double velocity = 0, _k = 500, _m = .6, _zeta = 1, _energy = 1;
  Duration _last = Duration.zero;

  void snap(double value) {
    _ticker.stop();
    position = target = value;
    velocity = 0;
    notifyListeners();
  }

  void to(double value, {double k = 500, double damping = 30, double mass = .6,
      int? durationMs, double? dampingRatio}) {
    if (_ticker.isActive && target == value) return;
    _ticker.stop();
    final x = position - value;
    target = value;
    if (x.abs() < 1e-12) { snap(value); return; }
    if ((value > position && velocity < 0) || (value < position && velocity > 0)) velocity = 0;
    _m = durationMs == null ? mass : 4;
    _zeta = dampingRatio ?? damping / (2 * math.sqrt(k * mass));
    _k = durationMs == null ? k : _durationStiffness(x, velocity, _m, _zeta, durationMs);
    // The source energy reference uses configured default velocity (0),
    // while the actual frame solver may retain toward-target momentum.
    _energy = .5 * _k * x*x;
    _last = Duration.zero;
    _ticker.start();
  }

  double _durationStiffness(double x, double v, double m, double zeta, int ms) {
    final time = ms * .0015;
    var lo = 2.220446049250313e-16, hi = 8000.0;
    for (var i = 0; i < 100; i++) {
      final k = (lo + hi) / 2;
      final omega = math.sqrt(k/m) * zeta;
      final envelope = math.exp(-omega*time);
      final displacement = (x + (v+x*omega)*time)*envelope;
      final speed = -omega*displacement + (v+x*omega)*envelope;
      final start = .5*k*x*x + .5*m*v*v;
      final remaining = (.5*k*displacement*displacement + .5*m*speed*speed)/start;
      if ((remaining-6e-9).abs() < 6e-12) return k;
      if (remaining > 6e-9) { lo = k; } else { hi = k; }
    }
    return (lo+hi)/2;
  }

  void _tick(Duration elapsed) {
    final time = math.min(.064, math.max(0.0, (elapsed-_last).inMicroseconds/1e6));
    _last = elapsed;
    final x = position - target, v = velocity, w = math.sqrt(_k/_m), z = _zeta;
    if (z < 1) {
      final w1 = w * math.sqrt(1-z*z);
      final sin = math.sin(w1*time), cos = math.cos(w1*time);
      final env = math.exp(-z*w*time);
      final q = env * (sin*((v+z*w*x)/w1) + x*cos);
      position = target + q;
      velocity = -z*w*q + env*(cos*(v+z*w*x)-w1*x*sin);
    } else {
      final env = math.exp(-w*time), q = x + (v+w*x)*time;
      position = target + env*q;
      velocity = -w*env*q + env*(v+w*x);
    }
    final dx = position - target;
    if ((.5*_k*dx*dx + .5*_m*velocity*velocity)/_energy <= 6e-9) {
      position = target; velocity = 0; _ticker.stop();
    }
    notifyListeners();
  }

  @override
  void dispose() { _ticker.dispose(); super.dispose(); }
}

Color _gammaMix(Color a, Color b, double p) {
  double mix(double x, double y) =>
      math.pow(math.pow(x, 2.2)*(1-p)+math.pow(y, 2.2)*p, 1/2.2).toDouble();
  return Color.from(alpha: a.a+(b.a-a.a)*p, red: mix(a.r,b.r), green: mix(a.g,b.g), blue: mix(a.b,b.b));
}

class _DrawPath extends CustomPainter {
  const _DrawPath(this.points, this.stroke, this.progress, this.color);
  final List<Offset> points;
  final double stroke, progress;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || points.length < 2) return;
    final unit = size.width / 24;
    final path = Path()..moveTo(points.first.dx*unit, points.first.dy*unit);
    for (final p in points.skip(1)) { path.lineTo(p.dx*unit,p.dy*unit); }
    final metric = path.computeMetrics().first;
    canvas.drawPath(metric.extractPath(0,metric.length*progress.clamp(0.0,1.0)),
      Paint()..color=color..strokeWidth=stroke*unit..style=PaintingStyle.stroke
      ..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round);
  }
  @override
  bool shouldRepaint(_DrawPath old) => old.progress != progress || old.color != color || old.points != points;
}

const _check = [Offset(5,13),Offset(9,17),Offset(19,7)];
const _dash = [Offset(6,12),Offset(18,12)];
const _chevron = [Offset(6,9),Offset(12,15),Offset(18,9)];

/// Pinned beUI checkbox: 20dp box, 12dp mark, 300/200ms drawing delay,
/// source press spring, independent presence and fill timing.
class SpanBeUiCheckbox extends StatefulWidget {
  const SpanBeUiCheckbox({
    super.key, required this.checked, required this.onChanged,
    this.indeterminate = false, this.label, this.description,
    this.semanticLabel, this.disabled = false, this.animated = true,
  });
  final bool checked, indeterminate, disabled, animated;
  final String? label, description, semanticLabel;
  final ValueChanged<bool>? onChanged;

  @override
  State<SpanBeUiCheckbox> createState() => _SpanBeUiCheckboxState();
}

class _SpanBeUiCheckboxState extends State<SpanBeUiCheckbox> with TickerProviderStateMixin {
  late final _press = _BeSpring(1,this);
  late final _active = AnimationController(vsync:this, value: _show ? 1 : 0);
  late final _checkPresence = AnimationController(vsync:this, value: _isCheck ? 1 : 0);
  late final _dashPresence = AnimationController(vsync:this, value: widget.indeterminate ? 1 : 0);
  late final _checkDraw = AnimationController(vsync:this, value: _isCheck ? 1 : 0,
    duration: const Duration(milliseconds:340));
  late final _dashDraw = AnimationController(vsync:this, value: widget.indeterminate ? 1 : 0,
    duration: const Duration(milliseconds:240));
  bool _reduce = false;
  bool get _show => widget.checked || widget.indeterminate;
  bool get _isCheck => widget.checked && !widget.indeterminate;
  bool get _enabled => !widget.disabled && widget.onChanged != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = !widget.animated || MediaQuery.disableAnimationsOf(context);
    if (_reduce) _sync();
  }

  @override
  void didUpdateWidget(SpanBeUiCheckbox oldWidget) {
    super.didUpdateWidget(oldWidget);
    _reduce = !widget.animated || MediaQuery.disableAnimationsOf(context);
    if (widget.checked != oldWidget.checked || widget.indeterminate != oldWidget.indeterminate ||
        widget.animated != oldWidget.animated || widget.disabled != oldWidget.disabled) _sync();
  }

  void _mark(AnimationController presence, AnimationController draw, bool show) {
    if (_reduce) { presence.value = show ? 1 : 0; draw.value = 1; return; }
    if (show && presence.value < 1) draw.forward(from:0);
    presence.animateTo(show ? 1 : 0,duration:const Duration(milliseconds:160),curve:_easeOut);
  }

  void _sync() {
    if (_reduce) { _active.value = _show ? 1 : 0; _press.snap(1); }
    else { _active.animateTo(_show ? 1 : 0,duration:const Duration(milliseconds:200),
        curve:Curves.easeInOutQuad); }
    if (!_enabled) _press.snap(1);
    _mark(_checkPresence,_checkDraw,_isCheck);
    _mark(_dashPresence,_dashDraw,widget.indeterminate);
  }

  void _setPress(bool pressed) { if (_enabled && !_reduce) _press.to(pressed ? .92 : 1); }

  @override
  void dispose() {
    _press.dispose(); _active.dispose(); _checkPresence.dispose(); _dashPresence.dispose();
    _checkDraw.dispose(); _dashDraw.dispose(); super.dispose();
  }

  Widget _markLayer(AnimationController presence, AnimationController draw, List<Offset> points, double delay) =>
    Opacity(opacity:presence.value, child:Transform.scale(scale:.5+.5*presence.value,
      child:CustomPaint(size:const Size(12,12), painter:_DrawPath(points,3,
        _easeOut.transform(((draw.value-delay)/(1-delay)).clamp(0.0,1.0).toDouble()),Colors.white))));

  @override
  Widget build(BuildContext context) => Semantics(
    label:widget.semanticLabel??widget.label, hint:widget.description,
    checked:widget.indeterminate?null:widget.checked, mixed:widget.indeterminate,
    enabled:_enabled, onTap:_enabled?()=>widget.onChanged!(!widget.checked):null,
    excludeSemantics:true,
    child:FocusableActionDetector(
      enabled:_enabled,
      actions:{ActivateIntent:CallbackAction<ActivateIntent>(onInvoke:(_){widget.onChanged?.call(!widget.checked);return null;})},
      child:Listener(
        behavior:HitTestBehavior.opaque,
        onPointerDown:(_)=>_setPress(true),onPointerUp:(_)=>_setPress(false),onPointerCancel:(_)=>_setPress(false),
        child:GestureDetector(
          behavior:HitTestBehavior.opaque,onTap:_enabled?()=>widget.onChanged!(!widget.checked):null,
          onTapCancel:()=>_setPress(false),
          child:Opacity(opacity:_enabled?1:.6,child:Row(mainAxisSize:MainAxisSize.min,
            crossAxisAlignment:widget.description==null?CrossAxisAlignment.center:CrossAxisAlignment.start,
            children:[
              AnimatedBuilder(animation:Listenable.merge([_press,_active,_checkPresence,_dashPresence,_checkDraw,_dashDraw]),
                builder:(context,_)=>Transform.scale(scale:_press.position,
                  child:Container(
                    key:const ValueKey('beui-checkbox-box'),width:20,height:20,
                    decoration:BoxDecoration(
                      color:_gammaMix(_background(context),_primary,_active.value),
                      borderRadius:BorderRadius.circular(6),
                      border:Border.all(width:2,color:_gammaMix(_muted(context).withValues(alpha:.5),_primary,_active.value)),
                    ),
                    alignment:Alignment.center,
                    child:Stack(alignment:Alignment.center,children:[
                      _markLayer(_checkPresence,_checkDraw,_check,40/340),
                      _markLayer(_dashPresence,_dashDraw,_dash,40/240),
                    ]),
                  ),
                ),
              ),
              if(widget.label!=null||widget.description!=null)...[
                const SizedBox(width:12),
                Flexible(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
                  if(widget.label!=null)Text(widget.label!,style:TextStyle(fontSize:14,height:20/14,color:_foreground(context))),
                  if(widget.description!=null)Text(widget.description!,style:TextStyle(fontSize:12,color:_muted(context))),
                ])),
              ],
            ],
          )),
        ),
      ),
    ),
  );
}

class SpanBeUiAccordionItem {
  const SpanBeUiAccordionItem(this.id,this.title,{this.content,this.icon,this.disabled=false,this.actionKey});
  final String id,title;
  final Widget? content,icon;
  final bool disabled;
  final Key? actionKey;
}

/// Single-open accordion with independently animated group geometry, content
/// height/opacity and chevron, including bounded follower overlap on close.
class SpanBeUiAccordion extends StatelessWidget {
  const SpanBeUiAccordion({
    super.key,required this.items,required this.value,required this.onChanged,
    this.collapsible=true,this.animated=true,
  });
  final List<SpanBeUiAccordionItem> items;
  final String? value;
  final ValueChanged<String?> onChanged;
  final bool collapsible,animated;
  @override
  Widget build(BuildContext context) {
    final active=items.indexWhere((item)=>item.id==value);
    return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      for(var i=0;i<items.length;i++)
        _BeAccordionRow(key:ValueKey(items[i].id),item:items[i],open:active==i,
          start:active==i||i==0||active==i-1,end:active==i||i==items.length-1||active==i+1,
          separate:i>0&&(active==i||active==i-1),reduce:!animated||MediaQuery.disableAnimationsOf(context),
          toggle:()=>onChanged(active==i?(collapsible?null:items[i].id):items[i].id)),
    ]);
  }
}

class _BeAccordionRow extends StatefulWidget {
  const _BeAccordionRow({super.key,required this.item,required this.open,required this.start,
    required this.end,required this.separate,required this.reduce,required this.toggle});
  final SpanBeUiAccordionItem item;
  final bool open,start,end,separate,reduce;
  final VoidCallback toggle;
  @override
  State<_BeAccordionRow> createState()=>_BeAccordionRowState();
}

class _BeAccordionRowState extends State<_BeAccordionRow> with TickerProviderStateMixin {
  late final _gap=_BeSpring(widget.separate?12:0,this), _top=_BeSpring(widget.start?28:0,this),
      _bottom=_BeSpring(widget.end?28:0,this), _height=_BeSpring(0,this),_turn=_BeSpring(widget.open?1:0,this);
  late final _fade=AnimationController(vsync:this,value:widget.open?1:0),
      _pressed=AnimationController(vsync:this,value:0);
  double _measured=0;
  bool _firstMeasure=true;

  void _geometry() {
    final targets=[(_gap,widget.separate?12.0:0.0),(_top,widget.start?28.0:0.0),(_bottom,widget.end?28.0:0.0)];
    for(final (spring,target) in targets) {
      if(widget.reduce){spring.snap(target);}else{spring.to(target,durationMs:550,dampingRatio:.62);}
    }
  }
  void _content() {
    final target=widget.open?_measured:0.0;
    if(widget.reduce){_height.snap(target);_turn.snap(widget.open?1:0);_fade.value=widget.open?1:0;}
    else {
      _height.to(target,durationMs:widget.open?580:520,dampingRatio:widget.open ? .68 : .55);
      _turn.to(widget.open?1:0,durationMs:420,dampingRatio:.72);
      _fade.animateTo(widget.open?1:0,duration:const Duration(milliseconds:180),curve:_easeOut);
    }
  }
  void _measure(Size value) {
    if(!mounted||value.height==_measured)return;
    _measured=value.height;
    if(_firstMeasure){_firstMeasure=false;_height.snap(widget.open?_measured:0);}
    else{_content();}
  }
  @override
  void didUpdateWidget(_BeAccordionRow oldWidget){
    super.didUpdateWidget(oldWidget);
    if(widget.start!=oldWidget.start||widget.end!=oldWidget.end||widget.separate!=oldWidget.separate||widget.reduce!=oldWidget.reduce)_geometry();
    if(widget.open!=oldWidget.open||widget.reduce!=oldWidget.reduce)_content();
  }

  void _press(bool value){
    if(widget.item.disabled)return;
    _pressed.animateTo(value?1:0,duration:widget.reduce?Duration.zero:Duration(milliseconds:value?80:220));
  }

  @override
  void dispose(){_gap.dispose();_top.dispose();_bottom.dispose();_height.dispose();_turn.dispose();_fade.dispose();_pressed.dispose();super.dispose();}

  @override
  Widget build(BuildContext context)=>AnimatedBuilder(
    animation:Listenable.merge([_gap,_top,_bottom,_height,_turn,_fade,_pressed]),
    builder:(context,_){
      final gap=math.max(0.0,_gap.position),height=math.max(0.0,_height.position);
      final overlap=math.max(-14.0,math.min(0.0,_height.position))+math.max(-14.0,math.min(0.0,_gap.position));
      final raw=54+height+gap;
      return Align(heightFactor:math.max(0.0,(raw+overlap)/raw),alignment:Alignment.topCenter,
        child:Padding(padding:EdgeInsets.only(top:gap),
          child:Opacity(opacity:widget.item.disabled ? .5 : 1,
            child:ClipRRect(
              borderRadius:BorderRadius.vertical(top:Radius.circular(math.max(0.0,_top.position)),bottom:Radius.circular(math.max(0.0,_bottom.position))),
              child:ColoredBox(color:_surface(context),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
                Semantics(label:widget.item.title,button:true,expanded:widget.open,enabled:!widget.item.disabled,
                  onTap:widget.item.disabled?null:widget.toggle,excludeSemantics:true,
                  child:Listener(
                    behavior:HitTestBehavior.opaque,onPointerDown:(_)=>_press(true),onPointerUp:(_)=>_press(false),onPointerCancel:(_)=>_press(false),
                    child:GestureDetector(key:widget.item.actionKey,onTap:widget.item.disabled?null:widget.toggle,
                      onTapCancel:()=>_press(false),behavior:HitTestBehavior.opaque,
                      child:Stack(children:[
                        Positioned.fill(child:ColoredBox(color:_foreground(context).withValues(alpha:.05*_pressed.value))),
                        ConstrainedBox(constraints:const BoxConstraints(minHeight:54),child:Padding(
                          padding:const EdgeInsets.symmetric(horizontal:20,vertical:12),
                          child:Row(children:[
                            if(widget.item.icon!=null)...[SizedBox.square(dimension:28,child:Center(child:widget.item.icon)),const SizedBox(width:16)],
                            Expanded(child:Text(widget.item.title,style:TextStyle(color:_foreground(context),fontSize:15,fontWeight:FontWeight.w500))),
                            const SizedBox(width:16),
                            SizedBox.square(dimension:24,child:Center(child:Transform.rotate(angle:math.pi*_turn.position,
                              child:CustomPaint(size:const Size(16,16),painter:_DrawPath(_chevron,2,1,_muted(context)))))),
                          ]),
                        )),
                      ]),
                    ),
                  ),
                ),
                if(widget.item.content!=null)
                  ExcludeSemantics(excluding:!widget.open,child:ClipRect(child:SizedBox(height:height,child:OverflowBox(
                    minHeight:0,maxHeight:double.infinity,alignment:Alignment.topCenter,
                    child:_Measure(onChange:_measure,child:Opacity(opacity:_fade.value,child:Padding(
                      padding:const EdgeInsets.fromLTRB(20,0,20,20),child:DefaultTextStyle.merge(
                        style:TextStyle(fontSize:15,height:24/15,color:_muted(context)),child:widget.item.content!),
                    ))),
                  )))),
              ])),
            ),
          ),
        ),
      );
    },
  );
}

class _Measure extends SingleChildRenderObjectWidget {
  const _Measure({required this.onChange,required super.child});
  final ValueChanged<Size> onChange;
  @override
  RenderObject createRenderObject(BuildContext context)=>_MeasureRender(onChange);
  @override
  void updateRenderObject(BuildContext context,covariant _MeasureRender renderObject){renderObject.onChange=onChange;}
}
class _MeasureRender extends RenderProxyBox {
  _MeasureRender(this.onChange);
  ValueChanged<Size> onChange;
  Size? _last;
  @override
  void performLayout(){
    super.performLayout();
    if(size!=_last){_last=size;final measured=size;WidgetsBinding.instance.addPostFrameCallback((_)=>onChange(measured));}
  }
}

/// The 40dp beUI cart pill morphs around constant-size faces. Width and
/// arriving stepper spring separately; exit uses the 140ms preset.
class SpanBeUiAddToCart extends StatefulWidget {
  const SpanBeUiAddToCart({
    super.key,required this.quantity,required this.onChanged,this.max=99,
    this.disabled=false,this.animated=true,this.addLabel='Add to cart',
  }) : assert(quantity>=0&&quantity<=max),assert(max>0);
  final int quantity,max;
  final bool disabled,animated;
  final String addLabel;
  final ValueChanged<int>? onChanged;
  @override
  State<SpanBeUiAddToCart> createState()=>_SpanBeUiAddToCartState();
}

class _SpanBeUiAddToCartState extends State<SpanBeUiAddToCart> with TickerProviderStateMixin {
  late final _width=_BeSpring(0,this),_step=_BeSpring(widget.quantity>0?1:0,this);
  late final _exit=AnimationController(vsync:this,value:1,duration:const Duration(milliseconds:140));
  bool _closing=false,_reduce=false,_initialized=false;
  double _addWidth=112,_exitFrom=0;
  int _direction=1;
  bool get _inCart=>widget.quantity>0;
  bool get _enabled=>!widget.disabled&&widget.onChanged!=null;
  double get _progress=>_closing?_exitFrom*(1-_easeOut.transform(_exit.value)):_step.position;
  static const _style=TextStyle(fontSize:14,height:20/14,fontWeight:FontWeight.w600,color:Colors.white);

  void _measure(){
    final painter=TextPainter(text:TextSpan(text:widget.addLabel,style:_style),
      textDirection:Directionality.of(context),textScaler:MediaQuery.textScalerOf(context),maxLines:1)..layout();
    _addWidth=painter.width+64;
    painter.dispose();
  }
  @override
  void didChangeDependencies(){
    super.didChangeDependencies();
    _reduce=!widget.animated||MediaQuery.disableAnimationsOf(context);
    final oldWidth=_addWidth;_measure();
    if(!_initialized||_reduce){_width.snap(_inCart?112:_addWidth);_step.snap(_inCart?1:0);_closing=false;_initialized=true;}
    else if(oldWidth!=_addWidth&&!_inCart){_width.to(_addWidth,k:460,damping:30,mass:.55);}
  }
  @override
  void didUpdateWidget(SpanBeUiAddToCart oldWidget){
    super.didUpdateWidget(oldWidget);
    _reduce=!widget.animated||MediaQuery.disableAnimationsOf(context);
    if(oldWidget.addLabel!=widget.addLabel)_measure();
    final previous=oldWidget.quantity>0;
    if(widget.quantity!=oldWidget.quantity)_direction=widget.quantity>oldWidget.quantity?1:-1;
    if(_reduce){_width.snap(_inCart?112:_addWidth);_step.snap(_inCart?1:0);_exit.stop();_closing=false;return;}
    if(previous!=_inCart||oldWidget.addLabel!=widget.addLabel)_width.to(_inCart?112:_addWidth,k:460,damping:30,mass:.55);
    if(previous!=_inCart){
      if(_inCart){
        final from=_progress;_exit.stop();_closing=false;_step.snap(from);_step.to(1,k:460,damping:30,mass:.55);
      }else{
        _exitFrom=_progress;_step.snap(_exitFrom);_closing=true;_exit.forward(from:0);
      }
    }
  }
  @override
  void dispose(){_width.dispose();_step.dispose();_exit.dispose();super.dispose();}

  void _change(int value){
    if(!_enabled)return;
    final next=value.clamp(0,widget.max).toInt();
    if(next!=widget.quantity)widget.onChanged!(next);
  }

  Widget _button({required String label,required Widget child,required VoidCallback? action})=>Semantics(
    label:label,button:true,enabled:action!=null,onTap:action,excludeSemantics:true,
    child:Material(type:MaterialType.transparency,child:InkWell(
      borderRadius:BorderRadius.circular(99),onTap:action,
      highlightColor:Colors.white.withValues(alpha:.15),splashFactory:NoSplash.splashFactory,
      child:SizedBox.square(dimension:32,child:Center(child:Opacity(opacity:action == null ? .5 : 1,child:child))),
    )),
  );

  Widget _rolling(Widget child,Object value,{int direction=1})=>ClipRect(child:AnimatedSwitcher(
    duration:_reduce?Duration.zero:const Duration(milliseconds:260),
    reverseDuration:_reduce?Duration.zero:const Duration(milliseconds:140),
    switchInCurve:_easeOut,switchOutCurve:_easeOut,
    transitionBuilder:(widget,animation)=>AnimatedBuilder(
      animation:animation,builder:(context,child){
        final outgoing=animation.status==AnimationStatus.reverse;
        return Opacity(opacity:animation.value,child:FractionalTranslation(
          translation:Offset(0,(1-animation.value)*.9*direction*(outgoing?-1:1)),child:child));
      },child:widget,
    ),
    child:KeyedSubtree(key:ValueKey(value),child:child),
  ));

  @override
  Widget build(BuildContext context)=>Opacity(opacity:_enabled?1:.5,
    child:AnimatedBuilder(animation:Listenable.merge([_width,_step,_exit]),builder:(context,_){
      final p=_progress,opacity=p.clamp(0.0,1.0).toDouble();
      return SizedBox(width:math.max(0.0,_width.position),height:40,
        child:ClipRRect(borderRadius:BorderRadius.circular(99),child:ColoredBox(
          color:_primary,child:Stack(clipBehavior:Clip.hardEdge,children:[
            Positioned(top:0,bottom:0,left:0,width:_addWidth,child:IgnorePointer(
              ignoring:_inCart,child:ExcludeSemantics(excluding:_inCart,
                child:Opacity(opacity:1-opacity,child:Transform.scale(scale:_reduce?1:1-.08*p,
                  child:Semantics(label:widget.addLabel,button:true,onTap:_enabled?()=>_change(1):null,excludeSemantics:true,
                    child:Material(type:MaterialType.transparency,child:InkWell(
                      onTap:_enabled?()=>_change(1):null,highlightColor:Colors.white.withValues(alpha:.15),
                      child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[
                        const _CartIcon('bag'),const SizedBox(width:8),
                        Text(widget.addLabel,maxLines:1,style:_style),
                      ]),
                    )),
                  ),
                )),
              ),
            )),
            Positioned(top:0,bottom:0,left:0,width:112,child:IgnorePointer(
              ignoring:!_inCart,child:ExcludeSemantics(excluding:!_inCart,
                child:Opacity(opacity:opacity,child:Padding(padding:const EdgeInsets.symmetric(horizontal:4),
                  child:Row(children:[
                    Transform.translate(offset:Offset(_reduce?0:10*(1-p),0),
                      child:_button(label:widget.quantity<=1?'Remove from cart':'Remove one',
                        action:_enabled&&_inCart?()=>_change(widget.quantity-1):null,
                        child:_rolling(_CartIcon(widget.quantity<=1?'trash':'minus'),widget.quantity<=1?'trash':'minus'))),
                    const SizedBox(width:4),
                    SizedBox(width:32,child:Semantics(liveRegion:true,label:'${widget.quantity} in cart',excludeSemantics:true,
                      child:Center(child:_rolling(Text('${math.max(1,widget.quantity)}',style:_style),math.max(1,widget.quantity),direction:_direction)))),
                    const SizedBox(width:4),
                    Transform.translate(offset:Offset(_reduce?0:-10*(1-p),0),
                      child:_button(label:'Add one',action:_enabled&&widget.quantity<widget.max?()=>_change(widget.quantity+1):null,
                        child:const _CartIcon('plus'))),
                  ]),
                )),
              ),
            )),
          ]),
        )),
      );
    }),
  );
}

/// Original Flutter canvas implementation of the pinned MIT 24-unit line
/// icons, drawn at 16dp with 2-unit rounded strokes.
class _CartIcon extends StatelessWidget {
  const _CartIcon(this.kind);
  final String kind;
  @override
  Widget build(BuildContext context)=>CustomPaint(size:const Size(16,16),painter:_CartPainter(kind));
}

class _CartPainter extends CustomPainter {
  const _CartPainter(this.kind);
  final String kind;
  @override
  void paint(Canvas canvas,Size size){
    canvas.scale(size.width/24);
    final path=Path();
    if(kind=='bag'){
      path..moveTo(6,2)..lineTo(3,6)..lineTo(3,20)..quadraticBezierTo(3,22,5,22)
          ..lineTo(19,22)..quadraticBezierTo(21,22,21,20)..lineTo(21,6)..lineTo(18,2)..close()
          ..moveTo(3,6)..lineTo(21,6)..moveTo(16,10)..quadraticBezierTo(16,14,12,14)..quadraticBezierTo(8,14,8,10);
    }else if(kind=='trash'){
      path..moveTo(3,6)..lineTo(21,6)..moveTo(19,6)..lineTo(19,20)..quadraticBezierTo(19,22,17,22)
          ..lineTo(7,22)..quadraticBezierTo(5,22,5,20)..lineTo(5,6)..moveTo(8,6)..lineTo(8,4)
          ..quadraticBezierTo(8,2,10,2)..lineTo(14,2)..quadraticBezierTo(16,2,16,4)..lineTo(16,6);
    }else{
      path..moveTo(5,12)..lineTo(19,12);
      if(kind=='plus'){path..moveTo(12,5)..lineTo(12,19);}
    }
    canvas.drawPath(path,Paint()..color=Colors.white..strokeWidth=2..style=PaintingStyle.stroke
      ..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round);
  }
  @override
  bool shouldRepaint(_CartPainter old)=>old.kind!=kind;
}
