import 'package:flutter/material.dart';
import 'package:span/span.dart';

/// Native Flutter ports of separately identifiable reference usage examples.
/// Unsupported usage IDs must continue to use the full family preview.
const focusedVariants = <String, Set<String>>{
  'button': {'sizes', 'variants', 'disabled-state', 'width-alignment', 'with-icons', 'icon-only'},
  'checkbox': {'basic-usage', 'states'},
  'switch': {'default', 'states'},
  'accordion': {'default-variant', 'surface-variant', 'multiple-selection', 'without-separators'},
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
  // Distinct reference fields are independently controlled native widgets.
  final Map<String, bool> fields = {};
  bool value(String title, bool initial) => fields[title] ?? initial;
  void setValue(String title, bool next) => setState(() => fields[title] = next);

  Widget field(String title, String description, bool initial,
      {bool checkbox = false, bool disabled = false}) {
    final checked = value(title, initial);
    final toggle = disabled ? null : (bool next) => setValue(title, next);
    final control = checkbox
      ? SpanCheckbox(label: title, isSelected: checked, isDisabled: disabled,
          variant: SpanControlVariant.secondary, onSelectedChange: toggle)
      : SpanSwitch(label: title, isSelected: checked, isDisabled: disabled,
          onSelectedChange: toggle);
    final content = Expanded(child: GestureDetector(
      behavior: HitTestBehavior.opaque, excludeFromSemantics: true,
      onTap: disabled ? null : () => setValue(title, !checked),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start,
        children: [SpanLabel(title, isDisabled: disabled),
          SpanDescription(description, isDisabled: disabled)],
      ),
    ));
    return Row(crossAxisAlignment: checkbox ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: checkbox ? [control, const SizedBox(width: 12), content]
        : [content, const SizedBox(width: 12), control]);
  }

  Widget fieldSurface(List<Widget> children) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(16)),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      for (var i=0; i<children.length; i++) ...[
        if (i>0) const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(height: 1)),
        children[i],
      ]
    ]));
  Widget faqAccordion() {
    // The pinned public Apache example uses the same storefront FAQ for these
    // four distinct root configurations. Actual SpanAccordion owns interaction
    // and native spring animation; these are usage examples, not replicas.
    const rows = [
      ('1', 'How do I place an order?', "Add items to your cart, then open checkout to pay by card or wallet. We'll email your confirmation within a few minutes.", Icons.shopping_bag_outlined),
      ('2', 'Can I modify or cancel my order?', "You can change or cancel an order free of charge within two hours of placing it. After that your parcel may already be packed, so contact support and we'll help where we can.", Icons.receipt_long_outlined),
      ('3', 'How much does shipping cost?', "Standard delivery is free on orders over \$50. Below that it's a flat \$4.99.", Icons.inventory_2_outlined),
      ('4', 'Do you ship internationally?', "We deliver to more than 60 countries, usually within 7 to 14 business days. Any customs duties are calculated and shown at checkout before you pay.", Icons.public),
    ];
    final usage = widget.variant;
    final multiple = usage == 'multiple-selection';
    final noSeparators = usage == 'without-separators';
    final surface = usage == 'surface-variant' || multiple;
    final selected = usage == 'default-variant' ? const {'2'} : multiple ? const {'1', '3'} : const <String>{};
    final t = SpanTokens.of(context);
    return SpanAccordion(
      variant: surface ? SpanAccordionVariant.surface : SpanAccordionVariant.standard,
      multiple: multiple, hideSeparator: noSeparators, defaultValues: selected,
      items: [
        for (final (id, title, content, icon) in rows.take(multiple || noSeparators ? 3 : 4))
          SpanAccordionItem(
            value: id, semanticLabel: title,
            prefix: Icon(icon, size: 16, color: t.muted), prefixGap: 12,
            title: Text(title, style: TextStyle(fontSize: 16, height: 1.5, color: t.foreground)),
            content: Padding(padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Text(content, style: TextStyle(fontSize: 16, height: 1.5, color: t.muted))),
          ),
      ],
    );
  }
  void press() => setState(() => presses++);
  @override
  Widget build(BuildContext context) {
    if (widget.id == "accordion") return faqAccordion();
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
    if (widget.id == 'checkbox' && widget.variant == 'basic-usage') {
      return fieldSurface([
        field('Subscribe to newsletter', 'Get weekly updates about new features and tips', true, checkbox: true),
        field('Marketing communications', 'Receive promotional emails and special offers', false, checkbox: true),
        field('Accept terms and conditions', 'Agree to our Terms of Service and Privacy Policy', false, checkbox: true),
      ]);
    }
    if (widget.id == 'switch') {
      return widget.variant == 'states' ? fieldSurface([
        field('Email notifications', 'Receive notifications via email', true),
        field('Push notifications', 'This feature is currently unavailable', false, disabled: true),
      ]) : fieldSurface([
        field('Enable notifications', 'Receive push notifications about your account activity', false),
        field('Dark mode', 'Switch between light and dark theme', false),
        field('Auto-update', 'Automatically download and install updates', true),
      ]);
    }
    final buttons = switch (widget.variant) {
      'width-alignment' => <Widget>[
        SpanButton(label: 'Full Width Button', fullWidth: true, onPressed: press),
        for (final (title, alignment) in [('Start', AlignmentDirectional.centerStart),
            ('Center', AlignmentDirectional.center), ('End', AlignmentDirectional.centerEnd)])
          Align(alignment: alignment, child: SpanButton(label: title,
            variant: SpanButtonVariant.secondary, size: SpanActionSize.sm, onPressed: press)),
      ],
      'with-icons' => <Widget>[
        SpanButton(label: 'Add Member', fullWidth: true,
          leading: const Icon(Icons.add, size: 16), onPressed: press),
        SpanButton(label: 'Download', fullWidth: true, variant: SpanButtonVariant.secondary,
          trailing: const Icon(Icons.download_outlined, size: 16), onPressed: press),
        SpanButton(label: 'Delete', fullWidth: true, variant: SpanButtonVariant.danger,
          leading: const Icon(Icons.delete_outline, size: 15), onPressed: press),
      ],
      'icon-only' => <Widget>[
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          SpanButton(isIconOnly: true, size: SpanActionSize.sm,
            semanticLabel: 'Attach file', child: const Icon(Icons.attach_file, size: 16), onPressed: press),
          SpanButton(isIconOnly: true, variant: SpanButtonVariant.secondary,
            semanticLabel: 'Favorite', child: const Icon(Icons.favorite, color: Colors.red, size: 18), onPressed: press),
          SpanButton(isIconOnly: true, variant: SpanButtonVariant.danger, size: SpanActionSize.lg,
            semanticLabel: 'Delete', child: const Icon(Icons.delete_outline, size: 18), onPressed: press),
        ]),
      ],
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
