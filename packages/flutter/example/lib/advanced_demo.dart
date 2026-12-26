import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:span/span.dart';

const advancedFamilies = <String>[
  'autocomplete', 'combo-box', 'morph-tabs', 'number-stepper', 'progress-bar',
  'progress-circle', 'date-picker', 'flip-card', 'timeline', 'model-selector',
  'chat-attachment', 'motion-parallax-carousel', 'motion-stack-carousel',
  'motion-swipe-actions', 'motion-draggable-card',
];

Map<String, WidgetBuilder> advancedDemos() => {
  for (final family in advancedFamilies) family: (_) => SpanAdvancedDemo(family: family),
};

/// Actual platform file-selection UI by default; an embedding app can provide
/// its own picker and keep file handles in application state.
Future<List<SpanAttachment>> _pickAttachments() async {
  final files = await openFiles();
  return [
    for (final file in files)
      SpanAttachment(id: file.path, name: file.name, sizeBytes: await file.length()),
  ];
}

class SpanAdvancedDemo extends StatefulWidget {
  const SpanAdvancedDemo({super.key, required this.family, this.pickAttachments});
  final String family;
  final Future<List<SpanAttachment>> Function()? pickAttachments;

  @override
  State<SpanAdvancedDemo> createState() => _SpanAdvancedDemoState();
}

class _SpanAdvancedDemoState extends State<SpanAdvancedDemo> {
  final combo = TextEditingController();
  final attachments = <SpanAttachment>[];
  var status = 'Ready';
  var index = 0;
  var quantity = 2;
  var progress = .35;
  var flipped = false;
  var busy = false;
  var selectedDate = DateTime(2027, 1, 12);
  var model = 'balanced';
  var dock = SpanCardDock.start;

  @override
  void dispose() { combo.dispose(); super.dispose(); }

  void update(String next) => setState(() => status = next);

  void changePage(int value) => setState(() {
    index = value;
    status = 'Card ${value + 1}';
  });

  Future<void> attach() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final picked = await (widget.pickAttachments ?? _pickAttachments)();
      if (!mounted) return;
      setState(() {
        for (final file in picked) {
          if (!attachments.any((item) => item.id == file.id)) attachments.add(file);
        }
        status = picked.isEmpty ? 'Selection cancelled' : '${attachments.length} attached';
      });
    } catch (_) {
      if (mounted) update('Could not open file picker');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  static const _cities = ['Austin', 'Boston', 'Chicago', 'Denver', 'Seattle', 'Toronto'];
  static const _cards = <SpanCarouselItem>[
    SpanCarouselItem(title: 'Highland', subtitle: 'The open road', color: Color(0xff315f91), icon: Icons.landscape_outlined),
    SpanCarouselItem(title: 'Coastline', subtitle: 'Where the water meets the sky', color: Color(0xff087c86), icon: Icons.waves),
    SpanCarouselItem(title: 'Afterglow', subtitle: 'Soft light, slow moments', color: Color(0xff98516b), icon: Icons.wb_twilight),
  ];

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    _content(),
    const SizedBox(height: 20),
    Text(status, key: const ValueKey('advanced-status'), textAlign: TextAlign.center),
  ]);

  Widget _content() => switch (widget.family) {
    'autocomplete' => SpanAutocomplete(label: 'Search city', options: _cities,
      onSelected: (value) => update('Selected $value')),
    'combo-box' => SpanComboBox(controller: combo, options: const ['Personal', 'Work', 'Travel'],
      onCommitted: (value) => update('Saved $value')),
    'morph-tabs' => SpanMorphTabs(labels: const ['Today', 'Week', 'Month'],
      selectedIndex: index,
      onSelected: (value) => setState(() { index = value; status = ['Today', 'Week', 'Month'][value]; })),
    'number-stepper' => Center(child: SpanNumberStepper(value: quantity, min: 1, max: 9,
      onChanged: (value) => setState(() { quantity = value; status = 'Quantity $value'; }))),
    'progress-bar' || 'progress-circle' => Column(children: [
      if (widget.family == 'progress-bar') SpanProgressBar(value: progress, label: 'Upload')
        else SpanProgressCircle(value: progress, label: 'Upload'),
      const SizedBox(height: 14),
      FilledButton.tonal(onPressed: () => setState(() {
        progress = progress >= 1 ? 0 : (progress + .2).clamp(0.0, 1.0).toDouble();
        status = 'Progress ${(progress * 100).round()}%';
      }), child: Text(progress >= 1 ? 'Restart' : 'Advance progress')),
    ]),
    'date-picker' => SpanDatePicker(value: selectedDate,
      firstDate: DateTime(2026), lastDate: DateTime(2028),
      onSelected: (value) => setState(() {
        selectedDate = value; status = 'Date ${MaterialLocalizations.of(context).formatMediumDate(value)}';
      })),
    'flip-card' => SpanFlipCard(
      front: const Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.credit_card_outlined, size: 44), SizedBox(height: 14),
        Text('Membership', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600)), Text('Tap to flip'),
      ]),
      back: const Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.check_circle_outline, size: 44), SizedBox(height: 14),
        Text('Member since 2026', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)), Text('Tap for front'),
      ]),
      flipped: flipped, onChanged: (value) => setState(() { flipped = value; status = value ? 'Back' : 'Front'; })),
    'timeline' => SpanTimeline(entries: const [
      SpanTimelineEntry(title: 'Order placed', subtitle: '09:30 · Today', complete: true),
      SpanTimelineEntry(title: 'In transit', subtitle: '12:40 · Today', complete: true),
      SpanTimelineEntry(title: 'Delivered', subtitle: 'Expected tomorrow'),
    ], selectedIndex: index, onSelected: (value) => setState(() {
      index = value; status = ['Order placed', 'In transit', 'Delivered'][value];
    })),
    'model-selector' => SpanModelSelector(selectedId: model, models: const [
      SpanModelOption(id: 'fast', name: 'Fast', description: 'Quick drafts and simple questions'),
      SpanModelOption(id: 'balanced', name: 'Balanced', description: 'Steady all-purpose work'),
      SpanModelOption(id: 'deep', name: 'Deep', description: 'More detailed analysis'),
    ], onChanged: (value) => setState(() { model = value; status = 'Selected $value'; })),
    'chat-attachment' => SpanChatAttachment(attachments: attachments, busy: busy, onAdd: attach,
      onRemove: (id) => setState(() {
        attachments.removeWhere((item) => item.id == id); status = '${attachments.length} attached';
      })),
    'motion-parallax-carousel' => SpanParallaxCarousel(items: _cards, onPageChanged: changePage),
    'motion-stack-carousel' => SpanStackCarousel(items: _cards, selectedIndex: index, onSelected: changePage),
    'motion-swipe-actions' => SpanSwipeActions(
      child: const Row(children: [Icon(Icons.inbox_outlined), SizedBox(width: 10),
        Expanded(child: Text('Design review', style: TextStyle(fontWeight: FontWeight.w600)))]),
      actions: [
        SpanSwipeAction(label: 'Pin', icon: Icons.push_pin_outlined, color: const Color(0xff3568b7),
          onPressed: () => update('Pinned')),
        SpanSwipeAction(label: 'Archive', icon: Icons.archive_outlined, color: const Color(0xff497b72),
          onPressed: () => update('Archived')),
      ],
    ),
    'motion-draggable-card' => SpanDraggableCard(dock: dock,
      onDocked: (value) => setState(() { dock = value; status = value == SpanCardDock.start ? 'Left dock' : 'Right dock'; }),
      child: const Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.drag_indicator, color: Colors.white), SizedBox(height: 6), Text('Drag me'),
      ])),
    _ => const SizedBox.shrink(),
  };
}
