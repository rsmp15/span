// Native behavioral adaptations of MIT beUI Native 2398ef944a08417486b57e2882cb7d887a8b1c3e.
// Source icon geometry and motion presets are attributed in MOTION-LICENSE.
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'source_motion.dart';

const _out=Cubic(.16,1,.3,1),_in=Cubic(.55,0,1,.45),_inOut=Cubic(.77,0,.175,1);
const _primary=Color(0xff0285f7),_rose=Color(0xfff43f5e),_success=Color(0xff22c55e);
Color _fg(BuildContext c)=>Theme.of(c).brightness==Brightness.dark?const Color(0xfff2f2f2):const Color(0xff0b0b0b);
Color _muted(BuildContext c)=>Theme.of(c).brightness==Brightness.dark?const Color(0xff868686):const Color(0xff636363);
Color _bg(BuildContext c)=>Theme.of(c).brightness==Brightness.dark?const Color(0xff151515):const Color(0xfffcfcfc);
Color _border(BuildContext c)=>Theme.of(c).brightness==Brightness.dark?const Color(0xff444444):const Color(0xffd0d0d0);
double _clamp(double x)=>x.clamp(0.0,1.0).toDouble();

/// One real scalar, with source spring/timing channels preserving current values
/// across controlled updates and cancelling pending delayed transitions.
class _Scalar extends ChangeNotifier{
  _Scalar(TickerProvider vsync,double value,{double k=500,double damping=30,double mass=.6}):
    _spring=SpanSourceSpring(vsync:vsync,position:value,mass:mass,damping:damping,stiffness:k),
    _timing=AnimationController.unbounded(vsync:vsync,value:value){
    _spring.addListener(_changed);_timing.addListener(_changed);
  }
  final SpanSourceSpring _spring;
  final AnimationController _timing;
  bool _springMode=false;
  Timer? _delay;
  double get value=>_springMode?_spring.position:_timing.value;
  void _changed()=>notifyListeners();
  void _halt(){
    final v=value;_delay?.cancel();_delay=null;
    _spring.snap(v);_timing.stop();_timing.value=v;_springMode=false;
  }
  void snap(double value){_halt();_spring.snap(value);_timing.value=value;notifyListeners();}
  void spring(double target,{int delay=0}){
    if(delay>0){_halt();_delay=Timer(Duration(milliseconds:delay),()=>spring(target));return;}
    _delay?.cancel();_delay=null;
    if(!_springMode){final v=value;_timing.stop();_spring.snap(v);_springMode=true;}
    _spring.animateTo(target);notifyListeners();
  }
  void timing(double target,int duration,{Curve curve=_out,int delay=0}){
    _halt();
    void start(){_delay=null;_timing.animateTo(target,duration:Duration(milliseconds:duration),curve:curve);}
    if(delay>0){_delay=Timer(Duration(milliseconds:delay),start);}else{start();}
  }
  @override void dispose(){_delay?.cancel();_spring.dispose();_timing.dispose();super.dispose();}
}

class _PressSurface extends StatefulWidget{
  const _PressSurface({required this.label,required this.onPressed,required this.child,
    this.selected,this.value,this.animated=true,this.pressScale=.94,this.hoverScale=1,
    this.onDown});
  final String label;
  final VoidCallback? onPressed;
  final Widget child;
  final bool? selected;
  final String? value;
  final bool animated;
  final double pressScale,hoverScale;
  final ValueChanged<Offset>? onDown;
  @override State<_PressSurface> createState()=>_PressSurfaceState();
}
class _PressSurfaceState extends State<_PressSurface> with SingleTickerProviderStateMixin{
  late final _scale=SpanSourceSpring(vsync:this,position:1,mass:.6,damping:30,stiffness:500);
  bool _held=false,_hover=false;
  bool get _reduce=>!widget.animated||MediaQuery.disableAnimationsOf(context);
  bool get _enabled=>widget.onPressed!=null;
  void _update(){final next=!_enabled?1.0:_held?widget.pressScale:_hover?widget.hoverScale:1.0;
    if(_reduce)_scale.snap(1);else _scale.animateTo(next);}
  @override void didChangeDependencies(){super.didChangeDependencies();if(_reduce)_scale.snap(1);}
  @override void didUpdateWidget(_PressSurface old){super.didUpdateWidget(old);if(!_enabled){_held=false;_update();}}
  @override void dispose(){_scale.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Align(alignment:Alignment.centerLeft,widthFactor:1,heightFactor:1,child:Semantics(
    label:widget.label,button:true,selected:widget.selected,value:widget.value,enabled:_enabled,
    onTap:widget.onPressed,excludeSemantics:true,child:FocusableActionDetector(enabled:_enabled,
      actions:{ActivateIntent:CallbackAction<ActivateIntent>(onInvoke:(_){widget.onPressed?.call();return null;})},
      child:MouseRegion(onEnter:(_){_hover=true;_update();},onExit:(_){_hover=false;_update();},
        child:Listener(behavior:HitTestBehavior.opaque,
          onPointerDown:(e){if(_enabled){_held=true;_update();widget.onDown?.call(e.position);}},
          onPointerUp:(_){_held=false;_update();},onPointerCancel:(_){_held=false;_update();},
          child:GestureDetector(behavior:HitTestBehavior.opaque,onTap:widget.onPressed,onTapCancel:(){_held=false;_update();},
            child:ConstrainedBox(constraints:const BoxConstraints(minHeight:48,minWidth:48),
              child:Center(widthFactor:1,heightFactor:1,child:AnimatedBuilder(animation:_scale,
                builder:(context,child)=>Transform.scale(scale:_scale.position,child:child),
                child:Opacity(opacity:_enabled?1:.5,child:widget.child),
              ))),
          ),
        ),
      ),
    ),
  ));
}

class _RollLabel extends StatefulWidget{
  const _RollLabel(this.text,{required this.color,this.direction=1,this.weight=FontWeight.w500,this.reduce=false,
    this.fontSize=14,this.lineHeight=20});
  final String text;
  final Color color;
  final int direction;
  final FontWeight weight;
  final bool reduce;
  final double fontSize;
  final double? lineHeight;
  @override State<_RollLabel> createState()=>_RollLabelState();
}
class _RollLabelState extends State<_RollLabel> with TickerProviderStateMixin{
  late final _in=_Scalar(this,1,k:460,damping:30,mass:.55),_outgoing=_Scalar(this,2);
  String? _old;
  @override void didUpdateWidget(_RollLabel old){
    super.didUpdateWidget(old);
    if(widget.text!=old.text){
      _old=old.text;
      if(widget.reduce){_in.snap(1);_outgoing.snap(2);}
      else{_in.snap(0);_outgoing.snap(1);_in.spring(1);_outgoing.timing(2,140);}
    }else if(widget.reduce&&!old.reduce){_in.snap(1);_outgoing.snap(2);}
  }
  @override void dispose(){_in.dispose();_outgoing.dispose();super.dispose();}
  @override Widget build(BuildContext context){
    final style=TextStyle(fontSize:widget.fontSize,height:widget.lineHeight==null?null:widget.lineHeight!/widget.fontSize,fontWeight:widget.weight,color:widget.color);
    Widget layer(String text,double p)=>Opacity(opacity:_clamp(p<=1?p:2-p),
      child:FractionalTranslation(translation:Offset(0,(1-p)*.9*widget.direction),child:Text(text,maxLines:1,style:style)));
    if(widget.reduce)return Text(widget.text,style:style,maxLines:1);
    return ExcludeSemantics(child:ClipRect(child:Stack(children:[
      Opacity(opacity:0,child:Text(widget.text,style:style,maxLines:1)),
      Positioned.fill(child:AnimatedBuilder(animation:Listenable.merge([_in,_outgoing]),builder:(context,_)=>
        Stack(children:[
          if(_old!=null)Positioned.fill(child:layer(_old!,_outgoing.value)),
          Positioned.fill(child:layer(widget.text,_in.value)),
        ]))),
    ])));
  }
}

Widget _pill(BuildContext c,{required Widget icon,Widget? label,Color? accent,bool solid=false,double height=36,bool border=true})=>
  Container(height:height,padding:EdgeInsets.symmetric(horizontal:label==null?8:12),
    decoration:BoxDecoration(borderRadius:BorderRadius.circular(height/2),
      border:border?Border.all(color:accent?.withValues(alpha:.30)??_border(c)):null,
      color:solid?accent:accent?.withValues(alpha:.10)),
    child:Row(mainAxisSize:MainAxisSize.min,mainAxisAlignment:MainAxisAlignment.center,
      children:[icon,if(label!=null)...[const SizedBox(width:6),label]]));

Path _heart()=>Path()..moveTo(19,14)..cubicTo(20.49,12.54,22,10.79,22,8.5)
  ..cubicTo(22,5.46,19.54,3,16.5,3)..cubicTo(14.74,3,13.5,3.5,12,5)
  ..cubicTo(10.5,3.5,9.26,3,7.5,3)..cubicTo(4.46,3,2,5.46,2,8.5)
  ..cubicTo(2,10.8,3.5,12.55,5,14)..lineTo(12,21)..close();
Path _ribbon()=>Path()..moveTo(7,3.5)..lineTo(17,3.5)..quadraticBezierTo(18.5,3.5,18.5,5)
  ..lineTo(18.5,20.5)..lineTo(12,16.5)..lineTo(5.5,20.5)..lineTo(5.5,5)..quadraticBezierTo(5.5,3.5,7,3.5)..close();
Path _arrow()=>Path()..moveTo(9,18)..lineTo(9,12)..lineTo(5,12)..lineTo(12,5)..lineTo(19,12)..lineTo(15,12)..lineTo(15,18)..close();
Path _checkPath()=>Path()..moveTo(5,12.5)..lineTo(9.5,17)..lineTo(19,7);
Paint _stroke(Color c,[double width=2])=>Paint()..color=c..style=PaintingStyle.stroke..strokeWidth=width..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round;
void _drawProgress(Canvas canvas,Path path,double p,Color color,[double width=2]){
  if(p<=0)return;final paint=_stroke(color,width);
  final metrics=path.computeMetrics();for(final metric in metrics){canvas.drawPath(metric.extractPath(0,metric.length*_clamp(p)),paint);}
}
void _scaleCenter(Canvas c,double scale){c.translate(12,12);c.scale(scale);c.translate(-12,-12);}
class _GlyphPainter extends CustomPainter{
  _GlyphPainter(this.draw);
  final void Function(Canvas) draw;
  @override void paint(Canvas canvas,Size size){canvas.save();canvas.scale(size.width/24,size.height/24);draw(canvas);canvas.restore();}
  @override bool shouldRepaint(_GlyphPainter old)=>true;
}
Widget _glyph(double size,void Function(Canvas) draw)=>CustomPaint(size:Size.square(size),painter:_GlyphPainter(draw));

/// Controlled heart with 18dp glyph, native source bloom, dip, sparks and count.
class SpanBeUiLikeButton extends StatefulWidget{
  const SpanBeUiLikeButton({super.key,required this.liked,required this.onLikedChange,this.count,this.animated=true,this.label='Like'});
  final bool liked,animated;final ValueChanged<bool>? onLikedChange;final int? count;final String label;
  @override State<SpanBeUiLikeButton> createState()=>_LikeState();
}
class _LikeState extends State<SpanBeUiLikeButton> with TickerProviderStateMixin{
  late final _fill=_Scalar(this,widget.liked?1:0),_dip=_Scalar(this,1),_burst=_Scalar(this,1),_ring=_Scalar(this,1);
  bool get _reduce=>!widget.animated||MediaQuery.disableAnimationsOf(context);
  void _sync(bool changed){
    if(_reduce){_fill.snap(widget.liked?1:0);_dip.snap(1);_burst.snap(1);_ring.snap(1);return;}
    if(!changed)return;
    _fill.timing(widget.liked?1:0,widget.liked?320:180);
    if(widget.liked){_dip.snap(.7);_dip.spring(1);_burst.snap(0);_burst.timing(1,420);_ring.snap(0);_ring.timing(1,400);}
  }
  @override void didChangeDependencies(){super.didChangeDependencies();_sync(false);}
  @override void didUpdateWidget(SpanBeUiLikeButton old){super.didUpdateWidget(old);_sync(old.liked!=widget.liked);}
  @override void dispose(){_fill.dispose();_dip.dispose();_burst.dispose();_ring.dispose();super.dispose();}
  @override Widget build(BuildContext c){
    final total=widget.count==null?null:widget.count!+(widget.liked?1:0);
    final ink=widget.liked?_rose:_muted(c);
    return _PressSurface(label:widget.label,selected:widget.liked,value:total?.toString(),animated:widget.animated,
      onPressed:widget.onLikedChange==null?null:()=>widget.onLikedChange!(!widget.liked),
      child:_pill(c,border:false,icon:AnimatedBuilder(animation:Listenable.merge([_fill,_dip,_burst,_ring]),builder:(context,_)=>
        _glyph(18,(canvas){
          final p=_clamp(_fill.value),b=_clamp(_burst.value);
          final ring=_clamp(_ring.value);
          if(ring>0&&ring<1)canvas.drawCircle(const Offset(12,12),12*(.3+1.6*ring),_stroke(_rose.withValues(alpha:1-ring),8/3));
          if(b<1&&b>0){for(var i=0;i<8;i++){
            final far=i.isEven,lag=far?0.0:.08,p=_clamp((b-lag)/(1-lag));
            final a=i*math.pi/4-math.pi/2,r=17*(24/18)*(far?1:.7)*p;
            final opacity=p<.25?p/.25:(1-p)/.75;
            canvas.drawCircle(const Offset(12,12)+Offset(math.cos(a),math.sin(a))*r,(far?4:3)*2/3,
              Paint()..color=_rose.withValues(alpha:_clamp(opacity)));
          }}
          canvas.save();_scaleCenter(canvas,_dip.value);
          canvas.drawPath(_heart(),_stroke(ink));
          canvas.save();_scaleCenter(canvas,p);
          canvas.drawPath(_heart(),Paint()..color=_rose.withValues(alpha:math.min(1.0,p*3)));
          canvas.restore();canvas.restore();
        })),
        label:total==null?null:_RollLabel('$total',color:ink,direction:widget.liked?1:-1,reduce:_reduce)));
  }
}

/// Controlled bookmark: an actual dropped ribbon, delayed drawn check, and lift.
class SpanBeUiBookmarkButton extends StatefulWidget{
  const SpanBeUiBookmarkButton({super.key,required this.saved,required this.onSavedChange,this.showLabel=true,this.animated=true,this.label='Save'});
  final bool saved,showLabel,animated;final String label;final ValueChanged<bool>? onSavedChange;
  @override State<SpanBeUiBookmarkButton> createState()=>_BookmarkState();
}
class _BookmarkState extends State<SpanBeUiBookmarkButton> with TickerProviderStateMixin{
  late final _lift=_Scalar(this,widget.saved?0:1,k:520,damping:26,mass:.7),_draw=_Scalar(this,widget.saved?1:0);
  bool get _reduce=>!widget.animated||MediaQuery.disableAnimationsOf(context);
  void _sync(bool changed){
    if(_reduce){_lift.snap(widget.saved?0:1);_draw.snap(widget.saved?1:0);return;}
    if(!changed)return;
    if(widget.saved){_lift.spring(0);_draw.timing(1,220,delay:160);}
    else{_lift.timing(1,200,curve:_in);_draw.timing(0,100);}
  }
  @override void didChangeDependencies(){super.didChangeDependencies();_sync(false);}
  @override void didUpdateWidget(SpanBeUiBookmarkButton old){super.didUpdateWidget(old);_sync(old.saved!=widget.saved);}
  @override void dispose(){_lift.dispose();_draw.dispose();super.dispose();}
  @override Widget build(BuildContext c){
    final ink=widget.saved?_primary:_muted(c);
    return _PressSurface(label:widget.label,selected:widget.saved,animated:widget.animated,
      onPressed:widget.onSavedChange==null?null:()=>widget.onSavedChange!(!widget.saved),
      child:_pill(c,accent:widget.saved?_primary:null,
        icon:AnimatedBuilder(animation:Listenable.merge([_lift,_draw]),builder:(context,_)=>
          ClipRect(child:_glyph(18,(canvas){
            canvas.drawPath(_ribbon(),_stroke(ink));
            canvas.save();canvas.translate(0,-24*_lift.value);
            canvas.drawPath(_ribbon(),Paint()..color=_primary);
            canvas.drawPath(_ribbon(),_stroke(_primary));
            _drawProgress(canvas,Path()..moveTo(9,9.75)..lineTo(11.1,11.85)..lineTo(15,8),_draw.value,_bg(c),2);
            canvas.restore();
          }))),
        label:widget.showLabel?_RollLabel(widget.saved?'Saved':'Save',color:ink,direction:widget.saved?1:-1,reduce:_reduce):null));
  }
}

/// Actual asynchronous caller-owned copy. Success only after the callback
/// completes; rejection is not a false confirmation. Expires after 1600ms.
class SpanBeUiCopyButton extends StatefulWidget{
  const SpanBeUiCopyButton({super.key,required this.onCopy,this.showLabel=false,this.animated=true,this.label='Copy',this.timeout=const Duration(milliseconds:1600),this.onConfirmed});
  final FutureOr<void> Function()? onCopy;
  final bool showLabel,animated;
  final String label;
  final Duration timeout;
  final VoidCallback? onConfirmed;
  @override State<SpanBeUiCopyButton> createState()=>_CopyState();
}
class _CopyState extends State<SpanBeUiCopyButton> with TickerProviderStateMixin{
  late final _swap=_Scalar(this,0),_draw=_Scalar(this,0);
  bool _copied=false,_busy=false;
  Timer? _timer;
  bool get _reduce=>!widget.animated||MediaQuery.disableAnimationsOf(context);
  void _state(bool next){
    if(!mounted)return;
    setState(()=>_copied=next);
    if(_reduce){_swap.snap(next?1:0);_draw.snap(next?1:0);}
    else{_swap.timing(next?1:0,120);_draw.timing(next?1:0,next?280:120,delay:next?60:0);}
  }
  Future<void> _copy()async{
    if(_busy||widget.onCopy==null)return;
    _busy=true;
    try{
      await widget.onCopy!();
      if(!mounted)return;
      _state(true);widget.onConfirmed?.call();
      _timer?.cancel();_timer=Timer(widget.timeout,()=>_state(false));
    }catch(_){/* Caller failure deliberately produces no copied state. */}
    finally{_busy=false;}
  }
  @override void didChangeDependencies(){super.didChangeDependencies();if(_reduce){_swap.snap(_copied?1:0);_draw.snap(_copied?1:0);}}
  @override void dispose(){_timer?.cancel();_swap.dispose();_draw.dispose();super.dispose();}
  @override Widget build(BuildContext c){
    final ink=_copied?_success:_muted(c);
    return _PressSurface(label:widget.label,value:_copied?'Copied':null,animated:widget.animated,
      onPressed:widget.onCopy==null?null:_copy,
      child:_pill(c,accent:_copied?_success:null,
        icon:AnimatedBuilder(animation:Listenable.merge([_swap,_draw]),builder:(context,_)=>
          _glyph(16,(canvas){
            final p=_clamp(_swap.value);
            canvas.save();_scaleCenter(canvas,1-.4*p);
            final color=_muted(c).withValues(alpha:1-p);
            canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(8,8,12,12),const Radius.circular(2)),_stroke(color));
            final back=Path()..moveTo(6,16)..lineTo(4,16)..quadraticBezierTo(2,16,2,14)..lineTo(2,4)..quadraticBezierTo(2,2,4,2)..lineTo(14,2)..quadraticBezierTo(16,2,16,4)..lineTo(16,6);
            canvas.drawPath(back,_stroke(color));canvas.restore();
            canvas.save();_scaleCenter(canvas,.6+.4*p);
            _drawProgress(canvas,_checkPath(),_draw.value,_success.withValues(alpha:p),2.5);canvas.restore();
          })),
        label:widget.showLabel?_RollLabel(_copied?'Copied':'Copy',color:ink,direction:_copied?1:-1,reduce:_reduce):null));
  }
}

/// Controlled vote with actual source rising fill, spring arrow exchange and
/// +1 float. The input count is votes from other people, not the total.
class SpanBeUiUpvoteButton extends StatefulWidget{
  const SpanBeUiUpvoteButton({super.key,required this.voted,required this.count,required this.onVotedChange,this.vertical=true,this.animated=true,this.label='Upvote'});
  final bool voted,vertical,animated;final int count;final ValueChanged<bool>? onVotedChange;final String label;
  @override State<SpanBeUiUpvoteButton> createState()=>_UpvoteState();
}
class _UpvoteState extends State<SpanBeUiUpvoteButton> with TickerProviderStateMixin{
  late final _fill=_Scalar(this,widget.voted?1:0),_arrowIn=_Scalar(this,1,k:460,damping:30,mass:.55),_arrowOut=_Scalar(this,2),_float=_Scalar(this,1);
  bool get _reduce=>!widget.animated||MediaQuery.disableAnimationsOf(context);
  void _sync(bool changed){
    if(_reduce){_fill.snap(widget.voted?1:0);_arrowIn.snap(1);_arrowOut.snap(2);_float.snap(1);return;}
    if(!changed)return;
    _fill.timing(widget.voted?1:0,widget.voted?340:240);
    _arrowIn.snap(0);_arrowIn.spring(1);_arrowOut.snap(1);_arrowOut.timing(2,160);
    if(widget.voted){_float.snap(0);_float.timing(1,600);}
    else{_float.snap(1);}
  }
  @override void didChangeDependencies(){super.didChangeDependencies();_sync(false);}
  @override void didUpdateWidget(SpanBeUiUpvoteButton old){super.didUpdateWidget(old);_sync(old.voted!=widget.voted);}
  @override void dispose(){_fill.dispose();_arrowIn.dispose();_arrowOut.dispose();_float.dispose();super.dispose();}
  @override Widget build(BuildContext c){
    final total=widget.count+(widget.voted?1:0),ink=widget.voted?Colors.white:_fg(c),direction=widget.voted?1:-1;
    return _PressSurface(label:widget.label,selected:widget.voted,value:'$total',animated:widget.animated,
      onPressed:widget.onVotedChange==null?null:()=>widget.onVotedChange!(!widget.voted),
      child:AnimatedBuilder(animation:Listenable.merge([_fill,_arrowIn,_arrowOut,_float]),builder:(context,_){
        final arrow=ClipRect(child:_glyph(18,(canvas){
          void layer(double p,Color col,bool fill){
            canvas.save();canvas.translate(0,(1-p)*24*1.1*direction);
            if(fill){canvas.drawPath(_arrow(),Paint()..color=col.withValues(alpha:_clamp(p<=1?p:2-p)));}else{canvas.drawPath(_arrow(),_stroke(col.withValues(alpha:_clamp(p<=1?p:2-p))));}
            canvas.restore();
          }
          layer(_arrowOut.value,widget.voted?_fg(c):Colors.white,!widget.voted);
          layer(_arrowIn.value,ink,widget.voted);
        }));
        final label=_RollLabel('$total',color:ink,direction:direction,weight:FontWeight.w600,reduce:_reduce);
        final radius=widget.vertical?16.0:18.0;
        return Stack(clipBehavior:Clip.none,alignment:Alignment.center,children:[
          ClipRRect(borderRadius:BorderRadius.circular(radius),child:Container(
            constraints:const BoxConstraints(minWidth:48),
            decoration:BoxDecoration(border:Border.all(color:widget.voted?_primary:_border(c)),borderRadius:BorderRadius.circular(radius)),
            child:Stack(alignment:Alignment.bottomCenter,children:[
              Positioned.fill(child:FractionallySizedBox(alignment:Alignment.bottomCenter,heightFactor:_clamp(_fill.value),child:const ColoredBox(color:_primary))),
              Padding(padding:widget.vertical?const EdgeInsets.symmetric(horizontal:10,vertical:8):const EdgeInsets.fromLTRB(10,8,14,8),
                child:widget.vertical?Column(mainAxisSize:MainAxisSize.min,children:[arrow,const SizedBox(height:2),label]):
                  Row(mainAxisSize:MainAxisSize.min,children:[arrow,const SizedBox(width:6),label])),
            ]),
          )),
          if(_float.value<1)Positioned(top:-12,left:0,right:0,child:IgnorePointer(child:Transform.translate(
            offset:Offset(0,4-22*_float.value),child:Opacity(opacity:1-_clamp(_float.value),child:const Text('+1',textAlign:TextAlign.center,style:TextStyle(color:_primary,fontSize:12,fontWeight:FontWeight.w600)))))),
        ]);
      }));
  }
}

double _keyframe(double p,List<double> times,List<double> values){
  p=_clamp(p);
  for(var i=1;i<times.length;i++){
    if(p<=times[i]){
      final f=(p-times[i-1])/(times[i]-times[i-1]);return values[i-1]+(values[i]-values[i-1])*f;
    }
  }
  return values.last;
}
double _beat(double p,Curve curve){
  p=_clamp(p);return p<=.5?curve.transform(p*2):1-curve.transform((p-.5)*2);
}
void _pivot(Canvas c,Offset origin,{double scale=1,double radians=0}){
  c.translate(origin.dx,origin.dy);c.rotate(radians);c.scale(scale);c.translate(-origin.dx,-origin.dy);
}

/// Controlled lock with a physically independent hinged shackle/body/keyhole.
class SpanBeUiLockToggle extends StatefulWidget{
  const SpanBeUiLockToggle({super.key,required this.locked,required this.onLockedChange,this.showLabel=true,this.animated=true,this.label='Lock'});
  final bool locked,showLabel,animated;final ValueChanged<bool>? onLockedChange;final String label;
  @override State<SpanBeUiLockToggle> createState()=>_LockState();
}
class _LockState extends State<SpanBeUiLockToggle> with TickerProviderStateMixin{
  late final _run=_Scalar(this,1),_fill=_Scalar(this,widget.locked?1:0),_twist=_Scalar(this,1);
  bool get _reduce=>!widget.animated||MediaQuery.disableAnimationsOf(context);
  void _sync(bool changed){
    if(_reduce){_run.snap(1);_fill.snap(widget.locked?1:0);_twist.snap(1);return;}
    if(!changed)return;
    _run.snap(0);_run.timing(1,widget.locked?500:460);
    _fill.timing(widget.locked?1:0,200,delay:widget.locked?300:0);
    _twist.snap(0);_twist.timing(1,340,curve:Curves.linear,delay:widget.locked?340:0);
  }
  @override void didChangeDependencies(){super.didChangeDependencies();_sync(false);}
  @override void didUpdateWidget(SpanBeUiLockToggle old){super.didUpdateWidget(old);_sync(old.locked!=widget.locked);}
  @override void dispose(){_run.dispose();_fill.dispose();_twist.dispose();super.dispose();}
  @override Widget build(BuildContext c){
    final ink=widget.locked?_primary:_muted(c),closing=widget.locked;
    return _PressSurface(label:widget.label,selected:closing,animated:widget.animated,pressScale:.95,
      onPressed:widget.onLockedChange==null?null:()=>widget.onLockedChange!(!closing),
      child:_pill(c,accent:closing?_primary:null,icon:AnimatedBuilder(animation:Listenable.merge([_run,_fill,_twist]),builder:(context,_)=>
        _glyph(18,(canvas){
          final p=_run.value,fill=_clamp(_fill.value);
          final times=closing?[0.0,.42,.7,1.0]:[0.0,.14,.42,1.0];
          final y=_keyframe(p,times,closing?[-3.5,-3.5,1,0]:[0,.75,-3.5,-3.5]);
          final angle=_keyframe(p,times,closing?[-34,0,0,0]:[0,0,0,-34])*math.pi/180;
          canvas.save();canvas.translate(0,y);_pivot(canvas,const Offset(16,11),radians:angle);
          final shackle=Path()..moveTo(8,11)..lineTo(8,7)..arcToPoint(const Offset(16,7),radius:const Radius.circular(4),clockwise:true)..lineTo(16,11);
          canvas.drawPath(shackle,_stroke(ink));canvas.restore();
          canvas.save();if(closing)canvas.translate(0,_keyframe(p,[0,.62,.78,1],[0,0,.75,0]));
          final body=RRect.fromRectAndRadius(const Rect.fromLTWH(4.5,11,15,10),const Radius.circular(2));
          canvas.drawRRect(body,Paint()..color=ink.withValues(alpha:fill));canvas.drawRRect(body,_stroke(ink));
          final twist=(closing?1:-1)*math.pi/2*_beat(_twist.value,_inOut);
          _pivot(canvas,const Offset(12,15.25),radians:twist);
          final color=Color.lerp(ink,_bg(c),fill)!;
          canvas.drawCircle(const Offset(12,15.25),1.5,Paint()..color=color);
          canvas.drawLine(const Offset(12,15.25),const Offset(12,17.75),_stroke(color,1.6));
          canvas.restore();
        })),
        label:widget.showLabel?_RollLabel(closing?'Locked':'Unlocked',color:ink,direction:closing?-1:1,reduce:_reduce):null));
  }
}

/// Controlled mute. Sound waves fold and return at different times; the slash
/// draws through the speaker with a real cutout, recoil and returning pulse.
class SpanBeUiMuteToggle extends StatefulWidget{
  const SpanBeUiMuteToggle({super.key,required this.muted,required this.onMutedChange,this.animated=true,this.label='Mute'});
  final bool muted,animated;final ValueChanged<bool>? onMutedChange;final String label;
  @override State<SpanBeUiMuteToggle> createState()=>_MuteState();
}
class _MuteState extends State<SpanBeUiMuteToggle> with TickerProviderStateMixin{
  late final _inner=_Scalar(this,widget.muted?0:1),_outer=_Scalar(this,widget.muted?0:1),
    _slash=_Scalar(this,widget.muted?1:0),_recoil=_Scalar(this,1),_pump=_Scalar(this,1),_ripple=_Scalar(this,1);
  bool get _reduce=>!widget.animated||MediaQuery.disableAnimationsOf(context);
  void _sync(bool changed){
    if(_reduce){_inner.snap(widget.muted?0:1);_outer.snap(widget.muted?0:1);_slash.snap(widget.muted?1:0);_recoil.snap(1);_pump.snap(1);_ripple.snap(1);return;}
    if(!changed)return;
    if(widget.muted){
      _outer.timing(0,160,curve:_in);_inner.timing(0,160,curve:_in,delay:70);
      _slash.timing(1,220,delay:120);_recoil.snap(0);_recoil.timing(1,300,curve:Curves.linear);
      _pump.snap(1);_ripple.snap(1);
    }else{
      _slash.timing(0,160,curve:_in);_inner.spring(1,delay:120);_outer.spring(1,delay:190);
      _recoil.snap(1);_pump.snap(0);_pump.timing(1,340,curve:Curves.linear,delay:120);
      _ripple.snap(0);_ripple.timing(1,600,delay:200);
    }
  }
  @override void didChangeDependencies(){super.didChangeDependencies();_sync(false);}
  @override void didUpdateWidget(SpanBeUiMuteToggle old){super.didUpdateWidget(old);_sync(old.muted!=widget.muted);}
  @override void dispose(){_inner.dispose();_outer.dispose();_slash.dispose();_recoil.dispose();_pump.dispose();_ripple.dispose();super.dispose();}
  @override Widget build(BuildContext c){
    final ink=widget.muted?_muted(c):_fg(c);
    return _PressSurface(label:widget.label,selected:widget.muted,animated:widget.animated,pressScale:.92,
      onPressed:widget.onMutedChange==null?null:()=>widget.onMutedChange!(!widget.muted),
      child:Container(width:44,height:44,decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:_border(c))),
        alignment:Alignment.center,child:AnimatedBuilder(animation:Listenable.merge([_inner,_outer,_slash,_recoil,_pump,_ripple]),builder:(context,_)=>
          _glyph(20,(canvas){
            final speaker=Path()..moveTo(11,5)..lineTo(6,9)..lineTo(3,9)..lineTo(3,15)..lineTo(6,15)..lineTo(11,19)..close();
            final inner=Path()..moveTo(15.5,8.5)..arcToPoint(const Offset(15.5,15.5),radius:const Radius.circular(5),clockwise:true);
            final outer=Path()..moveTo(18.5,5.5)..arcToPoint(const Offset(18.5,18.5),radius:const Radius.circular(9.5),clockwise:true);
            canvas.save();canvas.translate(-1.5*_beat(_recoil.value,_out),0);
            _pivot(canvas,const Offset(11,12),scale:1+.14*_beat(_pump.value,_out));
            canvas.drawPath(speaker,_stroke(ink));canvas.restore();
            void wave(Path path,double x,double p){
              canvas.save();_pivot(canvas,Offset(x,12),scale:.3+.7*p);
              canvas.drawPath(path,_stroke(ink.withValues(alpha:_clamp(p))));canvas.restore();
            }
            wave(inner,15.5,_inner.value);wave(outer,18.5,_outer.value);
            final ripple=_clamp(_ripple.value);
            if(ripple>0&&ripple<1){canvas.save();canvas.translate(4*ripple,0);_pivot(canvas,const Offset(18.5,12),scale:1+.18*ripple);
              canvas.drawPath(outer,_stroke(ink.withValues(alpha:1-ripple)));canvas.restore();}
            final slash=Path()..moveTo(3,3)..lineTo(21,21);
            _drawProgress(canvas,slash,_slash.value,_bg(c),5.5);_drawProgress(canvas,slash,_slash.value,ink,2);
          })),
      ));
  }
}

/// Controlled unread count. External arrivals ring the bell and animate its
/// badge; pressing the bell clears actual count, precisely as the MIT source.
class SpanBeUiNotificationBell extends StatefulWidget{
  const SpanBeUiNotificationBell({super.key,required this.count,required this.onCountChange,this.max=9,this.animated=true,this.label='Notifications'});
  final int count,max;final ValueChanged<int>? onCountChange;final bool animated;final String label;
  @override State<SpanBeUiNotificationBell> createState()=>_BellState();
}
class _BellState extends State<SpanBeUiNotificationBell> with TickerProviderStateMixin{
  late final _ring=_Scalar(this,1),_wave=_Scalar(this,1),_nod=_Scalar(this,1),
    _badge=_Scalar(this,widget.count>0?1:0),_bump=_Scalar(this,1);
  late int _last=widget.count;
  bool get _reduce=>!widget.animated||MediaQuery.disableAnimationsOf(context);
  void _sync(int previous){
    if(widget.count>0)_last=widget.count;
    if(_reduce){_ring.snap(1);_wave.snap(1);_nod.snap(1);_badge.snap(widget.count>0?1:0);_bump.snap(1);return;}
    if(widget.count>previous){
      _ring.snap(0);_ring.timing(1,800);_wave.snap(0);_wave.timing(1,600);
      if(previous>0){_bump.snap(0);_bump.timing(1,320,curve:Curves.linear);}
    }else if(widget.count==0&&previous>0){_nod.snap(0);_nod.timing(1,400);}
    if(widget.count>0&&previous==0)_badge.spring(1);
    if(widget.count==0&&previous>0)_badge.timing(0,180,curve:_in);
  }
  @override void didChangeDependencies(){super.didChangeDependencies();if(_reduce)_sync(widget.count);}
  @override void didUpdateWidget(SpanBeUiNotificationBell old){super.didUpdateWidget(old);_sync(old.count);}
  @override void dispose(){_ring.dispose();_wave.dispose();_nod.dispose();_badge.dispose();_bump.dispose();super.dispose();}
  @override Widget build(BuildContext c){
    final ink=_fg(c),shown=_last>widget.max?'${widget.max}+':'$_last';
    return _PressSurface(label:widget.count>0?'${widget.count} unread notifications':widget.label,animated:widget.animated,pressScale:.92,
      onPressed:widget.onCountChange==null?null:(){if(widget.count>0)widget.onCountChange!(0);},
      child:AnimatedBuilder(animation:Listenable.merge([_ring,_wave,_nod,_badge,_bump]),builder:(context,_){
        final b=_badge.value;
        return Stack(clipBehavior:Clip.none,children:[
          Container(width:44,height:44,alignment:Alignment.center,
            decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:_border(c))),
            child:_glyph(22,(canvas){
              final w=_clamp(_wave.value);
              final opacity=_keyframe(w,[0,.35,1],[0,.8,0]);
              if(opacity>0){
                canvas.save();canvas.translate(-3*w,0);
                canvas.drawPath(Path()..moveTo(3.5,3.5)..arcToPoint(const Offset(1.5,9),radius:const Radius.circular(9),clockwise:false),_stroke(ink.withValues(alpha:opacity)));canvas.restore();
                canvas.save();canvas.translate(3*w,0);
                canvas.drawPath(Path()..moveTo(20.5,3.5)..arcToPoint(const Offset(22.5,9),radius:const Radius.circular(9),clockwise:true),_stroke(ink.withValues(alpha:opacity)));canvas.restore();
              }
              final angle=(_keyframe(_ring.value,[0,1/6,2/6,3/6,4/6,5/6,1],[0,18,-14,10,-6,3,0])+
                  _keyframe(_nod.value,[0,1/3,2/3,1],[0,-7,3,0]))*math.pi/180;
              _pivot(canvas,const Offset(12,0),radians:angle);
              final bell=Path()..moveTo(6,8)..arcToPoint(const Offset(18,8),radius:const Radius.circular(6),clockwise:true)
                ..cubicTo(18,15,21,17,21,17)..lineTo(3,17)..cubicTo(3,17,6,15,6,8);
              canvas.drawPath(bell,_stroke(ink));
              canvas.translate(_keyframe(_ring.value,[0,.2,.4,.6,.8,1],[0,-2.5,2.2,-1.4,.8,0]),0);
              canvas.drawPath(Path()..moveTo(10.3,21)..quadraticBezierTo(12,23,13.7,21),_stroke(ink));
            })),
          if(b>0)Positioned(top:-3,right:-3,child:IgnorePointer(child:Opacity(opacity:_clamp(b*2),child:Transform.translate(
            offset:Offset((1-b)*-6,(1-b)*6),child:Transform.scale(alignment:Alignment.bottomLeft,
              scale:math.max(0.0,b*(1+.25*_beat(_bump.value,_out))),
              child:Container(key:const ValueKey('beui-notification-badge'),height:20,constraints:const BoxConstraints(minWidth:20),padding:const EdgeInsets.symmetric(horizontal:5),
                alignment:Alignment.center,decoration:BoxDecoration(color:Theme.of(c).brightness==Brightness.dark?const Color(0xfff87171):const Color(0xffdc2626),borderRadius:BorderRadius.circular(10),border:Border.all(color:_bg(c),width:2)),
                child:_RollLabel(shown,color:Colors.white,fontSize:11,lineHeight:null,weight:FontWeight.w600,reduce:_reduce)),
            ))))),
        ]);
      }));
  }
}

/// Controlled follow pill: actual measured label widths, 700ms loading face,
/// 480ms drawn confirmation, then spring-open to Following. Not a network call.
class SpanBeUiFollowButton extends StatefulWidget{
  const SpanBeUiFollowButton({super.key,required this.following,required this.onFollowingChange,this.animated=true,this.label='Follow'});
  final bool following,animated;final ValueChanged<bool>? onFollowingChange;final String label;
  @override State<SpanBeUiFollowButton> createState()=>_FollowState();
}
class _FollowState extends State<SpanBeUiFollowButton> with TickerProviderStateMixin{
  late final _width=_Scalar(this,92,k:360,damping:32,mass:.6),_labelOpacity=_Scalar(this,1),
    _plus=_Scalar(this,widget.following?0:1),_spin=_Scalar(this,0),_check=_Scalar(this,widget.following?1:0),_draw=_Scalar(this,1);
  late final _rotation=AnimationController(vsync:this,duration:const Duration(milliseconds:900));
  Timer? _checkTimer,_openTimer;
  int _phase=0;bool _initialized=false;
  bool get _circle=>_phase!=0;
  bool get _reduce=>!widget.animated||MediaQuery.disableAnimationsOf(context);
  static const _style=TextStyle(fontSize:14,height:20/14,fontWeight:FontWeight.w600);
  double _target(){
    if(_circle)return 36;
    final painter=TextPainter(text:TextSpan(text:widget.following?'Following':'Follow',style:_style),
      textDirection:Directionality.of(context),textScaler:MediaQuery.textScalerOf(context),maxLines:1)..layout();
    final width=10+16+6+painter.width+14;painter.dispose();return width;
  }
  void _layout(){
    if(_reduce){_width.snap(_target());_labelOpacity.snap(_circle?0:1);}
    else{_width.spring(_target());_labelOpacity.timing(_circle?0:1,_circle?120:160,delay:_circle?0:80);}
  }
  void _faces(){
    final plus=_phase==0&&!widget.following,spin=_phase==1,check=_phase==2||(_phase==0&&widget.following);
    if(_reduce){_plus.snap(plus?1:0);_spin.snap(spin?1:0);_check.snap(check?1:0);_draw.snap(1);_rotation.stop();return;}
    _plus.timing(plus?1:0,plus?160:120);_spin.timing(spin?1:0,spin?160:120);_check.timing(check?1:0,check?160:120);
    if(spin){_rotation.repeat();}
    else{_rotation.stop();}
    if(_phase==2){_draw.snap(0);_draw.timing(1,260,delay:40);}
  }
  void _clear(){_checkTimer?.cancel();_openTimer?.cancel();_checkTimer=null;_openTimer=null;}
  void _change(){
    _clear();
    if(!_reduce&&widget.following){
      _phase=1;_layout();_faces();
      _checkTimer=Timer(const Duration(milliseconds:700),(){if(mounted&&widget.following){setState(()=>_phase=2);_faces();}});
      _openTimer=Timer(const Duration(milliseconds:1180),(){if(mounted&&widget.following){setState(()=>_phase=0);_layout();_faces();}});
    }else{_phase=0;_layout();_faces();}
  }
  @override void didChangeDependencies(){
    super.didChangeDependencies();
    if(!_initialized){_width.snap(_target());_initialized=true;}
    else if(_reduce){_clear();_phase=0;_layout();_faces();}
    else{_layout();}
  }
  @override void didUpdateWidget(SpanBeUiFollowButton old){super.didUpdateWidget(old);if(widget.following!=old.following||widget.animated!=old.animated)_change();}
  @override void dispose(){_clear();_rotation.dispose();_width.dispose();_labelOpacity.dispose();_plus.dispose();_spin.dispose();_check.dispose();_draw.dispose();super.dispose();}
  @override Widget build(BuildContext c){
    final solid=!widget.following||_circle,ink=solid?Colors.white:_fg(c);
    return _PressSurface(label:widget.label,selected:widget.following,value:_phase==1?'Loading':_phase==2?'Confirmed':null,animated:widget.animated,
      onPressed:widget.onFollowingChange==null?null:()=>widget.onFollowingChange!(!widget.following),
      child:AnimatedBuilder(animation:Listenable.merge([_width,_labelOpacity,_plus,_spin,_check,_draw,_rotation]),builder:(context,_)=>
        ClipRRect(borderRadius:BorderRadius.circular(18),child:Container(height:36,width:math.max(36.0,_width.value),
          decoration:BoxDecoration(color:solid?_primary:Colors.transparent,borderRadius:BorderRadius.circular(18),
            border:solid?null:Border.all(color:_border(c))),
          child:Stack(children:[
            Positioned(left:10,top:10,child:_glyph(16,(canvas){
              void face(double p,void Function(Color) draw){if(p<=0)return;canvas.save();_scaleCenter(canvas,.6+.4*p);draw(ink.withValues(alpha:_clamp(p)));canvas.restore();}
              face(_plus.value,(col){canvas.drawLine(const Offset(12,5),const Offset(12,19),_stroke(col,2.5));canvas.drawLine(const Offset(5,12),const Offset(19,12),_stroke(col,2.5));});
              face(_spin.value,(col){canvas.drawArc(const Rect.fromLTWH(4,4,16,16),_rotation.value*2*math.pi,math.pi*1.45,false,_stroke(col,2.5));});
              face(_check.value,(col)=>_drawProgress(canvas,_checkPath(),_draw.value,col,2.5));
            })),
            Positioned(top:8,left:32,right:0,child:Opacity(opacity:_clamp(_labelOpacity.value),
              child:_RollLabel(widget.following&&!_circle?'Following':'Follow',color:ink,weight:FontWeight.w600,
                direction:widget.following?1:-1,reduce:_reduce))),
          ]),
        ))));
  }
}

enum SpanBeUiButtonVariant{primary,secondary,ghost,outline}
enum SpanBeUiButtonSize{small,medium,large,icon}
class _RippleFrame{
  _RippleFrame(this.position,this.radius,this.animation);
  final Offset position;final double radius;final AnimationController animation;
}

/// beUI native button surface: actual source size variants, 0.93 press spring,
/// desktop hover1.02 and optional genuine pointer-origin 1600ms ripple.
class SpanBeUiButton extends StatefulWidget{
  const SpanBeUiButton({super.key,required this.label,required this.onPressed,this.icon,
    this.variant=SpanBeUiButtonVariant.primary,this.size=SpanBeUiButtonSize.medium,this.animated=true,this.ripple=false,this.pressScale=.93});
  final String label;final VoidCallback? onPressed;final IconData? icon;
  final SpanBeUiButtonVariant variant;final SpanBeUiButtonSize size;final bool animated,ripple;final double pressScale;
  @override State<SpanBeUiButton> createState()=>_ButtonState();
}
class _ButtonState extends State<SpanBeUiButton> with TickerProviderStateMixin{
  final _surface=GlobalKey();final _ripples=<_RippleFrame>[];
  bool get _reduce=>!widget.animated||MediaQuery.disableAnimationsOf(context);
  void _down(Offset global){
    if(!widget.ripple||_reduce)return;
    final box=_surface.currentContext?.findRenderObject();
    if(box is! RenderBox||!box.hasSize)return;
    final position=box.globalToLocal(global),size=box.size;
    final radius=[Offset.zero,Offset(size.width,0),Offset(0,size.height),Offset(size.width,size.height)].map((p)=>(p-position).distance).reduce(math.max);
    final a=AnimationController(vsync:this,duration:const Duration(milliseconds:1600));
    final record=_RippleFrame(position,radius,a);
    a.addStatusListener((status){
      if(status==AnimationStatus.completed&&mounted){setState(()=>_ripples.remove(record));a.dispose();}
    });
    setState(()=>_ripples.add(record));a.forward();
  }
  @override void dispose(){for(final r in _ripples){r.animation.dispose();}super.dispose();}
  @override Widget build(BuildContext c){
    final (height,padding,font,icon,gap)=switch(widget.size){
      SpanBeUiButtonSize.small=>(32.0,12.0,12.0,14.0,6.0),
      SpanBeUiButtonSize.medium=>(40.0,20.0,14.0,16.0,8.0),
      SpanBeUiButtonSize.large=>(48.0,24.0,16.0,18.0,8.0),
      SpanBeUiButtonSize.icon=>(32.0,0.0,14.0,16.0,0.0)};
    final primary=widget.variant==SpanBeUiButtonVariant.primary,ghost=widget.variant==SpanBeUiButtonVariant.ghost;
    final ink=primary?Colors.white:ghost?_muted(c):_fg(c);
    final radius=widget.size==SpanBeUiButtonSize.icon?8.0:height/2;
    final surface=primary?_primary:widget.variant==SpanBeUiButtonVariant.secondary?(Theme.of(c).brightness==Brightness.dark?const Color(0xff1c1c1c):const Color(0xfff5f5f5)):Colors.transparent;
    return _PressSurface(label:widget.label,onPressed:widget.onPressed,animated:widget.animated,pressScale:widget.pressScale,hoverScale:1.02,onDown:_down,
      child:ClipRRect(borderRadius:BorderRadius.circular(radius),child:Container(key:_surface,
        constraints:BoxConstraints(minHeight:height,minWidth:widget.size==SpanBeUiButtonSize.icon?32:0),
        decoration:BoxDecoration(color:surface,borderRadius:BorderRadius.circular(radius),border:ghost?null:Border.all(color:primary?_primary:_border(c))),
        child:Stack(alignment:Alignment.center,children:[
          Padding(padding:EdgeInsets.symmetric(horizontal:padding,vertical:widget.size==SpanBeUiButtonSize.small?4:8),
            child:Row(mainAxisSize:MainAxisSize.min,children:[
              if(widget.icon!=null)...[Icon(widget.icon,size:icon,color:ink),if(widget.size!=SpanBeUiButtonSize.icon)SizedBox(width:gap)],
              if(widget.size!=SpanBeUiButtonSize.icon||widget.icon==null)Text(widget.label,style:TextStyle(color:ink,fontSize:font,fontWeight:FontWeight.w500)),
            ])),
          for(final ripple in _ripples)Positioned.fill(child:IgnorePointer(child:AnimatedBuilder(animation:ripple.animation,
            builder:(context,_)=>CustomPaint(painter:_RipplePainter(ripple,ink))))),
        ]),
      )));
  }
}
class _RipplePainter extends CustomPainter{
  const _RipplePainter(this.frame,this.color);final _RippleFrame frame;final Color color;
  @override void paint(Canvas canvas,Size size){final p=_out.transform(frame.animation.value);
    canvas.drawCircle(frame.position,frame.radius*(.05+.95*p),Paint()..color=color.withValues(alpha:.3*(1-p)));}
  @override bool shouldRepaint(_RipplePainter old)=>true;
}
