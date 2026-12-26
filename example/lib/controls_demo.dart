import 'package:flutter/material.dart';
import 'package:heroui_flutter/src/controls.dart';
import 'package:heroui_flutter/src/tokens.dart';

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
      color: HeroTokens.of(c).foreground,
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
                color: HeroTokens.of(c).foreground,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (description != null)
              Text(
                description,
                style: TextStyle(fontSize: 14, color: HeroTokens.of(c).muted),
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
        HeroCheckbox(
          label: 'Receive notifications',
          isSelected: normal,
          onSelectedChange: (v) => setState(() => normal = v),
        ),
        description: 'Stay up to date with news and updates.',
      ),
      _row(
        c,
        'Accept terms',
        HeroCheckbox(
          label: 'Accept terms',
          variant: HeroControlVariant.secondary,
          isSelected: secondary,
          onSelectedChange: (v) => setState(() => secondary = v),
        ),
      ),
      _heading(c, 'States'),
      _row(
        c,
        'Invalid',
        HeroCheckbox(
          label: 'Invalid',
          isSelected: invalid,
          isInvalid: true,
          onSelectedChange: (v) => setState(() => invalid = v),
        ),
      ),
      _row(
        c,
        'Disabled',
        const HeroCheckbox(
          label: 'Disabled',
          isSelected: true,
          isDisabled: true,
        ),
      ),
      _heading(c, 'Custom indicator'),
      _row(
        c,
        'Favorite',
        HeroCheckbox(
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
        HeroRadio(
          label: 'Primary',
          isSelected: normal,
          onSelectedChange: (v) => setState(() => normal = v),
        ),
      ),
      _row(
        c,
        'Secondary',
        HeroRadio(
          label: 'Secondary',
          isSelected: secondary,
          variant: HeroControlVariant.secondary,
          onSelectedChange: (v) => setState(() => secondary = v),
        ),
      ),
      _heading(c, 'States'),
      _row(
        c,
        'Invalid',
        HeroRadio(
          label: 'Invalid',
          isSelected: invalid,
          isInvalid: true,
          onSelectedChange: (v) => setState(() => invalid = v),
        ),
      ),
      _row(
        c,
        'Disabled',
        const HeroRadio(label: 'Disabled', isSelected: true, isDisabled: true),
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
      HeroRadioGroup<String>(
        value: shipping,
        variant: HeroControlVariant.secondary,
        indicatorAtStart: true,
        options: const [
          HeroRadioOption(
            'standard',
            'Standard shipping',
            description: 'Arrives in 5–7 business days',
          ),
          HeroRadioOption(
            'express',
            'Express shipping',
            description: 'Arrives in 2–3 business days',
          ),
          HeroRadioOption(
            'overnight',
            'Overnight shipping',
            description: 'Next business day',
          ),
        ],
        onValueChange: (v) => setState(() => shipping = v),
      ),
      _heading(c, 'States'),
      HeroRadioGroup<String>(
        value: plan,
        variant: HeroControlVariant.secondary,
        isInvalid: plan == 'enterprise',
        options: const [
          HeroRadioOption('basic', 'Basic', isInvalid: false),
          HeroRadioOption('enterprise', 'Enterprise'),
          HeroRadioOption('pro', 'Pro', isDisabled: true),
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
        HeroSwitch(
          label: 'Push notifications',
          isSelected: notifications,
          onSelectedChange: (v) => setState(() => notifications = v),
        ),
        description: 'Receive alerts for updates.',
      ),
      _row(
        c,
        'Wi-Fi',
        HeroSwitch(
          label: 'Wi-Fi',
          isSelected: wifi,
          onSelectedChange: (v) => setState(() => wifi = v),
        ),
      ),
      _heading(c, 'States'),
      _row(
        c,
        'Disabled on',
        const HeroSwitch(
          isSelected: true,
          isDisabled: true,
          label: 'Disabled on',
        ),
      ),
      _row(
        c,
        'Disabled off',
        const HeroSwitch(
          isSelected: false,
          isDisabled: true,
          label: 'Disabled off',
        ),
      ),
      _heading(c, 'Custom styles'),
      _row(
        c,
        'Appearance',
        HeroSwitch(
          label: 'Appearance',
          isSelected: custom,
          thumb: Icon(
            custom ? Icons.sunny : Icons.nights_stay,
            size: 12,
            color: HeroTokens.of(c).accent,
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
      const HeroSlider(label: 'Volume', defaultValue: 30),
      _heading(c, 'Vertical'),
      const Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          HeroSlider(defaultValue: 30, orientation: Axis.vertical),
          HeroSlider(defaultValue: 50, orientation: Axis.vertical),
          HeroSlider(defaultValue: 70, orientation: Axis.vertical),
        ],
      ),
      _heading(c, 'Range'),
      HeroSlider(
        label: 'Discount',
        defaultValues: const [.2, .75],
        minValue: 0,
        maxValue: 1,
        step: .01,
        formatValue: (v) => '${(v * 100).round()}%',
      ),
      const SizedBox(height: 16),
      HeroSlider(
        label: 'Price',
        defaultValues: const [200, 800],
        maxValue: 1000,
        step: 50,
        formatValue: (v) => '\$${v.round()}',
      ),
      const SizedBox(height: 16),
      const HeroSlider(
        label: 'Age',
        defaultValues: [25, 45],
        minValue: 18,
        maxValue: 65,
      ),
      _heading(c, 'Disabled'),
      const HeroSlider(defaultValue: 40, isDisabled: true, label: 'Volume'),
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
    HeroSelectOption('ca', 'California'),
    HeroSelectOption('ny', 'New York'),
    HeroSelectOption('tx', 'Texas'),
    HeroSelectOption('wa', 'Washington'),
    HeroSelectOption('fl', 'Florida'),
  ];
  static const countries = [
    HeroSelectOption('us', 'United States', description: 'North America'),
    HeroSelectOption('in', 'India', description: 'Asia'),
    HeroSelectOption('de', 'Germany', description: 'Europe'),
  ];
  @override
  Widget build(BuildContext c) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heading(c, 'Single select'),
      HeroSelect<String>(
        options: opts,
        value: single,
        onValueChange: (v) => setState(() => single = v),
        placeholder: 'Select a state',
        listLabel: 'States',
      ),
      _heading(c, 'Multiple select'),
      HeroSelect<String>(
        options: opts,
        values: states,
        onValuesChange: (v) => setState(() => states = v),
        selectionModeMultiple: true,
        placeholder: 'Select states',
        listLabel: 'States',
      ),
      _heading(c, 'Presentation'),
      HeroSelect<String>(
        options: countries,
        value: bottom,
        onValueChange: (v) => setState(() => bottom = v),
        presentation: HeroSelectPresentation.bottomSheet,
        placeholder: 'Bottom sheet',
      ),
      const SizedBox(height: 12),
      HeroSelect<String>(
        options: countries,
        value: dialog,
        onValueChange: (v) => setState(() => dialog = v),
        presentation: HeroSelectPresentation.dialog,
        placeholder: 'Dialog',
      ),
      _heading(c, 'Disabled'),
      const HeroSelect<String>(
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
  List<HeroTab<String>> _tabs(BuildContext c) => [
    HeroTab(
      'general',
      'General',
      Column(
        children: [
          _row(
            c,
            'Show sidebar',
            HeroSwitch(
              isSelected: sidebar,
              onSelectedChange: (v) => setState(() => sidebar = v),
            ),
          ),
          _row(
            c,
            'Show status bar',
            HeroCheckbox(
              isSelected: status,
              onSelectedChange: (v) => setState(() => status = v),
            ),
          ),
        ],
      ),
    ),
    const HeroTab(
      'appearance',
      'Appearance',
      Padding(
        padding: EdgeInsets.all(16),
        child: Text('Customize your appearance.'),
      ),
    ),
    const HeroTab(
      'notifications',
      'Notifications',
      Padding(
        padding: EdgeInsets.all(16),
        child: Text('Manage account activity and mentions.'),
      ),
    ),
    const HeroTab(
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
      HeroTabs<String>(
        value: primary,
        tabs: _tabs(c),
        onValueChange: (v) => setState(() => primary = v),
      ),
      _heading(c, 'Secondary'),
      HeroTabs<String>(
        value: secondary,
        tabs: _tabs(c),
        variant: HeroControlVariant.secondary,
        onValueChange: (v) => setState(() => secondary = v),
      ),
    ],
  );
}
