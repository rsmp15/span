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

Future<void> enterSample(WidgetTester tester, String sample) async {
  final target = find.byType(EditableText).first;
  await tester.ensureVisible(target);
  await tester.enterText(target, sample);
  await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
  FocusManager.instance.primaryFocus?.unfocus();
  await pause(tester, 300);
  expect(tester.widget<EditableText>(target).controller.text, sample);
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
    case 'close-button':
      await tapVisible(tester, find.byType(SpanCloseButton).first);
      expect(find.text('Dismissible message'), findsNothing);
    case 'link-button':
      await tapVisible(tester, find.text('Terms'));
      expect(find.text('Terms selected'), findsOneWidget);
    case 'pressable-feedback':
      await tapVisible(tester, find.byType(SpanPressableFeedback).first);
      expect(find.text('Pressed: 1'), findsOneWidget);
    case 'tag-group':
      await tapVisible(tester, find.text('Travel').first);
      expect(tester.widget<SpanTagGroup>(find.byType(SpanTagGroup).first).selected, contains('travel'));
    case 'description':
      await enterSample(tester, 'invalid');
      expect(find.text('Enter a valid email address.'), findsOneWidget);
    case 'input':
    case 'text-field':
      await enterSample(tester, 'hello@example.com');
    case 'input-group':
      await enterSample(tester, 'Sample123');
      await tapVisible(tester, find.byTooltip('Show password'));
      expect(find.byTooltip('Hide password'), findsOneWidget);
    case 'input-otp':
      await enterSample(tester, '123456');
      expect(find.text('Completed: 123456'), findsOneWidget);
    case 'label':
      await enterSample(tester, 'span_user');
    case 'control-field':
      final target = find.byType(SpanControlField).first;
      expect(tester.widget<SpanControlField>(target).isSelected, isTrue);
      await tapVisible(tester, target);
      expect(tester.widget<SpanControlField>(target).isSelected, isFalse);
    case 'field-error':
      await tapVisible(tester, find.text('Toggle validation error'));
      expect(find.text('Username is already taken'), findsNothing);
    case 'search-field':
      await enterSample(tester, 'components');
    case 'text-area':
      await enterSample(tester, 'Hello from Span!');
    case 'radio':
      final target = find.byType(SpanRadio).at(1);
      await tapVisible(tester, target);
      expect(tester.widget<SpanRadio>(target).isSelected, isTrue);
    case 'radio-group':
      await tapVisible(tester, find.text('Express shipping'));
      expect(tester.widget<SpanRadioGroup<String>>(find.byType(SpanRadioGroup<String>).first).value, 'express');
    case 'slider':
      final target = find.byType(SpanSlider).first;
      final area = tester.getRect(target);
      final oldLabel = find.descendant(of:target, matching:find.text('30'));
      expect(oldLabel, findsOneWidget);
      await tester.tapAt(Offset(area.left+area.width*.8, area.bottom-10));
      await pause(tester, 350);
      expect(oldLabel, findsNothing);
    case 'tabs':
      await tapVisible(tester, find.text('Appearance').first);
      expect(tester.widget<SpanTabs<String>>(find.byType(SpanTabs<String>).first).value, 'appearance');
    case 'card':
      await tapVisible(tester, find.text('Add to cart').first);
      expect(find.text('Added to cart'), findsOneWidget);
    case 'list-group':
      await tapVisible(tester, find.text('Personal Info').first);
      expect(find.byType(SnackBar), findsOneWidget);
    case 'scroll-shadow':
      await tester.drag(find.byType(ListView).first, const Offset(0, -170));
      await pause(tester, 450);
      expect(find.text('Scroll item 7'), findsWidgets);
    case 'skeleton':
    case 'skeleton-group':
      await tapVisible(tester, find.byType(SwitchListTile).first);
      expect(find.text('Loaded Content'), findsOneWidget);
    case 'alert':
      await tapVisible(tester, find.byType(SpanOverlayClose).first);
      expect(find.text('Reset alert'), findsOneWidget);
      await pause(tester, 700);
      await tapVisible(tester, find.text('Reset alert'));
      expect(find.text('Profile updated successfully'), findsOneWidget);
      await pause(tester, 650);
      await tapVisible(tester, find.byType(SpanOverlayClose).first);
      expect(find.text('Reset alert'), findsOneWidget);
    case 'bottom-sheet':
      await tapVisible(tester, find.text('Basic bottom sheet'));
      expect(find.text('Keep yourself safe'), findsOneWidget);
      await pause(tester, 650);
      await tapVisible(tester, find.text('Later'));
      await pause(tester, 450);
      expect(find.text('Keep yourself safe'), findsNothing);
      await tapVisible(tester, find.text('Basic bottom sheet'));
      expect(find.text('Keep yourself safe'), findsOneWidget);
    case 'dialog':
      await tapVisible(tester, find.text('Basic dialog'));
      expect(find.text('Low Disk Space'), findsOneWidget);
    case 'menu':
      await tapVisible(tester, find.text('Actions').first);
      await tapVisible(tester, find.text('New file').first);
      expect(find.text('Selected: New file'), findsOneWidget);
    case 'sub-menu':
      await tapVisible(tester, find.text('Preferences'));
      await tapVisible(tester, find.text('Appearance').first);
      await tapVisible(tester, find.text('Dark').first);
      expect(find.text('Selected: Dark'), findsOneWidget);
    case 'popover':
      await tapVisible(tester, find.text('Did you know?'));
      expect(find.text('Fun Fact!'), findsOneWidget);
    case 'toast':
      await tapVisible(tester, find.text('Success toast'));
      expect(find.text('Plan upgraded'), findsOneWidget);
    case 'portal':
      await tapVisible(tester, find.text('Open portal'));
      expect(find.text('Portal content'), findsOneWidget);
    case 'avatar':
    case 'chip':
    case 'text':
    case 'surface':
    case 'separator':
    case 'glass-view':
    case 'theme-background':
    case 'spinner':
      // Intentionally static render, or idle animation; no interaction claim.
      await pause(tester, 800);
      if (id == 'text' || id == 'surface') {
        await tester.drag(find.byKey(ValueKey('page/$id')), const Offset(0,-160));
        await pause(tester, 300);
      }
    case 'motion-keypad':
      await tapVisible(tester, find.text('1').first);
      await tapVisible(tester, find.text('2').first);
      await tapVisible(tester, find.text('3').first);
      expect(find.text('123'), findsOneWidget);
    case 'motion-input':
    case 'motion-otp-input':
    case 'motion-prompt-input':
      await enterSample(tester, id == 'motion-otp-input' ? '123456' : 'Hello Span');
      await tapVisible(tester, find.byKey(const ValueKey('motion-action')).first);
      expect(tester.widget<Text>(find.byKey(const ValueKey('motion-state'))).data,
        id == 'motion-prompt-input' ? 'Sent' : 'Success');
    case 'motion-color-picker':
    case 'motion-range-slider':
      final slider = find.byType(Slider).first;
      final bounds = tester.getRect(slider);
      await tester.tapAt(Offset(bounds.left+bounds.width*.8,bounds.center.dy));
      await pause(tester, 350);
      expect(tester.widget<Text>(find.byKey(const ValueKey('motion-state'))).data, isNot('Ready'));
    case 'motion-star-rating':
      await tapVisible(tester, find.byType(IconButton).at(3));
      expect(find.text('Rating 4'), findsOneWidget);
    case 'motion-select':
      await tapVisible(tester, find.byKey(const ValueKey('motion-action')).first);
      await tapVisible(tester, find.text('Kai').first);
      expect(tester.widget<Text>(find.byKey(const ValueKey('motion-state'))).data, 'Kai');
    case 'motion-tabs':
    case 'motion-radio':
    case 'motion-multi-select':
      await tapVisible(tester, find.text('Kai').first);
      expect(tester.widget<Text>(find.byKey(const ValueKey('motion-state'))).data, 'Kai');
    case 'motion-before-after':
      await tester.drag(find.byType(SpanMotionBeforeAfter), const Offset(-110,0));
      await pause(tester, 350);
      expect(tester.widget<Text>(find.byKey(const ValueKey('motion-state'))).data, startsWith('Reveal'));
    case 'motion-slide-button':
      await tester.drag(find.byKey(const ValueKey('motion-action')), const Offset(145,0));
      await pause(tester, 350);
      expect(tester.widget<Text>(find.byKey(const ValueKey('motion-state'))).data, 'Confirmed');
    case 'motion-swipe-deck':
      await tester.drag(find.text('Card 1').first, const Offset(135,0));
      await pause(tester, 350);
      expect(tester.widget<Text>(find.byKey(const ValueKey('motion-state'))).data, 'Swiped');
    case 'motion-swipeable-list':
      await tester.drag(find.byType(Dismissible).first, const Offset(-250,0));
      await pause(tester, 650);
      expect(tester.widget<Text>(find.byKey(const ValueKey('motion-state'))).data, startsWith('Removed'));
    case 'motion-wheel-picker':
      await tester.drag(find.byType(ListWheelScrollView), const Offset(0,-75));
      await pause(tester, 300);
      expect(tester.widget<Text>(find.byKey(const ValueKey('motion-state'))).data, isNot('Ready'));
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


// Representative actual Span button snippet, not a screenshot or mock:
// pressing the small and medium buttons visibly advances the counter.
class FocusedButtonVideoDemo extends StatefulWidget {
  const FocusedButtonVideoDemo({super.key});
  @override
  State<FocusedButtonVideoDemo> createState() => _FocusedButtonVideoDemoState();
}
class _FocusedButtonVideoDemoState extends State<FocusedButtonVideoDemo> {
  int presses = 0;
  void _press() => setState(() => presses++);
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SpanText('Button', type: SpanTextType.h5),
      const SizedBox(height: 16),
      Wrap(spacing: 10, runSpacing: 10, children: [
        SpanButton(size: SpanActionSize.sm, label: 'Small Button', onPressed: _press),
        SpanButton(size: SpanActionSize.md, label: 'Medium Button', onPressed: _press),
      ]),
      const SizedBox(height: 12),
      SpanButton(label: 'Secondary', variant: SpanButtonVariant.secondary, onPressed: _press),
      const SizedBox(height: 16),
      SpanDescription('Pressed: $presses'),
    ],
  );
}

// Actual spinner sizes, focused to avoid running the whole animated catalog at once.
class FocusedSpinnerVideoDemo extends StatelessWidget {
  const FocusedSpinnerVideoDemo({super.key});
  @override
  Widget build(BuildContext context) => const Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SpanText('Spinner',type: SpanTextType.h5),
      SizedBox(height:24),
      Row(mainAxisAlignment: MainAxisAlignment.spaceAround,children:[
        SpanSpinner(size:SpanSpinnerSize.sm),
        SpanSpinner(),
        SpanSpinner(size:SpanSpinnerSize.lg),
      ]),
      SizedBox(height:24),
      SpanDescription('Loading…'),
    ],
  );
}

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
          final WidgetBuilder demo = component == 'button' ? (_) => const FocusedButtonVideoDemo() : component == 'spinner' ? (_) => const FocusedSpinnerVideoDemo() : componentDemos[component]!;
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
  const mode = String.fromEnvironment('SPAN_VIDEO_MODE', defaultValue: 'pilot');
  const index = int.fromEnvironment('SPAN_VIDEO_SHARD', defaultValue: 0);
  const count = int.fromEnvironment('SPAN_VIDEO_SHARDS', defaultValue: 1);
  final names = mode == 'pilot' ? pilotIds : mode == 'missing' ? const ['spinner','tabs','text-field'] : (componentDemos.keys.toList()..sort());
  if (names.length != (mode == 'pilot' ? 8 : mode == 'missing' ? 3 : 106)) throw StateError('Unexpected video inventory');
  final assigned = [for (var i=0;i<names.length;i++) if(i%count==index) names[i]];
  for (final id in assigned) {
    testWidgets('native recording: $id', (tester) async {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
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
