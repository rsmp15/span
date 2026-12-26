import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:span/src/overlays.dart';
import 'package:span/src/tokens.dart';

Widget host(Widget child) => MaterialApp(
  theme: spanTheme(),
  home: Scaffold(body: Center(child: child)),
);
void main() {
  testWidgets('Alert shows status, description and action', (tester) async {
    var clicked = false;
    await tester.pumpWidget(
      host(
        SpanAlert(
          title: 'Success',
          description: 'Saved',
          status: SpanStatus.success,
          trailing: TextButton(
            onPressed: () => clicked = true,
            child: const Text('Refresh'),
          ),
        ),
      ),
    );
    expect(find.text('Success'), findsOneWidget);
    expect(find.text('Saved'), findsOneWidget);
    await tester.tap(find.text('Refresh'));
    expect(clicked, true);
  });
  testWidgets('Dialog resolves confirm and closes', (tester) async {
    Object? result;
    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await SpanDialog.show<String>(
                context,
                builder: (ctx) => TextButton(
                  onPressed: () => Navigator.pop(ctx, 'done'),
                  child: const Text('Confirm'),
                ),
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm'), findsOneWidget);
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(result, 'done');
    expect(find.text('Confirm'), findsNothing);
  });
  testWidgets('Bottom sheet presents dismissible content', (tester) async {
    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => SpanBottomSheet.show<void>(
              context,
              builder: (ctx) => TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Later'),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Later'), findsOneWidget);
    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    expect(find.text('Later'), findsNothing);
  });
  testWidgets('Menu selects item; disabled menu item stays open', (
    tester,
  ) async {
    String? selected;
    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              selected = await SpanMenu.show<String>(
                context,
                items: const [
                  SpanMenuItem(value: 'yes', title: 'Enabled'),
                  SpanMenuItem(value: 'no', title: 'Disabled', enabled: false),
                ],
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Disabled'), findsOneWidget);
    await tester.tap(find.text('Disabled'));
    await tester.pumpAndSettle();
    expect(selected, isNull);
    await tester.tap(find.text('Enabled'));
    await tester.pumpAndSettle();
    expect(selected, 'yes');
  });
  testWidgets('SubMenu expands and selects', (tester) async {
    String? selection;
    await tester.pumpWidget(
      host(
        SpanSubMenu<String>(
          title: 'Appearance',
          items: const [SpanMenuItem(value: 'dark', title: 'Dark')],
          onSelected: (v) => selection = v,
        ),
      ),
    );
    expect(find.text('Dark'), findsNothing);
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    expect(find.text('Dark'), findsOneWidget);
    await tester.tap(find.text('Dark'));
    expect(selection, 'dark');
  });
  testWidgets('Popover dismisses when tapped outside', (tester) async {
    await tester.pumpWidget(
      host(
        Builder(
          builder: (ctx) => TextButton(
            onPressed: () => SpanPopover.show<void>(
              ctx,
              builder: (_) => const Text('Details'),
            ),
            child: const Text('Show'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    expect(find.text('Details'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Details'), findsNothing);
  });
  testWidgets('Toast renders and expires', (tester) async {
    await tester.pumpWidget(
      host(
        Builder(
          builder: (ctx) => TextButton(
            onPressed: () => SpanToast.show(
              ctx,
              label: 'Saved',
              duration: const Duration(seconds: 2),
            ),
            child: const Text('Show'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Show'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Saved'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle(); // The real 150ms exit completes before removal.
    expect(find.text('Saved'), findsNothing);
  });
  testWidgets('Portal adds and removes an overlay entry', (tester) async {
    OverlayEntry? entry;
    await tester.pumpWidget(
      host(
        Builder(
          builder: (ctx) => TextButton(
            onPressed: () => entry = SpanPortal.show(
              ctx,
              (_) => const Positioned(
                top: 0,
                left: 0,
                child: Text('Portal content'),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pump();
    expect(find.text('Portal content'), findsOneWidget);
    entry?.remove();
    await tester.pump();
    expect(find.text('Portal content'), findsNothing);
  });
}
