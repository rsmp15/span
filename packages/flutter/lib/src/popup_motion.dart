// Source-derived native popup timing from Apache-2.0 HeroUI Native
// 13a45304e1996711ab0dc15f700d24d2027a5b6a; see package NOTICE.
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'source_motion.dart';

const _outEase=Cubic(0,0,.58,1);
const _inEase=Cubic(.42,0,1,1);

class _SpanPopupRoute<T> extends RawDialogRoute<T>{
  _SpanPopupRoute({required RoutePageBuilder pageBuilder,required bool barrierDismissible,
    required String barrierLabel,required Color barrierColor,required bool reduce})
      :_reverse=reduce?Duration.zero:const Duration(milliseconds:150),
      super(pageBuilder:pageBuilder,barrierDismissible:barrierDismissible,
        barrierLabel:barrierLabel,barrierColor:barrierColor,
        transitionDuration:reduce?Duration.zero:const Duration(milliseconds:200),
        transitionBuilder:(context,animation,secondary,child)=>child);
  final Duration _reverse;
  @override Duration get reverseTransitionDuration=>_reverse;
}

Future<T?> showSpanPopupRoute<T>(BuildContext context,{
  required RoutePageBuilder pageBuilder,bool dismissible=true,Color barrierColor=Colors.transparent,
  String? barrierLabel,
})=>Navigator.of(context,rootNavigator:true).push<T>(_SpanPopupRoute<T>(
  pageBuilder:pageBuilder,barrierDismissible:dismissible,
  barrierLabel:barrierLabel??MaterialLocalizations.of(context).modalBarrierDismissLabel,
  barrierColor:barrierColor,reduce:MediaQuery.disableAnimationsOf(context),
));

double _opacity(Animation<double> animation,{required bool dialog}){
  final p=animation.value.clamp(0.0,1.0).toDouble();
  if(animation.status==AnimationStatus.reverse)return 1-(dialog?_inEase:_outEase).transform(1-p);
  return _outEase.transform(p);
}

/// Exact route enter/exit durations and signed travel. Native content alone
/// transforms; the backdrop/route/anchor do not scale artificially.
class SpanPopupMotion extends StatelessWidget{
  const SpanPopupMotion({super.key,required this.animation,required this.child,this.towardTrigger=Offset.zero,
    this.dialog=false});
  final Animation<double> animation;
  final Widget child;
  final Offset towardTrigger;
  final bool dialog;
  @override
  Widget build(BuildContext context)=>AnimatedBuilder(animation:animation,builder:(context,child){
    final opacity=_opacity(animation,dialog:dialog);
    final reverse=animation.status==AnimationStatus.reverse;
    final scale=dialog ? .96+.04*opacity:reverse?1.0:.97+.03*opacity;
    return Opacity(opacity:opacity,child:Transform.translate(
      key:const ValueKey('span-popup-translation'),offset:towardTrigger*(1-opacity),
      child:Transform.scale(key:const ValueKey('span-popup-scale'),scale:scale,child:child),
    ));
  },child:child);
}

/// Actual centered route with interactive downward-dismiss source threshold.
/// Native scrollables still participate in Flutter's gesture arena.
class SpanDialogMotion extends StatefulWidget{
  const SpanDialogMotion({super.key,required this.animation,required this.child,
    this.dismissible=true,this.swipeable=true,this.blur=false});
  final Animation<double> animation;
  final Widget child;
  final bool dismissible,swipeable,blur;
  @override State<SpanDialogMotion> createState()=>_SpanDialogMotionState();
}
class _SpanDialogMotionState extends State<SpanDialogMotion> with SingleTickerProviderStateMixin{
  final _contentKey=GlobalKey();
  late final _progress=SpanSourceSpring(vsync:this,position:1,mass:4,damping:120,stiffness:900);
  double _screen=1,_top=1,_drag=0;
  bool _closing=false;
  bool get _interactive=>widget.dismissible&&widget.swipeable&&!MediaQuery.disableAnimationsOf(context)&&!_closing;
  void _measure(){
    if(!mounted)return;
    final box=_contentKey.currentContext?.findRenderObject();
    if(box is RenderBox&&box.hasSize){
      _top=box.localToGlobal(Offset.zero).dy.clamp(1.0,MediaQuery.sizeOf(context).height-1).toDouble();
      _screen=MediaQuery.sizeOf(context).height;
    }
  }
  void _start(DragStartDetails event){_measure();_drag=0;_progress.snap(1);}
  void _update(DragUpdateDetails event){
    _drag+=event.delta.dy;
    final target=_drag>=0?1+_drag/math.max(1.0,_screen-_top):1+_drag/math.max(1.0,_top);
    _progress.snap(target.clamp(0.0,2.0).toDouble());
  }
  Future<void> _end(DragEndDetails event)async{
    if(_progress.position>1.1){
      _closing=true;FocusScope.of(context).unfocus();
      _progress.animateTo(2);
      await Future<void>.delayed(const Duration(milliseconds:300));
      if(mounted&&ModalRoute.of(context)?.isCurrent==true)Navigator.of(context).pop();
    }else{_progress.animateTo(1);}
  }
  @override void dispose(){_progress.dispose();super.dispose();}
  @override
  Widget build(BuildContext context)=>AnimatedBuilder(
    animation:Listenable.merge([widget.animation,_progress]),builder:(context,child){
      final safe=MediaQuery.paddingOf(context);
      final keyboard=MediaQuery.viewInsetsOf(context).bottom;
      // The pinned Dialog.Portal centers the panel in the full root, not an
      // asymmetrically inset safe region. Symmetric safety padding preserves
      // that center while keeping tall/wide content away from system UI.
      final horizontal=math.max(safe.left,safe.right);
      final vertical=math.max(safe.top,safe.bottom);
      final p=_progress.position.clamp(0.0,2.0).toDouble(),amount=_opacity(widget.animation,dialog:true);
      final dragOpacity=p<=1?p:2-p;
      final dragScale=1-.05*math.max(0.0,p-1);
      final y=p>=1?(p-1)*math.max(1.0,_screen-_top):
        -50*((1-p)*_top/math.max(1.0,_screen)).clamp(0.0,1.0);
      return Stack(children:[
        Positioned.fill(child:GestureDetector(behavior:HitTestBehavior.opaque,
          onTap:widget.dismissible?()=>Navigator.of(context).pop():null,
          child:Opacity(opacity:amount*dragOpacity,child:widget.blur?
            BackdropFilter(filter:ui.ImageFilter.blur(sigmaX:8,sigmaY:8),child:ColoredBox(color:Colors.black.withValues(alpha:.1))):
            ColoredBox(color:Colors.black.withValues(alpha:.2))),
        )),
        Padding(padding:EdgeInsets.only(bottom:keyboard),child:Padding(
          padding:EdgeInsets.symmetric(horizontal:horizontal,vertical:vertical),
          child:Center(child:Transform.translate(offset:Offset(0,y.toDouble()),
          child:Transform.scale(scale:dragScale,child:SpanPopupMotion(animation:widget.animation,dialog:true,
            child:GestureDetector(
              key:_contentKey,behavior:HitTestBehavior.translucent,
              onVerticalDragStart:_interactive?_start:null,
              onVerticalDragUpdate:_interactive?_update:null,
              onVerticalDragEnd:_interactive?_end:null,
              onVerticalDragCancel:_interactive?()=>_progress.animateTo(1):null,
              child:child,
            ),
          )),
        )))),
      ]);
    },child:widget.child,
  );
}

/// Native menu action press feedback (submenu trigger can opt out of scale).
class SpanMenuPress extends StatefulWidget{
  const SpanMenuPress({super.key,required this.child,required this.onTap,required this.pressColor,this.scale=true});
  final Widget child;final VoidCallback? onTap;final Color pressColor;final bool scale;
  @override State<SpanMenuPress> createState()=>_SpanMenuPressState();
}
class _SpanMenuPressState extends State<SpanMenuPress>{
  bool down=false;
  @override Widget build(BuildContext context){
    final reduce=MediaQuery.disableAnimationsOf(context);
    final duration=reduce?Duration.zero:const Duration(milliseconds:150);
    return Listener(
      onPointerDown:widget.onTap==null?null:(_)=>setState(()=>down=true),
      onPointerUp:(_)=>setState(()=>down=false),onPointerCancel:(_)=>setState(()=>down=false),
      child:AnimatedScale(
        scale:down&&!reduce&&widget.scale ? .98 : 1,
        duration:duration,curve:Curves.easeInOutQuad,
        child:AnimatedContainer(duration:duration,curve:Curves.easeInOutQuad,
          decoration:BoxDecoration(color:down?widget.pressColor:widget.pressColor.withValues(alpha:0),borderRadius:BorderRadius.circular(16)),
          child:InkWell(onTap:widget.onTap,onTapCancel:()=>setState(()=>down=false),
            borderRadius:BorderRadius.circular(16),splashFactory:NoSplash.splashFactory,highlightColor:Colors.transparent,
            child:widget.child),
        ),
      ),
    );
  }
}
