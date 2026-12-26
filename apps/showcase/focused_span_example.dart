import 'package:flutter/material.dart';
import 'package:span/span.dart';

/// Native Flutter ports of separately identifiable reference usage examples.
/// Unsupported usage IDs must continue to use the full family preview.
const focusedVariants = <String, Set<String>>{
  'button': {'sizes', 'variants', 'disabled-state'},
  'checkbox': {'states'},
};
bool hasFocusedVariant(String id, String? variant) =>
    focusedVariants[id]?.contains(variant) ?? false;

class FocusedSpanExample extends StatefulWidget {
  const FocusedSpanExample({super.key, required this.id, required this.variant});
  final String id;
  final String variant;

  @override
  State<FocusedSpanExample> createState() => _FocusedSpanExampleState();
}

class _FocusedSpanExampleState extends State<FocusedSpanExample> {
  int presses = 0;
  bool selected = true, invalid = true;
  void press() => setState(() => presses++);
  @override
  Widget build(BuildContext context) {
    if (widget.id == 'checkbox' && widget.variant == 'states') {
      Widget item(String label, bool checked, {bool bad = false,
          bool disabled = false, ValueChanged<bool>? toggle}) =>
        Column(mainAxisSize: MainAxisSize.min, children: [
          SpanCheckbox(label: label, isSelected: checked, isInvalid: bad,
            isDisabled: disabled, onSelectedChange: toggle),
          const SizedBox(height: 8),
          SpanDescription(label),
        ]);
      return Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        item('Default', selected, toggle: (v) => setState(() => selected = v)),
        item('Invalid', invalid, bad: true, toggle: (v) => setState(() => invalid = v)),
        item('Disabled', true, disabled: true),
      ]);
    }
    final buttons = switch (widget.variant) {
      'sizes' => <Widget>[
        for (final size in SpanActionSize.values)
          SpanButton(size: size, fullWidth: true,
            label: switch(size) {
              SpanActionSize.sm => 'Small Button',
              SpanActionSize.md => 'Medium Button',
              SpanActionSize.lg => 'Large Button',
            }, onPressed: press),
      ],
      'variants' => <Widget>[
        for (final variant in SpanButtonVariant.values)
          SpanButton(variant: variant, fullWidth: true,
            label: variant == SpanButtonVariant.dangerSoft ? 'Danger Soft' :
              variant.name[0].toUpperCase() + variant.name.substring(1),
            onPressed: press),
      ],
      'disabled-state' => <Widget>[
        for (final variant in [SpanButtonVariant.primary, SpanButtonVariant.secondary])
          SpanButton(variant: variant, fullWidth: true, label: 'Loading',
            disabled: true,
            leading: const SizedBox(width: 16, height: 16,
              child: CircularProgressIndicator(strokeWidth: 2))),
        const SpanButton(variant: SpanButtonVariant.tertiary, fullWidth: true,
          label: 'Access Denied', disabled: true, leading: Icon(Icons.info_outline, size: 16)),
      ],
      _ => throw StateError('Unsupported focused usage variant'),
    };
    return Column(mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final button in buttons)
        Padding(padding: const EdgeInsets.only(bottom: 16), child: button),
      if (widget.variant != 'disabled-state') SpanDescription('Pressed: ${presses}'),
    ]);
  }
}
