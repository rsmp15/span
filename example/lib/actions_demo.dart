import 'package:flutter/material.dart';
import 'package:heroui_flutter/src/actions.dart';
import 'package:heroui_flutter/src/tokens.dart';

Map<String, WidgetBuilder> actionsDemos() => {
  'button': (_) => const _ButtonDemo(),
  'close-button': (_) => const _CloseDemo(),
  'link-button': (_) => const _LinkDemo(),
  'pressable-feedback': (_) => const _FeedbackDemo(),
  'avatar': (_) => const _AvatarDemo(),
  'chip': (_) => const _ChipDemo(),
  'tag-group': (_) => const _TagDemo(),
  'text': (_) => const _TextDemo(),
  'description': (_) => const _DescriptionDemo(),
};

Widget _section(String title, Widget child) => Padding(
  padding: const EdgeInsets.only(bottom: 24),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      HeroText(title, type: HeroTextType.h5),
      const SizedBox(height: 12),
      child,
    ],
  ),
);
Widget _wrap(List<Widget> children) => Wrap(
  spacing: 8,
  runSpacing: 12,
  crossAxisAlignment: WrapCrossAlignment.center,
  children: children,
);
String _label(Enum value) =>
    value.name[0].toUpperCase() + value.name.substring(1);

class _ButtonDemo extends StatefulWidget {
  const _ButtonDemo();
  @override
  State<_ButtonDemo> createState() => _ButtonDemoState();
}

class _ButtonDemoState extends State<_ButtonDemo> {
  int _presses = 0;
  void _press() => setState(() => _presses++);
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _section(
        'Sizes',
        _wrap([
          for (final size in HeroActionSize.values)
            HeroButton(
              size: size,
              label: switch (size) {
                HeroActionSize.sm => 'Small Button',
                HeroActionSize.md => 'Medium Button',
                _ => 'Large Button',
              },
              onPressed: _press,
            ),
        ]),
      ),
      _section(
        'Variants',
        _wrap([
          for (final variant in HeroButtonVariant.values)
            HeroButton(
              variant: variant,
              label: variant == HeroButtonVariant.dangerSoft
                  ? 'Danger Soft'
                  : _label(variant),
              onPressed: _press,
            ),
        ]),
      ),
      _section(
        'Disabled',
        _wrap([
          HeroButton(
            label: 'Loading',
            leading: const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            disabled: true,
            onPressed: _press,
          ),
          HeroButton(
            label: 'Access Denied',
            variant: HeroButtonVariant.tertiary,
            disabled: true,
            onPressed: _press,
          ),
        ]),
      ),
      _section(
        'Full width',
        HeroButton(
          label: 'Full Width Button',
          fullWidth: true,
          onPressed: _press,
        ),
      ),
      _section(
        'Icons',
        _wrap([
          HeroButton(
            label: 'Add Member',
            leading: const Icon(Icons.person_add),
            onPressed: _press,
          ),
          HeroButton(
            label: 'Download',
            variant: HeroButtonVariant.secondary,
            leading: const Icon(Icons.download),
            onPressed: _press,
          ),
          HeroButton(
            label: 'Delete',
            variant: HeroButtonVariant.danger,
            leading: const Icon(Icons.delete_outline),
            onPressed: _press,
          ),
          HeroButton(
            child: const Icon(Icons.add),
            isIconOnly: true,
            size: HeroActionSize.sm,
            semanticLabel: 'Add',
            onPressed: _press,
          ),
        ]),
      ),
      _section(
        'Press feedback',
        _wrap([
          for (final f in HeroFeedbackVariant.values)
            HeroButton(label: _label(f), feedbackVariant: f, onPressed: _press),
        ]),
      ),
      HeroDescription('Pressed: $_presses'),
    ],
  );
}

class _CloseDemo extends StatefulWidget {
  const _CloseDemo();
  @override
  State<_CloseDemo> createState() => _CloseDemoState();
}

class _CloseDemoState extends State<_CloseDemo> {
  bool visible = true;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _section(
        'Default & disabled',
        _wrap([
          HeroCloseButton(onPressed: () => setState(() => visible = false)),
          const HeroCloseButton(disabled: true),
          HeroCloseButton(
            iconSize: 22,
            iconColor: HeroTokens.of(context).danger,
            onPressed: () => setState(() => visible = false),
          ),
        ]),
      ),
      if (visible)
        Row(
          children: [
            const Expanded(child: HeroText('Dismissible message')),
            HeroCloseButton(onPressed: () => setState(() => visible = false)),
          ],
        ),
      HeroButton(
        label: visible ? 'Close message' : 'Restore message',
        onPressed: () => setState(() => visible = !visible),
      ),
    ],
  );
}

class _LinkDemo extends StatefulWidget {
  const _LinkDemo();
  @override
  State<_LinkDemo> createState() => _LinkDemoState();
}

class _LinkDemoState extends State<_LinkDemo> {
  String message = 'No link selected';
  bool agreed = false;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _section(
        'Inline links',
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
          children: [
            const HeroText('I agree to the', type: HeroTextType.bodySm),
            HeroLinkButton(
              label: 'Terms',
              underline: true,
              color: HeroTokens.of(context).accent,
              onPressed: () => setState(() => message = 'Terms selected'),
            ),
            const HeroText('and', type: HeroTextType.bodySm),
            HeroLinkButton(
              label: 'Privacy Policy',
              underline: true,
              color: HeroTokens.of(context).accent,
              onPressed: () =>
                  setState(() => message = 'Privacy Policy selected'),
            ),
          ],
        ),
      ),
      CheckboxListTile(
        value: agreed,
        onChanged: (v) => setState(() => agreed = v ?? false),
        title: const Text('I agree'),
      ),
      HeroButton(
        label: 'Sign up',
        disabled: !agreed,
        onPressed: () => setState(() => message = 'Signed up'),
      ),
      const SizedBox(height: 8),
      HeroDescription(message),
    ],
  );
}

class _FeedbackDemo extends StatefulWidget {
  const _FeedbackDemo();
  @override
  State<_FeedbackDemo> createState() => _FeedbackDemoState();
}

class _FeedbackDemoState extends State<_FeedbackDemo> {
  int count = 0;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _section(
        'Press feedback',
        Column(
          children: [
            for (final variant in HeroFeedbackVariant.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: HeroPressableFeedback(
                  variant: variant,
                  onPressed: () => setState(() => count++),
                  child: Ink(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: HeroTokens.of(context).surface,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.touch_app_outlined),
                        const SizedBox(width: 12),
                        Expanded(child: Text(variant.name)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      HeroDescription('Pressed: $count'),
    ],
  );
}

class _AvatarDemo extends StatelessWidget {
  const _AvatarDemo();
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _section(
        'Sizes',
        _wrap([
          const HeroAvatar(size: HeroActionSize.sm),
          const HeroAvatar(fallback: 'MD'),
          const HeroAvatar(size: HeroActionSize.lg, fallback: 'LG'),
        ]),
      ),
      for (final variant in HeroAvatarVariant.values)
        _section(
          _label(variant),
          _wrap([
            for (final color in HeroActionColor.values)
              HeroAvatar(
                variant: variant,
                color: color,
                fallback: switch (color) {
                  HeroActionColor.accent => 'AC',
                  HeroActionColor.neutral => 'DF',
                  HeroActionColor.success => 'SC',
                  HeroActionColor.warning => 'WR',
                  _ => 'DG',
                },
              ),
          ]),
        ),
    ],
  );
}

class _ChipDemo extends StatelessWidget {
  const _ChipDemo();
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _section(
        'Sizes',
        _wrap([
          const HeroChip(label: 'Small', size: HeroActionSize.sm),
          const HeroChip(label: 'Medium'),
          const HeroChip(label: 'Large', size: HeroActionSize.lg),
        ]),
      ),
      for (final variant in HeroChipVariant.values)
        _section(
          _label(variant),
          _wrap([
            for (final color in HeroActionColor.values)
              HeroChip(
                label: color == HeroActionColor.neutral
                    ? 'Default'
                    : _label(color),
                variant: variant,
                color: color,
              ),
          ]),
        ),
      _section(
        'Icons',
        _wrap([
          const HeroChip(
            label: 'Featured',
            leading: Icon(Icons.star_outline),
            variant: HeroChipVariant.tertiary,
          ),
          const HeroChip(
            label: 'New',
            color: HeroActionColor.success,
            variant: HeroChipVariant.secondary,
          ),
          const HeroChip(
            label: 'Premium',
            color: HeroActionColor.warning,
            variant: HeroChipVariant.soft,
          ),
        ]),
      ),
    ],
  );
}

class _TagDemo extends StatefulWidget {
  const _TagDemo();
  @override
  State<_TagDemo> createState() => _TagDemoState();
}

class _TagDemoState extends State<_TagDemo> {
  final tags = const [
    HeroTag('news', 'News'),
    HeroTag('travel', 'Travel'),
    HeroTag('gaming', 'Gaming'),
  ];
  Set<String> selected = {'news'};
  Set<String> multiple = {'gaming'};
  List<HeroTag> removable = [
    const HeroTag('news', 'News'),
    const HeroTag('travel', 'Travel'),
    const HeroTag('gaming', 'Gaming'),
  ];
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _section(
        'Single selection',
        HeroTagGroup(
          tags: tags,
          mode: HeroTagSelectionMode.single,
          selected: selected,
          onSelectionChanged: (v) => setState(() => selected = v),
        ),
      ),
      _section(
        'Surface · multiple selection',
        HeroTagGroup(
          tags: tags,
          variant: HeroTagVariant.surface,
          selected: multiple,
          onSelectionChanged: (v) => setState(() => multiple = v),
        ),
      ),
      for (final size in HeroActionSize.values)
        _section(
          _label(size),
          HeroTagGroup(
            tags: tags,
            size: size,
            selected: selected,
            onSelectionChanged: (v) => setState(() => selected = v),
          ),
        ),
      _section(
        'Removable',
        HeroTagGroup(
          tags: removable,
          onRemove: (id) =>
              setState(() => removable.removeWhere((t) => t.id == id)),
        ),
      ),
      HeroButton(
        label: 'Reset',
        variant: HeroButtonVariant.secondary,
        onPressed: () => setState(() => removable = [...tags]),
      ),
    ],
  );
}

class _TextDemo extends StatelessWidget {
  const _TextDemo();
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _section(
        'Typography',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final type in HeroTextType.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: HeroText(
                  type == HeroTextType.code
                      ? 'const message = "Hello";'
                      : _label(type),
                  type: type,
                ),
              ),
          ],
        ),
      ),
      _section(
        'Text colors & weights',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const HeroText('Muted text', muted: true),
            for (final weight in [
              FontWeight.w400,
              FontWeight.w500,
              FontWeight.w600,
              FontWeight.w700,
            ])
              HeroText('Weight ${weight.value}', weight: weight),
          ],
        ),
      ),
      _section(
        'Alignment',
        const Column(
          children: [
            SizedBox(
              width: double.infinity,
              child: HeroText('Centered', align: TextAlign.center),
            ),
            SizedBox(
              width: double.infinity,
              child: HeroText('End aligned', align: TextAlign.end),
            ),
          ],
        ),
      ),
    ],
  );
}

class _DescriptionDemo extends StatefulWidget {
  const _DescriptionDemo();
  @override
  State<_DescriptionDemo> createState() => _DescriptionDemoState();
}

class _DescriptionDemoState extends State<_DescriptionDemo> {
  String value = '';
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _section(
        'Email',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(hintText: 'Email'),
              onChanged: (v) => setState(() => value = v),
            ),
            HeroDescription(
              value.isNotEmpty && !value.contains('@')
                  ? 'Enter a valid email address.'
                  : 'We’ll never share your email.',
              isInsideField: true,
              isInvalid: value.isNotEmpty && !value.contains('@'),
            ),
          ],
        ),
      ),
      _section(
        'States',
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            HeroDescription('This field is optional.'),
            HeroDescription('Invalid password.', isInvalid: true),
            HeroDescription('Disabled field.', isDisabled: true),
          ],
        ),
      ),
    ],
  );
}
