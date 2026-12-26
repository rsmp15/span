import 'package:flutter/material.dart';
import 'package:spankit/spankit.dart';

Widget _column(List<Widget> children) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  mainAxisSize: MainAxisSize.min,
  children: [
    for (var i = 0; i < children.length; i++) ...[
      if (i > 0) const SizedBox(height: 16),
      children[i],
    ],
  ],
);
Widget _caption(String text) => Text(
  text,
  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
);
Map<String, WidgetBuilder> containersDemos() => {
  'accordion': (context) => _column([
    _caption('Single selection'),
    SpanAccordion(
      defaultValues: const {'shipping'},
      items: [
        SpanAccordionItem(
          value: 'shipping',
          title: const Text('Shipping'),
          prefix: const Icon(Icons.local_shipping_outlined, size: 16),
          content: Text(
            'Your order ships within 2–3 business days.',
            style: TextStyle(color: SpanTokens.of(context).muted),
          ),
        ),
        const SpanAccordionItem(
          value: 'returns',
          title: Text('Returns'),
          content: Text('Returns accepted within 30 days.'),
        ),
        const SpanAccordionItem(
          value: 'disabled',
          title: Text('Disabled'),
          content: Text('Unavailable'),
          disabled: true,
        ),
      ],
    ),
    _caption('Surface · multiple selection'),
    SpanAccordion(
      variant: SpanAccordionVariant.surface,
      multiple: true,
      items: [
        const SpanAccordionItem(
          value: '1',
          title: Text('Shipping'),
          content: Text('Delivery information'),
        ),
        const SpanAccordionItem(
          value: '2',
          title: Text('Returns'),
          content: Text('Return policy'),
        ),
      ],
    ),
  ]),
  'card': (context) => _column([
    SpanCard(
      gap: 16,
      body: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            r'$450',
            style: TextStyle(
              color: Color(0xfff472b6),
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
          SpanCardTitle('Living room Sofa'),
          SizedBox(height: 8),
          SpanCardDescription(
            'This sofa is perfect for modern tropical spaces, baroque inspired spaces.',
          ),
        ],
      ),
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton(
            onPressed: () =>
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('Buy now'))),
            child: const Text('Buy now'),
          ),
          TextButton(
            onPressed: () => ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text('Added to cart'))),
            child: const Text('Add to cart'),
          ),
        ],
      ),
    ),
    for (final variant in SpanSurfaceVariant.values)
      SpanCard(
        variant: variant,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SpanCardTitle(variant.name),
            const SpanCardDescription('A flexible card body.'),
          ],
        ),
      ),
  ]),
  'list-group': (context) => _column([
    _caption('Account'),
    SpanListGroup(
      dividers: true,
      children: [
        SpanListGroupItem(
          title: 'Personal Info',
          description: 'Name, email, phone number',
          prefix: const Icon(Icons.person_outline, size: 20),
          onTap: () =>
              ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('Personal Info'))),
        ),
        SpanListGroupItem(
          title: 'Payment Methods',
          description: 'Visa ending in 4829',
          prefix: const Icon(Icons.credit_card, size: 20),
          onTap: () => ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Payment Methods'))),
        ),
      ],
    ),
    _caption('Preferences'),
    const SpanListGroup(
      dividers: true,
      children: [
        SpanListGroupItem(
          title: 'Appearance',
          description: 'Theme, font size, display',
          prefix: Icon(Icons.palette_outlined, size: 20),
        ),
        SpanListGroupItem(
          title: 'Notifications',
          prefix: Icon(Icons.notifications_outlined, size: 20),
          enabled: false,
        ),
      ],
    ),
  ]),
  'surface': (context) => _column([
    for (final variant in SpanSurfaceVariant.values)
      SpanSurface(
        variant: variant,
        border: variant == SpanSurfaceVariant.transparent
            ? Border.all(color: SpanTokens.of(context).border)
            : null,
        child: _column([
          const Text(
            'Surface Content',
            style: TextStyle(fontWeight: FontWeight.w500),
          ),
          Text(
            'This is a ${variant.name} surface variant.',
            style: TextStyle(color: SpanTokens.of(context).muted),
          ),
        ]),
      ),
    const SpanSurface(
      child: SpanSurface(
        variant: SpanSurfaceVariant.secondary,
        child: SpanSurface(
          variant: SpanSurfaceVariant.tertiary,
          child: Text('Nested surfaces'),
        ),
      ),
    ),
  ]),
  'separator': (context) => _column([
    SpanSurface(
      variant: SpanSurfaceVariant.secondary,
      child: _column([
        const Text(
          'SpanKit',
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
        const Text('A modern React Native component library.'),
        const SpanSeparator(),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            Text('Components'),
            SpanSeparator(orientation: Axis.vertical, length: 20),
            Text('Themes'),
            SpanSeparator(orientation: Axis.vertical, length: 20),
            Text('Examples'),
          ],
        ),
      ]),
    ),
    _caption('Thin (default)'),
    const SpanSeparator(),
    _caption('Thick'),
    const SpanSeparator(thick: true),
    _caption('Custom thickness (3)'),
    const SpanSeparator(thickness: 3),
  ]),
  'glass-view': (context) => _column([
    const Text('On iOS, blur. On Android, the opaque theme fallback.'),
    SizedBox(
      height: 180,
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(
                  colors: [Color(0xff0284c7), Color(0xfff472b6)],
                ),
              ),
            ),
          ),
          const Center(
            child: SizedBox(
              width: 220,
              height: 90,
              child: SpanGlassView(child: Center(child: Text('Glass content'))),
            ),
          ),
        ],
      ),
    ),
    const SizedBox(
      height: 80,
      child: SpanGlassView(
        forceFallbackColor: true,
        child: Center(child: Text('Forced fallback')),
      ),
    ),
  ]),
  'theme-background': (context) => _column([
    const SpanSurface(
      background: SpanThemeBackground(),
      child: Text('Default theme: normal surface'),
    ),
    SpanSurface(
      background: SpanThemeBackground(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                SpanTokens.of(context).surfaceSecondary,
                SpanTokens.of(context).surfaceTertiary,
              ],
            ),
          ),
        ),
      ),
      child: const Text('Custom background'),
    ),
    const SpanSurface(
      background: SpanThemeBackground(glass: true),
      child: Text('Glass theme content'),
    ),
  ]),
  'scroll-shadow': (context) => _column([
    _caption('Vertical'),
    SizedBox(
      height: 250,
      child: SpanScrollShadow(
        child: ListView(
          children: [
            for (var i = 1; i <= 20; i++)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text('Scroll item $i'),
              ),
          ],
        ),
      ),
    ),
    _caption('Horizontal'),
    SizedBox(
      height: 100,
      child: SpanScrollShadow(
        orientation: Axis.horizontal,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (var i = 1; i <= 12; i++)
              Padding(
                padding: const EdgeInsets.all(4),
                child: SpanSurface(child: Center(child: Text('Item $i'))),
              ),
          ],
        ),
      ),
    ),
  ]),
  'skeleton': (context) => const _SkeletonDemo(),
  'skeleton-group': (context) => const _SkeletonDemo(group: true),
  'spinner': (context) => _column([
    _caption('Sizes'),
    const Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        SpanSpinner(size: SpanSpinnerSize.sm),
        SpanSpinner(),
        SpanSpinner(size: SpanSpinnerSize.lg),
      ],
    ),
    _caption('Colors'),
    const Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (final color in SpanSpinnerColor.values) SpanSpinner(color: color),
      ],
    ),
    _caption('Custom colors'),
    const Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        SpanSpinner(customColor: Color(0xff8b5cf6)),
        SpanSpinner(customColor: Color(0xffec4899)),
        SpanSpinner(customColor: Color(0xff10b981)),
      ],
    ),
    _caption('Custom content'),
    const Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        SpanSpinner(speed: .7, child: Icon(Icons.refresh)),
        SpanSpinner(
          size: SpanSpinnerSize.lg,
          speed: .7,
          child: Center(child: Text('?')),
        ),
      ],
    ),
  ]),
};

class _SkeletonDemo extends StatefulWidget {
  const _SkeletonDemo({this.group = false});
  final bool group;
  @override
  State<_SkeletonDemo> createState() => _SkeletonDemoState();
}

class _SkeletonDemoState extends State<_SkeletonDemo> {
  bool loading = true;
  SpanSkeletonVariant variant = SpanSkeletonVariant.shimmer;
  @override
  Widget build(BuildContext context) => _column([
    SwitchListTile(
      title: const Text('Loading'),
      subtitle: const Text('Toggle skeleton loading state'),
      value: loading,
      onChanged: (v) => setState(() => loading = v),
    ),
    Wrap(
      spacing: 8,
      children: [
        for (final v in SpanSkeletonVariant.values)
          ChoiceChip(
            label: Text(v.name),
            selected: variant == v,
            onSelected: (_) => setState(() => variant = v),
          ),
      ],
    ),
    if (widget.group)
      SpanSkeletonGroup(
        isLoading: loading,
        variant: variant,
        isSkeletonOnly: true,
        child: const Row(
          children: [
            SpanSkeleton(width: 48, height: 48),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SpanSkeleton(height: 16),
                  SizedBox(height: 6),
                  SpanSkeleton(width: 160, height: 12),
                ],
              ),
            ),
          ],
        ),
      )
    else
      SpanSkeleton(
        isLoading: loading,
        variant: variant,
        height: 80,
        child: const Center(child: Text('Loaded Content')),
      ),
    if (widget.group && !loading) const Text('Loaded Content'),
  ]);
}
