import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spankit/src/fields.dart';
import 'package:spankit/src/tokens.dart';

Widget wrap(Widget widget) => MaterialApp(
  theme: spanTheme(),
  home: Scaffold(body: SizedBox(width: 340, child: widget)),
);

void main() {
  testWidgets('input receives text and disabled input does not allow editing', (
    tester,
  ) async {
    String? value;
    await tester.pumpWidget(
      wrap(SpanInput(placeholder: 'Name', onChanged: (v) => value = v)),
    );
    await tester.enterText(find.byType(TextField), 'Ada');
    expect(value, 'Ada');
    await tester.pumpWidget(
      wrap(
        const SpanTextField(
          isDisabled: true,
          children: [
            SpanLabel('Name'),
            SpanInput(initialValue: 'Ada'),
          ],
        ),
      ),
    );
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
  });

  testWidgets('input group retains prefix and suffix and accepts text', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      wrap(
        SpanInputGroup(
          controller: controller,
          prefix: const Text('@'),
          suffix: const Icon(Icons.search),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'hero');
    expect(controller.text, 'hero');
    expect(find.text('@'), findsOneWidget);
    expect(find.byIcon(Icons.search), findsOneWidget);
  });

  testWidgets('label, field and errors inherit validation states', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        const SpanTextField(
          isInvalid: true,
          isRequired: true,
          children: [
            SpanLabel('Email'),
            SpanInput(),
            SpanFieldError('Invalid message'),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Email *', findRichText: true), findsOneWidget);
    expect(find.text('Invalid message'), findsOneWidget);
    await tester.pumpWidget(
      wrap(
        const SpanTextField(
          children: [
            SpanLabel('Email'),
            SpanInput(),
            SpanFieldError('Invalid message'),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Invalid message'), findsNothing);
  });

  testWidgets('OTP filters digits and calls completion', (tester) async {
    String? completed;
    await tester.pumpWidget(
      wrap(
        SpanInputOTP(
          maxLength: 6,
          separatorAfter: 3,
          onComplete: (v) => completed = v,
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), '12a3456');
    await tester.pumpAndSettle();
    expect(completed, '123456');
  });

  testWidgets('search clear empties the text and forwards change', (
    tester,
  ) async {
    String? changed;
    await tester.pumpWidget(
      wrap(SpanSearchField(initialValue: 'old', onChanged: (v) => changed = v)),
    );
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(changed, '');
    expect(find.byTooltip('Clear search'), findsNothing);
  });

  testWidgets('control field click toggles selected state', (tester) async {
    bool selected = false;
    await tester.pumpWidget(
      wrap(
        StatefulBuilder(
          builder: (context, setState) => SpanControlField(
            isSelected: selected,
            onSelectedChange: (v) => setState(() => selected = v),
            children: const [SpanLabel('Accept terms')],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Accept terms'));
    await tester.pumpAndSettle();
    expect(selected, isTrue);
  });

  testWidgets('text area is multiline with 128 dp minimum', (tester) async {
    await tester.pumpWidget(wrap(const SpanTextArea(placeholder: 'Message')));
    expect(tester.widget<TextField>(find.byType(TextField)).maxLines, 5);
    final editable = tester.getSize(find.byType(SpanTextArea));
    expect(editable.height, greaterThanOrEqualTo(128));
  });
}
