// beUI Native behavioral adaptation; MIT Copyright (c) 2026 beUI and Saurabh.
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum SpanMotionLoaderVariant {
 spinner,dots,bars,dotMatrix,dither,ascii,asciiLine,asciiBraille,asciiBlocks,
 asciiBounce,morph,comet,scramble,metaballs,newton,helix,percent
}

/// Seventeen loader variants corresponding to the pinned public beUI source.
/// Uses Flutter's ticker and native CustomPainter, with a calm reduced-motion pulse.
class SpanMotionLoaderEffect extends StatefulWidget {
 const SpanMotionLoaderEffect({super.key,this.variant=SpanMotionLoaderVariant.spinner,this.size=32,this.secondsPerCycle=1,this.label='Loading',this.color,this.active=true,this.disableAnimation=false});
 final SpanMotionLoaderVariant variant;final double size,secondsPerCycle;final String label;final Color? color;final bool active,disableAnimation;
 @override State<SpanMotionLoaderEffect> createState()=>_LoaderState();
}
class _LoaderState extends State<SpanMotionLoaderEffect> with SingleTickerProviderStateMixin {
 late final AnimationController clock=AnimationController(vsync:this,duration:Duration(milliseconds:(widget.secondsPerCycle*1000).round().clamp(100,60000).toInt()));
 @override void initState(){super.initState();if(widget.active)clock.repeat();}
 @override void didUpdateWidget(SpanMotionLoaderEffect old){super.didUpdateWidget(old);if(widget.secondsPerCycle!=old.secondsPerCycle){clock.duration=Duration(milliseconds:(widget.secondsPerCycle*1000).round().clamp(100,60000).toInt());}if(widget.active){if(!clock.isAnimating)clock.repeat();}else{clock.stop();}}
 @override void dispose(){clock.dispose();super.dispose();}
 @override Widget build(BuildContext context){
   final reduced=widget.disableAnimation||MediaQuery.disableAnimationsOf(context);
   return Semantics(label:widget.label,liveRegion:true,child:SizedBox.square(dimension:widget.size,child:AnimatedBuilder(animation:clock,builder:(context,_)=>CustomPaint(painter:_LoaderPainter(widget.variant,clock.value,widget.color??Theme.of(context).colorScheme.onSurface,reduced)))));
 }
}
class _LoaderPainter extends CustomPainter {
 const _LoaderPainter(this.variant,this.t,this.color,this.reduced);
 final SpanMotionLoaderVariant variant;final double t;final Color color;final bool reduced;
 static const frames=<SpanMotionLoaderVariant,List<String>>{
   SpanMotionLoaderVariant.ascii:['⠋','⠙','⠹','⠸','⠼','⠴','⠦','⠧','⠇','⠏'],
   SpanMotionLoaderVariant.asciiLine:['|','/','-','\\'],
   SpanMotionLoaderVariant.asciiBraille:['⣾','⣽','⣻','⢿','⡿','⣟','⣯','⣷'],
   SpanMotionLoaderVariant.asciiBlocks:['▁','▂','▃','▄','▅','▆','▇','█','▇','▆','▅','▄','▃','▂'],
   SpanMotionLoaderVariant.asciiBounce:['⠁','⠂','⠄','⡀','⢀','⠠','⠐','⠈'],
   SpanMotionLoaderVariant.scramble:['[?]','[+]','[•]','[=]'],
 };
 @override void paint(Canvas canvas,Size size){
   canvas.save();canvas.scale(size.width/32,size.height/32);
   final p=Paint()..color=color;
   final u=reduced?0.0:t;
   final pulse=reduced ? .65+.35*math.cos(t*math.pi*2):1.0;
   void dot(num x,num y,num r,[double opacity=1]){p.color=color.withValues(alpha:(opacity*pulse).clamp(0,1).toDouble());canvas.drawCircle(Offset(x.toDouble(),y.toDouble()),r.toDouble(),p);}
   void glyph(String value){final text=TextPainter(text:TextSpan(text:value,style:TextStyle(fontFamily:'monospace',fontSize:value.length>2?11:22,color:color.withValues(alpha:pulse))),textDirection:TextDirection.ltr)..layout(maxWidth:32);text.paint(canvas,Offset(16-text.width/2,16-text.height/2));text.dispose();}
   if(frames.containsKey(variant)){final f=frames[variant]!;glyph(f[(u*f.length).floor()%f.length]);canvas.restore();return;}
   switch(variant){
    case SpanMotionLoaderVariant.spinner:
    case SpanMotionLoaderVariant.comet:
       for(var i=0;i<12;i++){final angle=math.pi*2*(i/12+u);dot(16+math.cos(angle)*11,16+math.sin(angle)*11,variant==SpanMotionLoaderVariant.spinner?1.8:1.2+i*.1,(i+1)/12);}break;
    case SpanMotionLoaderVariant.dots:
       for(var i=0;i<3;i++){final wave=math.sin(math.pi*2*(u-i*.18));dot(6+i*10,16+wave*3,3,.6+wave*.35);}break;
    case SpanMotionLoaderVariant.bars:
       for(var i=0;i<4;i++){final h=7+14*(1+math.sin((u-i*.13)*math.pi*2))/2;p.color=color.withValues(alpha:pulse);canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH((3+i*7).toDouble(),16-h/2,4,h),const Radius.circular(2)),p);}break;
    case SpanMotionLoaderVariant.dotMatrix:
    case SpanMotionLoaderVariant.dither:
       for(var y=0;y<5;y++){for(var x=0;x<5;x++){final f=(math.sin((x+y)*1.4-u*math.pi*2)+1)/2;dot(4+x*6,4+y*6,variant==SpanMotionLoaderVariant.dither?1+f:1.6,.15+.85*f);}}break;
    case SpanMotionLoaderVariant.morph:
       canvas.save();canvas.translate(16,16);canvas.rotate(u*math.pi);p.color=color.withValues(alpha:pulse);canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-9,-9,18,18),Radius.circular(3+6*(1+math.sin(u*math.pi*2))/2)),p);canvas.restore();break;
    case SpanMotionLoaderVariant.metaballs:
       for(var i=0;i<3;i++){dot(16+math.sin(u*math.pi*2+i*2.1)*7,16+math.cos(u*math.pi*2+i*2.1)*5,5,.55);}break;
    case SpanMotionLoaderVariant.newton:
       for(var i=0;i<5;i++){dot(6+i*5+(i==0?math.min(0.0,math.sin(u*6)*6):i==4?math.max(0.0,math.sin(u*6)*6):0),16,2.5,.9);}break;
    case SpanMotionLoaderVariant.helix:
       for(var i=0;i<7;i++){final w=math.sin(i*.8+u*math.pi*2);dot(16+w*9,4+i*4,1.7,.7);dot(16-w*9,4+i*4,1.7,.4);}break;
    case SpanMotionLoaderVariant.percent:glyph('${(u*100).round()}%');break;
    default:break;
   }
   canvas.restore();
 }
 @override bool shouldRepaint(_LoaderPainter old)=>true;
}

enum SpanMotionTextVariant { chromaticReveal,cascade,reveal,scramble,shimmer }
/// Five native text reveal treatments with a finite animation and replay when text changes.
class SpanMotionTextEffect extends StatefulWidget {
 const SpanMotionTextEffect({super.key,required this.text,this.variant=SpanMotionTextVariant.reveal,this.style});
 final String text;final SpanMotionTextVariant variant;final TextStyle? style;
 @override State<SpanMotionTextEffect> createState()=>_TextEffectState();
}
class _TextEffectState extends State<SpanMotionTextEffect> with SingleTickerProviderStateMixin {
 late final AnimationController clock=AnimationController(vsync:this,duration:const Duration(milliseconds:850));
 @override void initState(){super.initState();clock.forward();}
 @override void didUpdateWidget(SpanMotionTextEffect old){super.didUpdateWidget(old);if(old.text!=widget.text||old.variant!=widget.variant)clock.forward(from:0);}
 @override void dispose(){clock.dispose();super.dispose();}
 @override Widget build(BuildContext context){
   final style=widget.style??const TextStyle(fontSize:24,fontWeight:FontWeight.w600);
   return Semantics(label:widget.text,child:ExcludeSemantics(child:AnimatedBuilder(animation:clock,builder:(context,_) {
     final t=MediaQuery.disableAnimationsOf(context)?1.0:clock.value;
     switch(widget.variant){
      case SpanMotionTextVariant.chromaticReveal:return Stack(children:[Transform.translate(offset:Offset((1-t)*-4,0),child:Opacity(opacity:1-t,child:Text(widget.text,style:style.copyWith(color:Colors.pink)))),Transform.translate(offset:Offset((1-t)*4,0),child:Opacity(opacity:1-t,child:Text(widget.text,style:style.copyWith(color:Colors.cyan)))),Opacity(opacity:t,child:Text(widget.text,style:style))]);
      case SpanMotionTextVariant.cascade:return Wrap(children:[for(var i=0;i<widget.text.length;i++)Transform.translate(offset:Offset(0,12*(1-(t*1.5-i/widget.text.length*.5).clamp(0,1).toDouble())),child:Opacity(opacity:(t*1.5-i/widget.text.length*.5).clamp(0,1).toDouble(),child:Text(widget.text[i],style:style)))]);
      case SpanMotionTextVariant.scramble:return Text(List.generate(widget.text.length,(i)=>i<widget.text.length*t?widget.text[i]:'ABCDEFGHIJKLMNOPQRSTUVWXYZ'[(i*13+(t*20).floor())%26]).join(),style:style);
      case SpanMotionTextVariant.shimmer:return ShaderMask(shaderCallback:(bounds)=>LinearGradient(colors:[Colors.grey,Colors.white,Colors.grey],begin:Alignment(-2+3*t,0),end:Alignment(-1+3*t,0)).createShader(bounds),blendMode:BlendMode.srcIn,child:Text(widget.text,style:style.copyWith(color:Colors.white)));
      case SpanMotionTextVariant.reveal:return ClipRect(child:Align(alignment:Alignment.centerLeft,widthFactor:t.clamp(.02,1).toDouble(),child:Opacity(opacity:t,child:Text(widget.text,style:style))));
     }
   })));
 }
}

/// Animated OTP slots retain one native TextField for keyboard, autofill and paste.
class SpanMotionOtpSlots extends StatelessWidget {
 const SpanMotionOtpSlots({super.key,required this.controller,required this.onChanged,this.length=6,this.invalid=false,this.success=false});
 final TextEditingController controller;final ValueChanged<String> onChanged;final int length;final bool invalid,success;
 @override Widget build(BuildContext context)=>ValueListenableBuilder<TextEditingValue>(valueListenable:controller,builder:(context,value,_)=>Stack(children:[
   Row(children:[for(var i=0;i<length;i++)Expanded(child:AnimatedContainer(duration:const Duration(milliseconds:200),margin:const EdgeInsets.all(3),height:48,decoration:BoxDecoration(border:Border.all(color:invalid?Colors.red:success?Colors.green:Theme.of(context).colorScheme.outline),borderRadius:BorderRadius.circular(12)),alignment:Alignment.center,child:AnimatedSwitcher(duration:const Duration(milliseconds:220),transitionBuilder:(c,a)=>ClipRect(child:SlideTransition(position:Tween(begin:const Offset(0,.8),end:Offset.zero).animate(a),child:c)),child:Text(i<value.text.length?value.text[i]:'–',key:ValueKey(i<value.text.length?value.text[i]:'–'),style:const TextStyle(fontSize:22,fontWeight:FontWeight.w600)))))]),
   Positioned.fill(child:Opacity(opacity:.01,child:TextField(controller:controller,keyboardType:TextInputType.number,autofillHints:const[AutofillHints.oneTimeCode],maxLength:length,inputFormatters:[FilteringTextInputFormatter.digitsOnly],decoration:const InputDecoration(counterText:'',border:InputBorder.none),onChanged:onChanged))),
 ]));
}
