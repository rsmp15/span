import 'package:flutter/material.dart';
import 'package:heroui_flutter/src/containers.dart';
import 'package:heroui_flutter/src/tokens.dart';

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
    HeroAccordion(
      defaultValues: const {'shipping'},
      items: [
        HeroAccordionItem(
          value: 'shipping',
          title: const Text('Shipping'),
          prefix: const Icon(Icons.local_shipping_outlined, size: 16),
          content: Text(
            'Your order ships within 2–3 business days.',
            style: TextStyle(color: HeroTokens.of(context).muted),
          ),
        ),
        const HeroAccordionItem(
          value: 'returns',
          title: Text('Returns'),
          content: Text('Returns accepted within 30 days.'),
        ),
        const HeroAccordionItem(
          value: 'disabled',
          title: Text('Disabled'),
          content: Text('Unavailable'),
          disabled: true,
        ),
      ],
    ),
    _caption('Surface · multiple selection'),
    HeroAccordion(
      variant: HeroAccordionVariant.surface,
      multiple: true,
      items: [
        const HeroAccordionItem(
          value: '1',
          title: Text('Shipping'),
          content: Text('Delivery information'),
        ),
        const HeroAccordionItem(
          value: '2',
          title: Text('Returns'),
          content: Text('Return policy'),
        ),
      ],
    ),
  ]),
  'card': (context) => _column([
    HeroCard(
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
          HeroCardTitle('Living room Sofa'),
          SizedBox(height: 8),
          HeroCardDescription(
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
    for (final variant in HeroSurfaceVariant.values)
      HeroCard(
        variant: variant,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            HeroCardTitle(variant.name),
            const HeroCardDescription('A flexible card body.'),
          ],
        ),
      ),
  ]),
  'list-group': (context) => _column([
    _caption('Account'),
    HeroListGroup(
      dividers: true,
      children: [
        HeroListGroupItem(
          title: 'Personal Info',
          description: 'Name, email, phone number',
          prefix: const Icon(Icons.person_outline, size: 20),
          onTap: () =>
              ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('Personal Info'))),
        ),
        HeroListGroupItem(
          title: 'Payment Methods',
          description: 'Visa ending in 4829',
          prefix: const Icon(Icons.credit_card, size: 20),
          onTap: () => ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Payment Methods'))),
        ),
      ],
    ),
    _caption('Preferences'),
    const HeroListGroup(
      dividers: true,
      children: [
        HeroListGroupItem(
          title: 'Appearance',
          description: 'Theme, font size, display',
          prefix: Icon(Icons.palette_outlined, size: 20),
        ),
        HeroListGroupItem(
          title: 'Notifications',
          prefix: Icon(Icons.notifications_outlined, size: 20),
          enabled: false,
        ),
      ],
    ),
  ]),
  'surface': (context) => _column([
    for (final variant in HeroSurfaceVariant.values)
      HeroSurface(
        variant: variant,
        border: variant == HeroSurfaceVariant.transparent
            ? Border.all(color: HeroTokens.of(context).border)
            : null,
        child: _column([
          const Text(
            'Surface Content',
            style: TextStyle(fontWeight: FontWeight.w500),
          ),
          Text(
            'This is a ${variant.name} surface variant.',
            style: TextStyle(color: HeroTokens.of(context).muted),
          ),
        ]),
      ),
    const HeroSurface(
      child: HeroSurface(
        variant: HeroSurfaceVariant.secondary,
        child: HeroSurface(
          variant: HeroSurfaceVariant.tertiary,
          child: Text('Nested surfaces'),
        ),
      ),
    ),
  ]),
  'separator': (context) => _column([
    HeroSurface(
      variant: HeroSurfaceVariant.secondary,
      child: _column([
        const Text(
          'HeroUI Native',
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
        const Text('A modern React Native component library.'),
        const HeroSeparator(),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            Text('Components'),
            HeroSeparator(orientation: Axis.vertical, length: 20),
            Text('Themes'),
            HeroSeparator(orientation: Axis.vertical, length: 20),
            Text('Examples'),
          ],
        ),
      ]),
    ),
    _caption('Thin (default)'),
    const HeroSeparator(),
    _caption('Thick'),
    const HeroSeparator(thick: true),
    _caption('Custom thickness (3)'),
    const HeroSeparator(thickness: 3),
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
              child: HeroGlassView(child: Center(child: Text('Glass content'))),
            ),
          ),
        ],
      ),
    ),
    const SizedBox(
      height: 80,
      child: HeroGlassView(
        forceFallbackColor: true,
        child: Center(child: Text('Forced fallback')),
      ),
    ),
  ]),
  'theme-background': (context) => _column([
    const HeroSurface(
      background: HeroThemeBackground(),
      child: Text('Default theme: normal surface'),
    ),
    HeroSurface(
      background: HeroThemeBackground(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                HeroTokens.of(context).surfaceSecondary,
                HeroTokens.of(context).surfaceTertiary,
              ],
            ),
          ),
        ),
      ),
      child: const Text('Custom background'),
    ),
    const HeroSurface(
      background: HeroThemeBackground(glass: true),
      child: Text('Glass theme content'),
    ),
  ]),
  'scroll-shadow': (context) => _column([
    _caption('Vertical'),
    SizedBox(
      height: 250,
      child: HeroScrollShadow(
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
      child: HeroScrollShadow(
        orientation: Axis.horizontal,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (var i = 1; i <= 12; i++)
              Padding(
                padding: const EdgeInsets.all(4),
                child: HeroSurface(child: Center(child: Text('Item $i'))),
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
        HeroSpinner(size: HeroSpinnerSize.sm),
        HeroSpinner(),
        HeroSpinner(size: HeroSpinnerSize.lg),
      ],
    ),
    _caption('Colors'),
    const Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (final color in HeroSpinnerColor.values) HeroSpinner(color: color),
      ],
    ),
    _caption('Custom colors'),
    const Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        HeroSpinner(customColor: Color(0xff8b5cf6)),
        HeroSpinner(customColor: Color(0xffec4899)),
        HeroSpinner(customColor: Color(0xff10b981)),
      ],
    ),
    _caption('Custom content'),
    const Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        HeroSpinner(speed: .7, child: Icon(Icons.refresh)),
        HeroSpinner(
          size: HeroSpinnerSize.lg,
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
  HeroSkeletonVariant variant = HeroSkeletonVariant.shimmer;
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
        for (final v in HeroSkeletonVariant.values)
          ChoiceChip(
            label: Text(v.name),
            selected: variant == v,
            onSelected: (_) => setState(() => variant = v),
          ),
      ],
    ),
    if (widget.group)
      HeroSkeletonGroup(
        isLoading: loading,
        variant: variant,
        isSkeletonOnly: true,
        child: const Row(
          children: [
            HeroSkeleton(width: 48, height: 48),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  HeroSkeleton(height: 16),
                  SizedBox(height: 6),
                  HeroSkeleton(width: 160, height: 12),
                ],
              ),
            ),
          ],
        ),
      )
    else
      HeroSkeleton(
        isLoading: loading,
        variant: variant,
        height: 80,
        child: const Center(child: Text('Loaded Content')),
      ),
    if (widget.group && !loading) const Text('Loaded Content'),
  ]);
}
