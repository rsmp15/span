import 'package:flutter/material.dart';
import 'package:spankit/spankit.dart';

Map<String, WidgetBuilder> controlsDemos() => {
  'checkbox': (_) => const _CheckboxDemo(),
  'radio': (_) => const _RadioDemo(),
  'radio-group': (_) => const _RadioGroupDemo(),
  'switch': (_) => const _SwitchDemo(),
  'slider': (_) => const _SliderDemo(),
  'select': (_) => const _SelectDemo(),
  'tabs': (_) => const _TabsDemo(),
};

Widget _heading(BuildContext c, String text) => Padding(
  padding: const EdgeInsets.only(top: 20, bottom: 12),
  child: Text(
    text,
    style: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: SpanTokens.of(c).foreground,
    ),
  ),
);
Widget _row(
  BuildContext c,
  String label,
  Widget control, {
  String? description,
}) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 10),
  child: Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                color: SpanTokens.of(c).foreground,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (description != null)
              Text(
                description,
                style: TextStyle(fontSize: 14, color: SpanTokens.of(c).muted),
              ),
          ],
        ),
      ),
      const SizedBox(width: 12),
      control,
    ],
  ),
);

class _CheckboxDemo extends StatefulWidget {
  const _CheckboxDemo();
  @override
  State<_CheckboxDemo> createState() => _CheckboxDemoState();
}

class _CheckboxDemoState extends State<_CheckboxDemo> {
  bool normal = true, secondary = false, invalid = true, custom = true;
  @override
  Widget build(BuildContext c) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heading(c, 'Basic usage'),
      _row(
        c,
        'Receive notifications',
        SpanCheckbox(
          label: 'Receive notifications',
          isSelected: normal,
          onSelectedChange: (v) => setState(() => normal = v),
        ),
        description: 'Stay up to date with news and updates.',
      ),
      _row(
        c,
        'Accept terms',
        SpanCheckbox(
          label: 'Accept terms',
          variant: SpanControlVariant.secondary,
          isSelected: secondary,
          onSelectedChange: (v) => setState(() => secondary = v),
        ),
      ),
      _heading(c, 'States'),
      _row(
        c,
        'Invalid',
        SpanCheckbox(
          label: 'Invalid',
          isSelected: invalid,
          isInvalid: true,
          onSelectedChange: (v) => setState(() => invalid = v),
        ),
      ),
      _row(
        c,
        'Disabled',
        const SpanCheckbox(
          label: 'Disabled',
          isSelected: true,
          isDisabled: true,
        ),
      ),
      _heading(c, 'Custom indicator'),
      _row(
        c,
        'Favorite',
        SpanCheckbox(
          label: 'Favorite',
          isSelected: custom,
          indicator: const Icon(Icons.star, color: Colors.white, size: 18),
          onSelectedChange: (v) => setState(() => custom = v),
        ),
      ),
    ],
  );
}

class _RadioDemo extends StatefulWidget {
  const _RadioDemo();
  @override
  State<_RadioDemo> createState() => _RadioDemoState();
}

class _RadioDemoState extends State<_RadioDemo> {
  bool normal = true, secondary = false, invalid = true;
  @override
  Widget build(BuildContext c) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heading(c, 'Basic usage'),
      _row(
        c,
        'Primary',
        SpanRadio(
          label: 'Primary',
          isSelected: normal,
          onSelectedChange: (v) => setState(() => normal = v),
        ),
      ),
      _row(
        c,
        'Secondary',
        SpanRadio(
          label: 'Secondary',
          isSelected: secondary,
          variant: SpanControlVariant.secondary,
          onSelectedChange: (v) => setState(() => secondary = v),
        ),
      ),
      _heading(c, 'States'),
      _row(
        c,
        'Invalid',
        SpanRadio(
          label: 'Invalid',
          isSelected: invalid,
          isInvalid: true,
          onSelectedChange: (v) => setState(() => invalid = v),
        ),
      ),
      _row(
        c,
        'Disabled',
        const SpanRadio(label: 'Disabled', isSelected: true, isDisabled: true),
      ),
    ],
  );
}

class _RadioGroupDemo extends StatefulWidget {
  const _RadioGroupDemo();
  @override
  State<_RadioGroupDemo> createState() => _RadioGroupDemoState();
}

class _RadioGroupDemoState extends State<_RadioGroupDemo> {
  String shipping = 'standard', plan = 'basic';
  @override
  Widget build(BuildContext c) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heading(c, 'Shipping options'),
      SpanRadioGroup<String>(
        value: shipping,
        variant: SpanControlVariant.secondary,
        indicatorAtStart: true,
        options: const [
          SpanRadioOption(
            'standard',
            'Standard shipping',
            description: 'Arrives in 5–7 business days',
          ),
          SpanRadioOption(
            'express',
            'Express shipping',
            description: 'Arrives in 2–3 business days',
          ),
          SpanRadioOption(
            'overnight',
            'Overnight shipping',
            description: 'Next business day',
          ),
        ],
        onValueChange: (v) => setState(() => shipping = v),
      ),
      _heading(c, 'States'),
      SpanRadioGroup<String>(
        value: plan,
        variant: SpanControlVariant.secondary,
        isInvalid: plan == 'enterprise',
        options: const [
          SpanRadioOption('basic', 'Basic', isInvalid: false),
          SpanRadioOption('enterprise', 'Enterprise'),
          SpanRadioOption('pro', 'Pro', isDisabled: true),
        ],
        onValueChange: (v) => setState(() => plan = v),
      ),
    ],
  );
}

class _SwitchDemo extends StatefulWidget {
  const _SwitchDemo();
  @override
  State<_SwitchDemo> createState() => _SwitchDemoState();
}

class _SwitchDemoState extends State<_SwitchDemo> {
  bool notifications = true, wifi = false, custom = true;
  @override
  Widget build(BuildContext c) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heading(c, 'Basic usage'),
      _row(
        c,
        'Push notifications',
        SpanSwitch(
          label: 'Push notifications',
          isSelected: notifications,
          onSelectedChange: (v) => setState(() => notifications = v),
        ),
        description: 'Receive alerts for updates.',
      ),
      _row(
        c,
        'Wi-Fi',
        SpanSwitch(
          label: 'Wi-Fi',
          isSelected: wifi,
          onSelectedChange: (v) => setState(() => wifi = v),
        ),
      ),
      _heading(c, 'States'),
      _row(
        c,
        'Disabled on',
        const SpanSwitch(
          isSelected: true,
          isDisabled: true,
          label: 'Disabled on',
        ),
      ),
      _row(
        c,
        'Disabled off',
        const SpanSwitch(
          isSelected: false,
          isDisabled: true,
          label: 'Disabled off',
        ),
      ),
      _heading(c, 'Custom styles'),
      _row(
        c,
        'Appearance',
        SpanSwitch(
          label: 'Appearance',
          isSelected: custom,
          thumb: Icon(
            custom ? Icons.sunny : Icons.nights_stay,
            size: 12,
            color: SpanTokens.of(c).accent,
          ),
          onSelectedChange: (v) => setState(() => custom = v),
        ),
      ),
    ],
  );
}

class _SliderDemo extends StatelessWidget {
  const _SliderDemo();
  @override
  Widget build(BuildContext c) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heading(c, 'Basic'),
      const SpanSlider(label: 'Volume', defaultValue: 30),
      _heading(c, 'Vertical'),
      const Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          SpanSlider(defaultValue: 30, orientation: Axis.vertical),
          SpanSlider(defaultValue: 50, orientation: Axis.vertical),
          SpanSlider(defaultValue: 70, orientation: Axis.vertical),
        ],
      ),
      _heading(c, 'Range'),
      SpanSlider(
        label: 'Discount',
        defaultValues: const [.2, .75],
        minValue: 0,
        maxValue: 1,
        step: .01,
        formatValue: (v) => '${(v * 100).round()}%',
      ),
      const SizedBox(height: 16),
      SpanSlider(
        label: 'Price',
        defaultValues: const [200, 800],
        maxValue: 1000,
        step: 50,
        formatValue: (v) => '\$${v.round()}',
      ),
      const SizedBox(height: 16),
      const SpanSlider(
        label: 'Age',
        defaultValues: [25, 45],
        minValue: 18,
        maxValue: 65,
      ),
      _heading(c, 'Disabled'),
      const SpanSlider(defaultValue: 40, isDisabled: true, label: 'Volume'),
    ],
  );
}

class _SelectDemo extends StatefulWidget {
  const _SelectDemo();
  @override
  State<_SelectDemo> createState() => _SelectDemoState();
}

class _SelectDemoState extends State<_SelectDemo> {
  String? single, bottom, dialog;
  List<String> states = [];
  static const opts = [
    SpanSelectOption('ca', 'California'),
    SpanSelectOption('ny', 'New York'),
    SpanSelectOption('tx', 'Texas'),
    SpanSelectOption('wa', 'Washington'),
    SpanSelectOption('fl', 'Florida'),
  ];
  static const countries = [
    SpanSelectOption('us', 'United States', description: 'North America'),
    SpanSelectOption('in', 'India', description: 'Asia'),
    SpanSelectOption('de', 'Germany', description: 'Europe'),
  ];
  @override
  Widget build(BuildContext c) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heading(c, 'Single select'),
      SpanSelect<String>(
        options: opts,
        value: single,
        onValueChange: (v) => setState(() => single = v),
        placeholder: 'Select a state',
        listLabel: 'States',
      ),
      _heading(c, 'Multiple select'),
      SpanSelect<String>(
        options: opts,
        values: states,
        onValuesChange: (v) => setState(() => states = v),
        selectionModeMultiple: true,
        placeholder: 'Select states',
        listLabel: 'States',
      ),
      _heading(c, 'Presentation'),
      SpanSelect<String>(
        options: countries,
        value: bottom,
        onValueChange: (v) => setState(() => bottom = v),
        presentation: SpanSelectPresentation.bottomSheet,
        placeholder: 'Bottom sheet',
      ),
      const SizedBox(height: 12),
      SpanSelect<String>(
        options: countries,
        value: dialog,
        onValueChange: (v) => setState(() => dialog = v),
        presentation: SpanSelectPresentation.dialog,
        placeholder: 'Dialog',
      ),
      _heading(c, 'Disabled'),
      const SpanSelect<String>(
        options: opts,
        isDisabled: true,
        placeholder: 'Disabled',
      ),
    ],
  );
}

class _TabsDemo extends StatefulWidget {
  const _TabsDemo();
  @override
  State<_TabsDemo> createState() => _TabsDemoState();
}

class _TabsDemoState extends State<_TabsDemo> {
  String primary = 'general', secondary = 'appearance';
  bool sidebar = true, status = false;
  List<SpanTab<String>> _tabs(BuildContext c) => [
    SpanTab(
      'general',
      'General',
      Column(
        children: [
          _row(
            c,
            'Show sidebar',
            SpanSwitch(
              isSelected: sidebar,
              onSelectedChange: (v) => setState(() => sidebar = v),
            ),
          ),
          _row(
            c,
            'Show status bar',
            SpanCheckbox(
              isSelected: status,
              onSelectedChange: (v) => setState(() => status = v),
            ),
          ),
        ],
      ),
    ),
    const SpanTab(
      'appearance',
      'Appearance',
      Padding(
        padding: EdgeInsets.all(16),
        child: Text('Customize your appearance.'),
      ),
    ),
    const SpanTab(
      'notifications',
      'Notifications',
      Padding(
        padding: EdgeInsets.all(16),
        child: Text('Manage account activity and mentions.'),
      ),
    ),
    const SpanTab(
      'profile',
      'Profile',
      Padding(padding: EdgeInsets.all(16), child: Text('Update your profile.')),
    ),
  ];
  @override
  Widget build(BuildContext c) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heading(c, 'Primary'),
      SpanTabs<String>(
        value: primary,
        tabs: _tabs(c),
        onValueChange: (v) => setState(() => primary = v),
      ),
      _heading(c, 'Secondary'),
      SpanTabs<String>(
        value: secondary,
        tabs: _tabs(c),
        variant: SpanControlVariant.secondary,
        onValueChange: (v) => setState(() => secondary = v),
      ),
    ],
  );
}
