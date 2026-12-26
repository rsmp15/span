import 'package:flutter/material.dart';
import 'package:spankit/spankit.dart';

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
      SpanText(title, type: SpanTextType.h5),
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
          for (final size in SpanActionSize.values)
            SpanButton(
              size: size,
              label: switch (size) {
                SpanActionSize.sm => 'Small Button',
                SpanActionSize.md => 'Medium Button',
                _ => 'Large Button',
              },
              onPressed: _press,
            ),
        ]),
      ),
      _section(
        'Variants',
        _wrap([
          for (final variant in SpanButtonVariant.values)
            SpanButton(
              variant: variant,
              label: variant == SpanButtonVariant.dangerSoft
                  ? 'Danger Soft'
                  : _label(variant),
              onPressed: _press,
            ),
        ]),
      ),
      _section(
        'Disabled',
        _wrap([
          SpanButton(
            label: 'Loading',
            leading: const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            disabled: true,
            onPressed: _press,
          ),
          SpanButton(
            label: 'Access Denied',
            variant: SpanButtonVariant.tertiary,
            disabled: true,
            onPressed: _press,
          ),
        ]),
      ),
      _section(
        'Full width',
        SpanButton(
          label: 'Full Width Button',
          fullWidth: true,
          onPressed: _press,
        ),
      ),
      _section(
        'Icons',
        _wrap([
          SpanButton(
            label: 'Add Member',
            leading: const Icon(Icons.person_add),
            onPressed: _press,
          ),
          SpanButton(
            label: 'Download',
            variant: SpanButtonVariant.secondary,
            leading: const Icon(Icons.download),
            onPressed: _press,
          ),
          SpanButton(
            label: 'Delete',
            variant: SpanButtonVariant.danger,
            leading: const Icon(Icons.delete_outline),
            onPressed: _press,
          ),
          SpanButton(
            child: const Icon(Icons.add),
            isIconOnly: true,
            size: SpanActionSize.sm,
            semanticLabel: 'Add',
            onPressed: _press,
          ),
        ]),
      ),
      _section(
        'Press feedback',
        _wrap([
          for (final f in SpanFeedbackVariant.values)
            SpanButton(label: _label(f), feedbackVariant: f, onPressed: _press),
        ]),
      ),
      SpanDescription('Pressed: $_presses'),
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
          SpanCloseButton(onPressed: () => setState(() => visible = false)),
          const SpanCloseButton(disabled: true),
          SpanCloseButton(
            iconSize: 22,
            iconColor: SpanTokens.of(context).danger,
            onPressed: () => setState(() => visible = false),
          ),
        ]),
      ),
      if (visible)
        Row(
          children: [
            const Expanded(child: SpanText('Dismissible message')),
            SpanCloseButton(onPressed: () => setState(() => visible = false)),
          ],
        ),
      SpanButton(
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
            const SpanText('I agree to the', type: SpanTextType.bodySm),
            SpanLinkButton(
              label: 'Terms',
              underline: true,
              color: SpanTokens.of(context).accent,
              onPressed: () => setState(() => message = 'Terms selected'),
            ),
            const SpanText('and', type: SpanTextType.bodySm),
            SpanLinkButton(
              label: 'Privacy Policy',
              underline: true,
              color: SpanTokens.of(context).accent,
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
      SpanButton(
        label: 'Sign up',
        disabled: !agreed,
        onPressed: () => setState(() => message = 'Signed up'),
      ),
      const SizedBox(height: 8),
      SpanDescription(message),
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
            for (final variant in SpanFeedbackVariant.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SpanPressableFeedback(
                  variant: variant,
                  onPressed: () => setState(() => count++),
                  child: Ink(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: SpanTokens.of(context).surface,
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
      SpanDescription('Pressed: $count'),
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
          const SpanAvatar(size: SpanActionSize.sm),
          const SpanAvatar(fallback: 'MD'),
          const SpanAvatar(size: SpanActionSize.lg, fallback: 'LG'),
        ]),
      ),
      for (final variant in SpanAvatarVariant.values)
        _section(
          _label(variant),
          _wrap([
            for (final color in SpanActionColor.values)
              SpanAvatar(
                variant: variant,
                color: color,
                fallback: switch (color) {
                  SpanActionColor.accent => 'AC',
                  SpanActionColor.neutral => 'DF',
                  SpanActionColor.success => 'SC',
                  SpanActionColor.warning => 'WR',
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
          const SpanChip(label: 'Small', size: SpanActionSize.sm),
          const SpanChip(label: 'Medium'),
          const SpanChip(label: 'Large', size: SpanActionSize.lg),
        ]),
      ),
      for (final variant in SpanChipVariant.values)
        _section(
          _label(variant),
          _wrap([
            for (final color in SpanActionColor.values)
              SpanChip(
                label: color == SpanActionColor.neutral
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
          const SpanChip(
            label: 'Featured',
            leading: Icon(Icons.star_outline),
            variant: SpanChipVariant.tertiary,
          ),
          const SpanChip(
            label: 'New',
            color: SpanActionColor.success,
            variant: SpanChipVariant.secondary,
          ),
          const SpanChip(
            label: 'Premium',
            color: SpanActionColor.warning,
            variant: SpanChipVariant.soft,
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
    SpanTag('news', 'News'),
    SpanTag('travel', 'Travel'),
    SpanTag('gaming', 'Gaming'),
  ];
  Set<String> selected = {'news'};
  Set<String> multiple = {'gaming'};
  List<SpanTag> removable = [
    const SpanTag('news', 'News'),
    const SpanTag('travel', 'Travel'),
    const SpanTag('gaming', 'Gaming'),
  ];
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _section(
        'Single selection',
        SpanTagGroup(
          tags: tags,
          mode: SpanTagSelectionMode.single,
          selected: selected,
          onSelectionChanged: (v) => setState(() => selected = v),
        ),
      ),
      _section(
        'Surface · multiple selection',
        SpanTagGroup(
          tags: tags,
          variant: SpanTagVariant.surface,
          selected: multiple,
          onSelectionChanged: (v) => setState(() => multiple = v),
        ),
      ),
      for (final size in SpanActionSize.values)
        _section(
          _label(size),
          SpanTagGroup(
            tags: tags,
            size: size,
            selected: selected,
            onSelectionChanged: (v) => setState(() => selected = v),
          ),
        ),
      _section(
        'Removable',
        SpanTagGroup(
          tags: removable,
          onRemove: (id) =>
              setState(() => removable.removeWhere((t) => t.id == id)),
        ),
      ),
      SpanButton(
        label: 'Reset',
        variant: SpanButtonVariant.secondary,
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
            for (final type in SpanTextType.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SpanText(
                  type == SpanTextType.code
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
            const SpanText('Muted text', muted: true),
            for (final weight in [
              FontWeight.w400,
              FontWeight.w500,
              FontWeight.w600,
              FontWeight.w700,
            ])
              SpanText('Weight ${weight.value}', weight: weight),
          ],
        ),
      ),
      _section(
        'Alignment',
        const Column(
          children: [
            SizedBox(
              width: double.infinity,
              child: SpanText('Centered', align: TextAlign.center),
            ),
            SizedBox(
              width: double.infinity,
              child: SpanText('End aligned', align: TextAlign.end),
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
            SpanDescription(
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
            SpanDescription('This field is optional.'),
            SpanDescription('Invalid password.', isInvalid: true),
            SpanDescription('Disabled field.', isDisabled: true),
          ],
        ),
      ),
    ],
  );
}
