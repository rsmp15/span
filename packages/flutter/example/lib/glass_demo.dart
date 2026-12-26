import 'package:flutter/material.dart';
import 'package:span/span.dart';

const glassFamilies = <String>[
  'button', 'toolbar', 'tab-bar', 'navigation-bar', 'morphing-controls',
  'sheet', 'search-bar', 'segmented-control', 'slider', 'switch', 'menu', 'card',
];

Map<String, WidgetBuilder> glassDemos() => {
  for (final name in glassFamilies)
    'glass-$name': (_) => GlassDemo(family: name),
};

/// Geometric, source-drawn artwork: no wallpaper or protected device assets.
class _Wallpaper extends StatelessWidget {
  const _Wallpaper();

  @override
  Widget build(BuildContext context) => const ClipRRect(
    borderRadius: BorderRadius.all(Radius.circular(24)),
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Color(0xff87c9ee), Color(0xffd9beee), Color(0xffd3efec)],
        ),
      ),
      child: CustomPaint(painter: _Lines()),
    ),
  );
}

class _Lines extends CustomPainter {
  const _Lines();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.stroke..strokeWidth = 7;
    for (var i = 0; i < 10; i++) {
      final y = size.height * i / 7;
      final path = Path()
        ..moveTo(-30, y)
        ..cubicTo(size.width * .32, y - 85, size.width * .64, y + 72, size.width + 20, y - 22);
      paint.color = i.isEven ? const Color(0x66fffcff) : const Color(0x665889c9);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_Lines oldDelegate) => false;
}

class GlassDemo extends StatefulWidget {
  const GlassDemo({super.key, required this.family});
  final String family;

  @override
  State<GlassDemo> createState() => _GlassDemoState();
}

class _GlassDemoState extends State<GlassDemo> {
  var status = 'Ready';
  var selected = 0;
  var value = .35;
  var enabled = false;
  var joined = false;
  var plain = const bool.fromEnvironment('SPAN_GLASS_CAPTURE_PLAIN');
  static const tabNames = ['Home', 'Explore', 'Saved'];

  void update(String next) => setState(() => status = next);
  void select(int index) => setState(() {
    selected = index;
    status = tabNames[index];
  });

  @override
  Widget build(BuildContext context) {
    // For captures only: request the optical tier. The engine still clamps
    // unsupported renderers to plain, which the status label identifies.
    const captureLiquid = bool.fromEnvironment('SPAN_GLASS_CAPTURE_LIQUID');
    final accessibilityPlain = MediaQuery.highContrastOf(context);
    final quality = plain || accessibilityPlain ? GlassQuality.plain : captureLiquid ? GlassQuality.liquid : null;
    final tier = plain || accessibilityPlain ? GlassQuality.plain : spanGlassQuality(forceLiquid: captureLiquid);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(tier == GlassQuality.liquid ? 'Optical glass' : 'Translucent fallback',
          style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        SpanGlassStage(
          key: ValueKey('glass-stage/${widget.family}'),
          height: 280,
          quality: quality,
          background: const _Wallpaper(),
          builder: (_, backdrop) => Padding(
            padding: const EdgeInsets.all(12),
            child: _control(backdrop, quality),
          ),
        ),
        const SizedBox(height: 16),
        Semantics(container: true, label: 'Glass status: $status', excludeSemantics: true,
          child: Text(status, key: const ValueKey('glass-status'), textAlign: TextAlign.center)),
        SwitchListTile(
          title: const Text('Reduce visual effects'),
          key: const ValueKey('glass-quality'),
          value: plain,
          onChanged: (v) => setState(() => plain = v),
        ),
      ],
    );
  }

  Widget _control(Backdrop backdrop, GlassQuality? quality) => switch (widget.family) {
    'button' => SpanGlassButton(
      backdrop: backdrop, tooltip: 'Glass action', onPressed: () => update('Pressed'),
      child: const Text('Continue'),
    ),
    'toolbar' => SpanGlassToolbar(
      backdrop: backdrop, actions: [
        LiquidGroupAction(icon: Icons.arrow_back, label: 'Back', onPressed: () => update('Back')),
        LiquidGroupAction(icon: Icons.favorite_outline, label: 'Like', onPressed: () => update('Liked')),
        LiquidGroupAction(icon: Icons.share_outlined, label: 'Share', onPressed: () => update('Share')),
      ],
    ),
    'tab-bar' => SpanGlassTabBar(
      backdrop: backdrop, selectedIndex: selected, onSelected: select,
      tabs: const [
        SpanGlassTab('Home', Icons.home_outlined),
        SpanGlassTab('Explore', Icons.explore_outlined),
        SpanGlassTab('Saved', Icons.bookmark_outline),
      ],
    ),
    'navigation-bar' => Align(
      alignment: Alignment.topCenter,
      child: SpanGlassNavigationBar(
        backdrop: backdrop, title: 'Library',
        onBack: () => update('Back'), onMore: () => update('More'),
      ),
    ),
    'morphing-controls' => SpanGlassMorphingControls(
      backdrop: backdrop, joined: joined,
      onChanged: (v) => setState(() { joined = v; status = v ? 'Joined' : 'Separated'; }),
    ),
    'sheet' => SpanGlassButton(
      backdrop: backdrop, child: const Text('Open sheet'),
      onPressed: () => showSpanGlassSheet<void>(
        context: context, backdrop: backdrop, quality: quality, title: 'Choose appearance',
        items: [
          for (final label in ['Light', 'Dark', 'System'])
            LiquidSheetItem(label: label, isSelected: status == label, onSelected: () => update(label)),
        ],
      ),
    ),
    'search-bar' => SpanGlassSearchBar(
      backdrop: backdrop, hint: 'Find photos', onChanged: (v) => update(v.isEmpty ? 'Ready' : 'Search: $v'),
    ),
    'segmented-control' => SpanGlassSegmentedControl(
      backdrop: backdrop, segments: const [Text('Home'), Text('Explore'), Text('Saved')],
      selectedIndex: selected, onSelected: select,
    ),
    'slider' => SpanGlassSlider(
      backdrop: backdrop, label: 'Volume', value: value,
      onChanged: (v) => setState(() { value = v; status = 'Volume ${(v * 100).round()}%'; }),
    ),
    'switch' => SpanGlassSwitch(
      backdrop: backdrop, label: 'Enable glass setting', value: enabled,
      onChanged: (v) => setState(() { enabled = v; status = v ? 'On' : 'Off'; }),
    ),
    'menu' => SpanGlassMenu(
      backdrop: backdrop, label: 'Actions', items: [
        for (final label in ['Duplicate', 'Rename', 'Archive'])
          LiquidMenuItem(label: label, onSelected: () => update(label)),
      ],
    ),
    'card' => SpanGlassCard(
      backdrop: backdrop,
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.auto_awesome, size: 24),
        const SizedBox(height: 12),
        const Text('A quieter workspace', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        const Text('Save this collection for later.'),
        TextButton(onPressed: () => update('Saved'), child: const Text('Save collection')),
      ]),
    ),
    _ => const SizedBox.shrink(),
  };
}
