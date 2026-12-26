// Measurement fixture matching motion-parity/reference/MotionReference.tsx
// from the separately maintained upstream capture branch. All animated
// components below are the actual Flutter package, not painted substitutes.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  static const heading = TextStyle(color: Color(0xff111111), fontSize: 18, fontWeight: FontWeight.w400);
  static const title = TextStyle(color: Color(0xff111111),fontSize: 16,fontWeight: FontWeight.w400);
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
                  content: SizedBox(height: 96, child: ColoredBox(color: Color(0xffd600a6))),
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
