// Matching source-derived HeroUI Native v2 measurement fixture.
// All controls are actual Span Flutter components and respond through native
// pointer events. No simulated component motion or substituted video.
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
  runApp(MaterialApp(debugShowCheckedModeBanner: false, theme: spanTheme(),
    home: const _Fixture()));
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.state, required this.child});
  final String title, state;
  final Widget child;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(title, style: const TextStyle(fontSize: 18, color: Color(0xff111111), fontWeight: FontWeight.w400)),
        Semantics(label: '$title state: $state', excludeSemantics: true,
          child: Text(state, style: const TextStyle(fontSize: 14, color: Color(0xff111111), fontWeight: FontWeight.w400))),
      ]),
      const SizedBox(height: 8),
      child,
    ],
  );
}

class _Fixture extends StatefulWidget {
  const _Fixture();
  @override
  State<_Fixture> createState() => _FixtureState();
}

class _FixtureState extends State<_Fixture> {
  int presses = 0;
  bool selected = false;
  double volume = 25;
  String tab = 'short';
  String option = 'one';
  bool open = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: Stack(fit: StackFit.expand, children: [
      Positioned(left: 20, right: 20, top: 90, child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Section(title: 'Button', state: 'Count $presses', child: SpanButton(
            label: 'Press', semanticLabel: 'motion button', fullWidth: true,
            onPressed: () => setState(() => presses++),
          )),
          const SizedBox(height: 24),
          _Section(title: 'Switch', state: selected ? 'On' : 'Off', child: Align(
            alignment: Alignment.centerLeft,
            child: SpanSwitch(label: 'motion switch', isSelected: selected,
              onSelectedChange: (value) => setState(() => selected = value)),
          )),
          const SizedBox(height: 24),
          _Section(title: 'Slider', state: volume.round().toString(), child: SpanSlider(
            value: volume, minValue: 0, maxValue: 100, step: 1, showOutput: false,
            semanticLabel: 'motion slider track', thumbSemanticLabel: 'motion slider thumb',
            onChange: (value) => setState(() => volume = value),
          )),
          const SizedBox(height: 24),
          _Section(title: 'Tabs', state: tab == 'short' ? 'Short' : 'Longer label', child: SpanTabs<String>(
            value: tab, showContent: false, onValueChange: (value) => setState(() => tab = value),
            tabs: const [
              SpanTab('short', 'Short', SizedBox.shrink(), semanticLabel: 'motion tab short'),
              SpanTab('long', 'Longer label', SizedBox.shrink(), semanticLabel: 'motion tab long'),
            ],
          )),
          const SizedBox(height: 24),
          _Section(title: 'Select', state: '${open ? 'Open' : 'Closed'} ${option == 'one' ? 'One' : 'Two'}',
            child: SpanSelect<String>(
              value: option, semanticLabel: 'motion select',
              onOpenChange: (value) => setState(() => open = value),
              onValueChange: (value) => setState(() => option = value),
              options: const [
                SpanSelectOption('one','One',semanticLabel: 'motion option one'),
                SpanSelectOption('two','Two',semanticLabel: 'motion option two'),
              ],
            ),
          ),
        ],
      )),
    ]),
  );
}
