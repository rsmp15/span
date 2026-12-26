import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'tokens.dart';

Duration _motion(BuildContext context, [int ms = 280]) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : Duration(milliseconds: ms);

/// Search through caller-provided options with native keyboard navigation,
/// focus and overlay handling. A selection commits the matched value only.
class SpanAutocomplete extends StatelessWidget {
  const SpanAutocomplete({
    super.key, required this.options, required this.onSelected,
    this.label = 'Search', this.initialValue,
  });
  final List<String> options;
  final ValueChanged<String> onSelected;
  final String label;
  final String? initialValue;

  @override
  Widget build(BuildContext context) => Autocomplete<String>(
    initialValue: initialValue == null ? null : TextEditingValue(text: initialValue!),
    optionsBuilder: (query) {
      final input = query.text.trim().toLowerCase();
      return input.isEmpty ? const Iterable<String>.empty() :
        options.where((value) => value.toLowerCase().contains(input));
    },
    fieldViewBuilder: (context, controller, focus, submit) => TextField(
      controller: controller, focusNode: focus, textInputAction: TextInputAction.search,
      onSubmitted: (_) => submit(),
      decoration: InputDecoration(
        labelText: label, prefixIcon: const Icon(Icons.search), border: const OutlineInputBorder(),
      ),
    ),
    onSelected: onSelected,
  );
}

/// Unlike autocomplete, accepts a free-form value as well as predefined
/// suggestions. The caller owns the editing controller and receives commits.
class SpanComboBox extends StatelessWidget {
  const SpanComboBox({
    super.key, required this.controller, required this.options,
    required this.onCommitted, this.label = 'Enter or choose',
  });
  final TextEditingController controller;
  final List<String> options;
  final ValueChanged<String> onCommitted;
  final String label;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Row(children: [
      Expanded(child: DropdownMenu<String>(
        controller: controller,
        width: math.max(140.0, constraints.maxWidth - 52),
        label: Text(label), enableFilter: true, enableSearch: true,
        requestFocusOnTap: true,
        dropdownMenuEntries: [for (final item in options) DropdownMenuEntry(value: item, label: item)],
        onSelected: (value) { if (value != null) onCommitted(value); },
      )),
      SizedBox(
        width: 48,
        child: IconButton(
          tooltip: 'Use typed value',
          onPressed: () {
            final text = controller.text.trim();
            if (text.isNotEmpty) { onCommitted(text); FocusScope.of(context).unfocus(); }
          },
          icon: const Icon(Icons.check_circle_outline),
        ),
      ),
    ]),
  );
}

class SpanMorphTabs extends StatelessWidget {
  const SpanMorphTabs({
    super.key, required this.labels, required this.selectedIndex,
    required this.onSelected,
  }) : assert(labels.length > 0), assert(selectedIndex >= 0 && selectedIndex < labels.length);
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    return LayoutBuilder(builder: (context, constraints) {
      final width = (constraints.maxWidth - 8) / labels.length;
      return Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: t.surfaceSecondary, borderRadius: BorderRadius.circular(28)),
        child: SizedBox(
          height: 48,
          child: Stack(children: [
            AnimatedPositionedDirectional(
              duration: _motion(context, 360), curve: Curves.easeOutCubic,
              start: width * selectedIndex, top: 0, bottom: 0, width: width,
              child: DecoratedBox(decoration: BoxDecoration(
                color: t.surface, borderRadius: BorderRadius.circular(24),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .10), blurRadius: 8, offset: const Offset(0, 2))],
              )),
            ),
            Row(children: [
              for (var i = 0; i < labels.length; i++)
                Expanded(child: Semantics(
                  selected: i == selectedIndex, inMutuallyExclusiveGroup: true,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: i == selectedIndex ? t.foreground : t.muted,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                    onPressed: () => onSelected(i),
                    child: Text(labels[i], maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                )),
            ]),
          ]),
        ),
      );
    });
  }
}

class SpanNumberStepper extends StatelessWidget {
  const SpanNumberStepper({
    super.key, required this.value, required this.onChanged,
    this.min = 0, this.max = 99, this.step = 1,
  }) : assert(min <= max), assert(value >= min && value <= max), assert(step > 0);
  final int value, min, max, step;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    return Container(
      decoration: BoxDecoration(color: t.surface, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: t.border)),
      padding: const EdgeInsets.all(4),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(tooltip: 'Decrease', icon: const Icon(Icons.remove),
          onPressed: onChanged == null || value <= min ? null : () => onChanged!(math.max(min, value - step))),
        Semantics(liveRegion: true, label: 'Quantity', value: '$value',
          child: SizedBox(width: 72, child: Center(child: ExcludeSemantics(
            child: AnimatedSwitcher(duration: _motion(context, 180),
              child: Text('$value', key: ValueKey(value), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600))),
          )))),
        IconButton(tooltip: 'Increase', icon: const Icon(Icons.add),
          onPressed: onChanged == null || value >= max ? null : () => onChanged!(math.min(max, value + step))),
      ]),
    );
  }
}

class SpanProgressBar extends StatelessWidget {
  const SpanProgressBar({super.key, required this.value, this.label = 'Progress'});
  final double? value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    if (value == null) return LinearProgressIndicator(semanticsLabel: label);
    final current = value!.clamp(0.0, 1.0).toDouble();
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: current),
      duration: _motion(context, 400), curve: Curves.easeOutCubic,
      builder: (context, progress, _) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label), Text('${(current * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: progress, minHeight: 9, borderRadius: BorderRadius.circular(6),
          backgroundColor: t.surfaceSecondary, color: t.accent, semanticsLabel: label,
          semanticsValue: '${(current * 100).round()} percent'),
      ]),
    );
  }
}

class SpanProgressCircle extends StatelessWidget {
  const SpanProgressCircle({
    super.key, required this.value, this.label = 'Progress', this.size = 104,
  });
  final double? value;
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    final current = value?.clamp(0.0, 1.0).toDouble();
    if (current == null) return SizedBox.square(dimension: size,
      child: CircularProgressIndicator(semanticsLabel: label));
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: current),
      duration: _motion(context, 450), curve: Curves.easeOutCubic,
      builder: (context, progress, _) => SizedBox.square(dimension: size,
        child: Stack(alignment: Alignment.center, children: [
          Positioned.fill(child: CircularProgressIndicator(value: progress, strokeWidth: 9,
            strokeCap: StrokeCap.round, backgroundColor: t.surfaceSecondary, color: t.accent,
            semanticsLabel: label, semanticsValue: '${(current * 100).round()} percent')),
          ExcludeSemantics(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${(current * 100).round()}%', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            Text(label, style: TextStyle(fontSize: 11, color: t.muted)),
          ])),
        ])),
    );
  }
}

/// Native calendar with a controlled date and nullable cancellation.
class SpanDatePicker extends StatelessWidget {
  const SpanDatePicker({
    super.key, required this.value, required this.firstDate, required this.lastDate,
    required this.onSelected, this.label = 'Date',
  });
  final DateTime value, firstDate, lastDate;
  final ValueChanged<DateTime> onSelected;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = MaterialLocalizations.of(context).formatMediumDate(value);
    return OutlinedButton.icon(
      icon: const Icon(Icons.calendar_today_outlined),
      label: Text('$label · $text'),
      onPressed: () async {
        final picked = await showDatePicker(context: context, initialDate: value,
          firstDate: firstDate, lastDate: lastDate);
        if (context.mounted && picked != null) onSelected(picked);
      },
    );
  }
}

/// A controlled 3D flip surface. Text remains upright on the reverse face.
class SpanFlipCard extends StatelessWidget {
  const SpanFlipCard({
    super.key, required this.front, required this.back, required this.flipped,
    required this.onChanged, this.height = 180,
  });
  final Widget front, back;
  final bool flipped;
  final ValueChanged<bool> onChanged;
  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true, label: flipped ? 'Flip card to front' : 'Flip card to back',
    child: TweenAnimationBuilder<double>(
      tween: Tween(end: flipped ? math.pi : 0),
      duration: _motion(context, 460), curve: Curves.easeInOutCubic,
      builder: (context, angle, _) {
        final reverse = angle > math.pi / 2;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()..setEntry(3, 2, .0018)..rotateY(angle),
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.rotationY(reverse ? math.pi : 0),
            child: SizedBox(height: height, width: double.infinity,
              child: Material(
                color: SpanTokens.of(context).surface,
                borderRadius: BorderRadius.circular(24), clipBehavior: Clip.antiAlias,
                child: InkWell(onTap: () => onChanged(!flipped),
                  child: Padding(padding: const EdgeInsets.all(20), child: Center(child: reverse ? back : front))),
              )),
          ),
        );
      },
    ),
  );
}

class SpanTimelineEntry {
  const SpanTimelineEntry({required this.title, required this.subtitle, this.complete = false});
  final String title, subtitle;
  final bool complete;
}

class SpanTimeline extends StatelessWidget {
  const SpanTimeline({
    super.key, required this.entries, this.selectedIndex, this.onSelected,
  });
  final List<SpanTimelineEntry> entries;
  final int? selectedIndex;
  final ValueChanged<int>? onSelected;

  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    return Column(children: [
      for (var i = 0; i < entries.length; i++)
        Semantics(selected: selectedIndex == i, child: Material(
          color: selectedIndex == i ? t.surfaceSecondary : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: onSelected == null ? null : () => onSelected!(i),
            borderRadius: BorderRadius.circular(16),
            child: IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 36, child: Column(children: [
                const SizedBox(height: 10),
                Icon(entries[i].complete ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: entries[i].complete || selectedIndex == i ? t.accent : t.muted, size: 22),
                if (i != entries.length - 1)
                  Expanded(child: Container(width: 2, margin: const EdgeInsets.symmetric(vertical: 3), color: t.border)),
              ])),
              Expanded(child: Padding(padding: const EdgeInsets.fromLTRB(4, 10, 10, 16), child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(entries[i].title, style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4), Text(entries[i].subtitle, style: TextStyle(color: t.muted)),
                ],
              ))),
            ])),
          ),
        )),
    ]);
  }
}

class SpanModelOption {
  const SpanModelOption({required this.id, required this.name, required this.description, this.enabled = true});
  final String id, name, description;
  final bool enabled;
}

class SpanModelSelector extends StatelessWidget {
  const SpanModelSelector({
    super.key, required this.models, required this.selectedId, required this.onChanged,
  });
  final List<SpanModelOption> models;
  final String selectedId;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => InputDecorator(
    decoration: const InputDecoration(labelText: 'Model', border: OutlineInputBorder()),
    child: DropdownButtonHideUnderline(child: DropdownButton<String>(
      value: models.any((m) => m.id == selectedId) ? selectedId : null,
      isExpanded: true, itemHeight: 72, onChanged: onChanged == null ? null : (v) { if (v != null) onChanged!(v); },
      selectedItemBuilder: (context) => [for (final m in models) Align(
        alignment: Alignment.centerLeft, child: Text(m.name, overflow: TextOverflow.ellipsis),
      )],
      items: [for (final m in models) DropdownMenuItem(
        value: m.id, enabled: m.enabled,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(m.name, style: const TextStyle(fontWeight: FontWeight.w600)),
          Text(m.description, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: SpanTokens.of(context).muted)),
        ]),
      )],
    )),
  );
}

class SpanAttachment {
  const SpanAttachment({required this.id, required this.name, this.sizeBytes});
  final String id, name;
  final int? sizeBytes;
}

/// Caller-owned file handles and uploads. This control never reads file content
/// or sends data itself; the app can use a native picker in [onAdd].
class SpanChatAttachment extends StatelessWidget {
  const SpanChatAttachment({
    super.key, required this.attachments, required this.onAdd,
    required this.onRemove, this.busy = false,
  });
  final List<SpanAttachment> attachments;
  final VoidCallback? onAdd;
  final ValueChanged<String>? onRemove;
  final bool busy;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Wrap(spacing: 8, runSpacing: 8, children: [
      for (final item in attachments)
        InputChip(
          avatar: const Icon(Icons.description_outlined, size: 18),
          label: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 185),
            child: Text(item.name, overflow: TextOverflow.ellipsis)),
          tooltip: item.sizeBytes == null ? item.name : '${item.name} · ${item.sizeBytes} bytes',
          onDeleted: onRemove == null ? null : () => onRemove!(item.id),
        ),
    ]),
    TextButton.icon(
      onPressed: busy ? null : onAdd,
      icon: busy ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.attach_file),
      label: Text(busy ? 'Opening picker…' : 'Add attachment'),
    ),
  ]);
}
