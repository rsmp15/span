// Measurement fixture matching motion-parity/reference/MotionReference.tsx
// from the separately maintained upstream capture branch. All animated
// components below are the actual Flutter package, not painted substitutes.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/scheduler.dart';
import 'package:span/span.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));
  runApp(const MotionParityApp());
}

class MotionParityApp extends StatelessWidget {
  const MotionParityApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: spanTheme(),
    home: const _MotionFixture(),
  );
}

class _MotionFixture extends StatefulWidget {
  const _MotionFixture();
  @override
  State<_MotionFixture> createState() => _MotionFixtureState();
}

class _MotionFixtureState extends State<_MotionFixture> {
  bool checked = false;
  // The reference's custom Android Text line boxes measured 24.86dp / 21.71dp.
  // Match fixture typography only; Span's actual accordion padding is unchanged.
  static const heading = TextStyle(color: Color(0xff111111), fontSize: 18, height: 1.38, fontWeight: FontWeight.w400);
  static const title = TextStyle(color: Color(0xff111111),fontSize: 16,height: 1.357,fontWeight: FontWeight.w400);
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          left: 20, right: 20, top: 90,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Accordion · normal motion', style: heading),
              const SizedBox(height: 12),
              const SpanAccordion(items: [
                SpanAccordionItem(
                  value: 'one', semanticLabel: 'motion accordion',
                  title: Text('Motion probe', style: title),
                  content: Semantics(container: true, label: 'motion content visible', child: SizedBox(height: 96, child: ColoredBox(color: Color(0xffd600a6)))),
                ),
                SpanAccordionItem(
                  value: 'two', semanticLabel: 'motion follower',
                  prefix: SizedBox(width: 32,height:12,child:Align(
                    alignment: Alignment.centerLeft,
                    child:SizedBox(width:24,height:12,child:ColoredBox(color:Color(0xff00a050))),
                  )),
                  title: Text('Follower',style:title),
                  content: Text('Second item'),
                ),
              ]),
            ],
          ),
        ),
        const Positioned(right: 8,bottom: 8,width: 8,height: 8,
          child: IgnorePointer(child: ExcludeSemantics(child: RepaintBoundary(child: _CadenceWitness())))),
        Positioned(
          left:20,right:20,bottom:130,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Checkbox · normal motion',style:heading),
              const SizedBox(height:20),
              SpanCheckbox(label:'motion checkbox',isSelected:checked,onSelectedChange:(v)=>setState(()=>checked=v)),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Measurement-only frame cadence witness. Draws four 4dp cells at the
/// bottom-right, outside component ROIs, without rebuilding any components.
/// Each actual vsync increments phase modulo 16; no video frames are inserted.
class _CadenceWitness extends StatefulWidget {
  const _CadenceWitness();
  @override State<_CadenceWitness> createState()=>_CadenceWitnessState();
}
class _CadenceWitnessState extends State<_CadenceWitness> with SingleTickerProviderStateMixin {
  final _phase=ValueNotifier<int>(0);
  late final Ticker _ticker;
  @override
  void initState() {
    super.initState();
    _ticker=createTicker((_)=>_phase.value=(_phase.value+1)%16)..start();
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(!mounted)return;
      final box=context.findRenderObject();
      if(box is RenderBox && box.hasSize){
        final origin=box.localToGlobal(Offset.zero);
        final scale=View.of(context).devicePixelRatio;
        final rect=[origin.dx,origin.dy,origin.dx+box.size.width,origin.dy+box.size.height]
          .map((v)=>(v*scale).round()).join(',');
        debugPrint('SPAN_CADENCE_BOUNDS:$rect');
      }
    });
  }
  @override
  void dispose(){_ticker.dispose();_phase.dispose();super.dispose();}
  @override
  Widget build(BuildContext context)=>CustomPaint(painter:_CadencePainter(_phase),size:const Size(8,8));
}
class _CadencePainter extends CustomPainter{
  _CadencePainter(this.phase):super(repaint:phase);
  final ValueNotifier<int> phase;
  @override
  void paint(Canvas canvas,Size size){
    final cell=Size(size.width/2,size.height/2);
    final paint=Paint()..isAntiAlias=false;
    for(var i=0;i<4;i++){
      paint.color=(phase.value&(1<<i))!=0?Colors.black:Colors.white;
      canvas.drawRect(Rect.fromLTWH((i%2)*cell.width,(i~/2)*cell.height,cell.width,cell.height),paint);
    }
  }
  @override bool shouldRepaint(_CadencePainter old)=>old.phase!=phase;
}
