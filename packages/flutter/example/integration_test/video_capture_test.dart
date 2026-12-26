import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:span/span.dart';
import 'package:span_example/main.dart';

const pilotIds = <String>[
  'button', 'checkbox', 'switch', 'accordion', 'select',
  'motion-checkbox', 'motion-bouncy-accordion', 'motion-add-to-cart',
];

Future<void> pause(WidgetTester tester, int milliseconds) async {
  await tester.pump(Duration(milliseconds: milliseconds));
}

Future<void> tapVisible(WidgetTester tester, Finder target) async {
  expect(target, findsOneWidget);
  await tester.ensureVisible(target);
  await tester.tap(target);
  await pause(tester, 300);
}

Future<void> exercise(WidgetTester tester, String id) async {
  switch (id) {
    case 'button':
      final target = find.text('Small Button');
      final gesture = await tester.startGesture(tester.getCenter(target));
      await pause(tester, 420);
      await gesture.up();
      await pause(tester, 200);
      await tapVisible(tester, find.text('Medium Button'));
      expect(find.text('Pressed: 2'), findsOneWidget);
    case 'checkbox':
      final first = find.byType(SpanCheckbox).first;
      final second = find.byType(SpanCheckbox).at(1);
      expect(tester.widget<SpanCheckbox>(first).isSelected, isTrue);
      await tapVisible(tester, first);
      expect(tester.widget<SpanCheckbox>(first).isSelected, isFalse);
      await tapVisible(tester, second);
      expect(tester.widget<SpanCheckbox>(second).isSelected, isTrue);
    case 'switch':
      final first = find.byType(SpanSwitch).first;
      final second = find.byType(SpanSwitch).at(1);
      expect(tester.widget<SpanSwitch>(first).isSelected, isTrue);
      await tapVisible(tester, first);
      expect(tester.widget<SpanSwitch>(first).isSelected, isFalse);
      await tapVisible(tester, second);
      expect(tester.widget<SpanSwitch>(second).isSelected, isTrue);
    case 'accordion':
      await tapVisible(tester, find.text('Returns').first);
      await pause(tester, 250);
      expect(find.text('Returns accepted within 30 days.'), findsOneWidget);
    case 'select':
      await tapVisible(tester, find.text('Select a state'));
      await tapVisible(tester, find.text('California').first);
      expect(find.text('California'), findsOneWidget);
    default:
      final state = find.byKey(const ValueKey('motion-state'));
      final action = find.byKey(const ValueKey('motion-action')).first;
      expect(tester.widget<Text>(state).data, 'Ready');
      await tapVisible(tester, action);
      expect(tester.widget<Text>(state).data, isNot('Ready'));
      if (id == 'motion-add-to-cart') {
        await tapVisible(tester, find.byIcon(Icons.add).first);
        expect(find.text('2'), findsOneWidget);
      }
  }
}

String treatment(String id) => switch (id) {
  'button' => 'hold and press two buttons; count advances',
  'checkbox' => 'toggle two independent checkboxes',
  'switch' => 'toggle two independent switches',
  'accordion' => 'expand Returns and verify content',
  'select' => 'open selection and choose California',
  'motion-add-to-cart' => 'expand cart and increment quantity',
  'motion-checkbox' => 'activate checkbox and verify changed state',
  'motion-bouncy-accordion' => 'expand accordion and verify changed state',
  _ => 'activate native component and verify changed state',
};

// Dedicated video stage. It renders the actual native gallery demo in the
// same Span theme without navigation/title chrome. Short examples center;
// tall examples remain native scrollable surfaces.
class NativeVideoStage extends StatelessWidget {
  const NativeVideoStage({super.key, required this.component});
  final String component;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: spanTheme(),
    home: Scaffold(
      body: SafeArea(
        child: LayoutBuilder(builder: (context, constraints) {
          final demo = componentDemos[component]!;
          return SingleChildScrollView(
            key: ValueKey('page/$component'),
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: (constraints.maxHeight-48).clamp(0, double.infinity).toDouble()),
              child: Align(
                alignment: Alignment.center,
                child: SizedBox(width: double.infinity, child: Builder(builder: demo)),
              ),
            ),
          );
        }),
      ),
    ),
  );
}

void main() {
  if (!const bool.fromEnvironment('SPAN_RECORDING')) {
    test('recording requires capture host', () {}, skip: 'Run the dedicated native video workflow');
    return;
  }
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  for (final id in pilotIds) {
    testWidgets('native recording: $id', (tester) async {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      await tester.pumpWidget(NativeVideoStage(key: ValueKey(id), component: id));
      await pause(tester, 750);
      expect(find.byKey(ValueKey('page/$id')), findsOneWidget);
      expect(tester.takeException(), isNull);
      // Runner starts a real Android screen recording at this marker.
      debugPrintSynchronously('SPAN_VIDEO_READY:$id');
      await pause(tester, 1450);
      await exercise(tester, id);
      expect(tester.takeException(), isNull);
      debugPrintSynchronously('SPAN_VIDEO_PASS:$id');
      // Keep this component visible until the recording is complete.
      await pause(tester, 7000);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }, timeout: const Timeout(Duration(minutes: 2)));
  }
}
