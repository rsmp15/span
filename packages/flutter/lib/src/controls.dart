import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';

/// Span control variants.
enum SpanControlVariant { primary, secondary }

class _ControlTap extends StatelessWidget {
  const _ControlTap({
    required this.child,
    required this.onTap,
    this.checked,
    this.selected,
    this.toggled,
    this.label,
    this.onPressedChanged,
  });
  final Widget child;
  final VoidCallback? onTap;
  final bool? checked, selected, toggled;
  final String? label;
  final ValueChanged<bool>? onPressedChanged;
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      checked: checked,
      selected: selected,
      toggled: toggled,
      enabled: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      child: FocusableActionDetector(
        enabled: onTap != null,
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              onTap?.call();
              return null;
            },
          ),
        },
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: onTap == null || onPressedChanged == null
              ? null : (_) => onPressedChanged!(true),
          onPointerUp: onPressedChanged == null ? null : (_) => onPressedChanged!(false),
          onPointerCancel: onPressedChanged == null ? null : (_) => onPressedChanged!(false),
          child: GestureDetector(
            onTap: onTap,
            onTapCancel: onPressedChanged == null ? null : () => onPressedChanged!(false),
            behavior: HitTestBehavior.opaque,
            child: Opacity(opacity: onTap == null ? .5 : 1, child: child),
          ),
        ),
      ),
    );
  }
}

List<BoxShadow> _fieldShadow(SpanTokens t) => [
  BoxShadow(
    color: t.dark
        ? Colors.white.withValues(alpha: .14)
        : Colors.black.withValues(alpha: .04),
    spreadRadius: 1,
  ),
  BoxShadow(
    color: Colors.black.withValues(alpha: t.dark ? .4 : .04),
    offset: const Offset(0, 1),
    blurRadius: 2,
  ),
];

/// Native checkbox based on the pinned Apache-2.0 upstream
/// src/components/checkbox/{checkbox.animation.ts,checkbox.tsx} and CSS.
/// Reanimated 4.7.1 defaults to exact Easing.inOut(Easing.quad).
class _CheckboxTimingCurve extends Curve {
  const _CheckboxTimingCurve();
  @override
  double transformInternal(double t) =>
      t < .5 ? 2 * t * t : 1 - 2 * (1 - t) * (1 - t);
}
const _checkboxTiming = _CheckboxTimingCurve();
const _checkEnterCurve = Cubic(0, 0, .58, 1);

/// Controlled, 24 logical pixel checkbox with independent root, indicator,
/// and delayed stroke drawing animations.
class SpanCheckbox extends StatefulWidget {
  const SpanCheckbox({
    super.key,
    required this.isSelected,
    this.onSelectedChange,
    this.isDisabled = false,
    this.isInvalid = false,
    this.variant = SpanControlVariant.primary,
    this.label,
    this.indicator,
    this.background,
    this.animated = true,
    this.size = 24,
    this.radius = 8,
    this.backgroundColor,
    this.indicatorColor,
    this.checkColor,
    this.checkSize = 18,
    this.checkStrokeWidth = 2.5,
    this.checkEnterDuration = const Duration(milliseconds: 150),
    this.checkExitDuration = const Duration(milliseconds: 150),
    this.indicatorOffset = const Offset(-4, 0),
    this.selectedIndicatorOffset = Offset.zero,
    this.clipBehavior = Clip.antiAlias,
    this.contentBuilder,
  }) : assert(size > 0), assert(radius >= 0), assert(checkSize > 0),
       assert(checkStrokeWidth > 0);
  final bool isSelected, isDisabled, isInvalid, animated;
  final ValueChanged<bool>? onSelectedChange;
  final SpanControlVariant variant;
  final String? label;
  /// Custom indicator rendered within the animated indicator layer.
  final Widget? indicator, background;
  /// Optional full custom content instead of the animated indicator.
  final Widget Function(bool selected, bool pressed)? contentBuilder;
  final double size, radius, checkSize, checkStrokeWidth;
  final Color? backgroundColor, indicatorColor, checkColor;
  final Duration checkEnterDuration, checkExitDuration;
  final Offset indicatorOffset, selectedIndicatorOffset;
  final Clip clipBehavior;

  @override
  State<SpanCheckbox> createState() => _SpanCheckboxState();
}

class _SpanCheckboxState extends State<SpanCheckbox>
    with TickerProviderStateMixin {
  late final AnimationController _press = AnimationController(vsync: this);
  late final AnimationController _indicator = AnimationController(
    vsync: this, value: widget.isSelected ? 1 : 0,
  );
  late final AnimationController _radius = AnimationController(
    vsync: this, value: widget.isSelected ? 1 : 0,
  );
  late final AnimationController _check = AnimationController(
    vsync: this, value: widget.isSelected ? 1 : 0,
  );
  Timer? _checkDelay;
  bool _pressed = false;
  bool _reduceMotion = false;
  bool get _animate => widget.animated && !_reduceMotion;
  double get _target => widget.isSelected ? 1 : 0;
  static const _duration100 = Duration(milliseconds: 100);
  static const _duration50 = Duration(milliseconds: 50);
  static const _duration150 = Duration(milliseconds: 150);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (reduced != _reduceMotion) {
      _reduceMotion = reduced;
      if (!_animate) _snap();
    }
  }

  @override
  void didUpdateWidget(SpanCheckbox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_animate) {
      _snap();
      return;
    }
    if (oldWidget.isSelected != widget.isSelected) {
      _indicator.animateTo(_target, duration: _duration100, curve: _checkboxTiming);
      _radius.animateTo(_target, duration: _duration50, curve: _checkboxTiming);
      _checkDelay?.cancel();
      if (widget.isSelected) {
        // AnimatedCheckIcon holds an exact 100ms delay before its 150ms stroke.
        _check.stop();
        _checkDelay = Timer(_duration100, () {
          if (mounted && widget.isSelected && _animate) {
            _check.animateTo(1, duration: widget.checkEnterDuration, curve: _checkEnterCurve);
          }
        });
      } else {
        _check.animateTo(0, duration: widget.checkExitDuration, curve: _checkboxTiming);
      }
    }
    if (widget.isDisabled && !oldWidget.isDisabled) _setPressed(false);
  }

  void _snap() {
    _checkDelay?.cancel();
    _press.value = 0;
    _indicator.value = _target;
    _radius.value = _target;
    _check.value = _target;
  }

  void _setPressed(bool value) {
    if (value && widget.isDisabled) return;
    if (_pressed == value) return;
    setState(() => _pressed = value);
    if (_animate) {
      _press.animateTo(value ? 1 : 0, duration: _duration150, curve: _checkboxTiming);
    } else {
      _press.value = 0;
    }
  }

  @override
  void dispose() {
    _checkDelay?.cancel();
    _press.dispose();
    _indicator.dispose();
    _radius.dispose();
    _check.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    final rootFill = widget.backgroundColor ??
        (widget.isInvalid && !widget.isSelected
          ? Colors.transparent
          : widget.variant == SpanControlVariant.primary ? t.field : t.defaultColor);
    final layerColor = widget.indicatorColor ?? (widget.isInvalid ? t.danger : t.accent);
    final iconColor = widget.checkColor ?? t.accentForeground;
    final rootRadius = BorderRadius.circular(widget.radius);
    return _ControlTap(
      label: widget.label,
      checked: widget.isSelected,
      onTap: widget.isDisabled ? null : () => widget.onSelectedChange?.call(!widget.isSelected),
      onPressedChanged: _setPressed,
      child: AnimatedBuilder(
        animation: Listenable.merge([_press, _indicator, _radius, _check]),
        builder: (context, _) {
          final selection = _indicator.value;
          final check = widget.indicator ??
              Transform.translate(
                offset: _animate ? Offset.zero : const Offset(0, 1),
                child: CustomPaint(
                  key: const ValueKey('span-checkbox-check-path'),
                  size: Size.square(_animate ? widget.checkSize : (widget.checkSize == 18 ? 16 : widget.checkSize)),
                  painter: _SpanCheckboxCheckPainter(
                    progress: _animate ? _check.value : 1,
                    color: iconColor,
                    strokeWidth: widget.checkStrokeWidth,
                    animated: _animate,
                  ),
                ),
              );
          final layer = Transform.translate(
            key: const ValueKey('span-checkbox-indicator-offset'),
            offset: Offset.lerp(widget.indicatorOffset, widget.selectedIndicatorOffset, selection)!,
            child: Transform.scale(
              key: const ValueKey('span-checkbox-indicator-scale'),
              scale: .8 + .2 * selection,
              child: Opacity(
                key: const ValueKey('span-checkbox-indicator-opacity'),
                opacity: selection,
                child: DecoratedBox(
                  key: const ValueKey('span-checkbox-indicator-background'),
                  decoration: BoxDecoration(
                    color: layerColor,
                    borderRadius: BorderRadius.circular(8 * (1 - _radius.value)),
                  ),
                  child: Center(child: check),
                ),
              ),
            ),
          );
          final content = Stack(
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: [
              if (widget.background != null) Positioned.fill(child: widget.background!),
              if (widget.contentBuilder != null)
                widget.contentBuilder!(widget.isSelected, _pressed)
              else
                Positioned.fill(child: layer),
            ],
          );
          return Transform.scale(
            key: const ValueKey('span-checkbox-press-scale'),
            scale: 1 - .04 * _press.value,
            child: SizedBox.square(
              dimension: widget.size,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: rootFill,
                  borderRadius: rootRadius,
                  border: widget.isInvalid ? Border.all(color: t.danger) : null,
                  // The primary CSS shadow remains on the root in every state.
                  boxShadow: widget.variant == SpanControlVariant.primary ? _fieldShadow(t) : null,
                ),
                child: widget.clipBehavior == Clip.none
                    ? content
                    : ClipRRect(
                        borderRadius: rootRadius,
                        clipBehavior: widget.clipBehavior,
                        child: content,
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Exact animated stroke from the upstream AnimatedCheckIcon SVG viewBox.
/// Dasharray 18, dashoffset 18*(1-progress), round caps and joins.
class _SpanCheckboxCheckPainter extends CustomPainter {
  const _SpanCheckboxCheckPainter({
    required this.progress, required this.color, required this.strokeWidth,
    required this.animated,
  });
  final double progress, strokeWidth;
  final Color color;
  final bool animated;
  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final box = animated ? 18.0 : 24.0;
    canvas.save();
    canvas.scale(size.width / box, size.height / box);
    final path = animated
      ? (Path()..moveTo(4, 9.5)..lineTo(8, 13)..lineTo(14, 6))
      : (Path()..moveTo(5.81, 11.04)..lineTo(11.06, 16.29)..lineTo(20.06, 5.79));
    final metric = path.computeMetrics().first;
    final visible = animated ? metric.extractPath(0, math.min(18 * progress, metric.length)) : path;
    canvas.drawPath(visible, Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = animated ? strokeWidth : 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round);
    canvas.restore();
  }
  @override
  bool shouldRepaint(_SpanCheckboxCheckPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth || oldDelegate.animated != animated;
}

class SpanRadio extends StatelessWidget {
  const SpanRadio({
    super.key,
    required this.isSelected,
    this.onSelectedChange,
    this.isDisabled = false,
    this.isInvalid = false,
    this.variant = SpanControlVariant.primary,
    this.label,
    this.child,
    this.indicatorAtStart = false,
  });
  final bool isSelected, isDisabled, isInvalid, indicatorAtStart;
  final ValueChanged<bool>? onSelectedChange;
  final SpanControlVariant variant;
  final String? label;
  final Widget? child;
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    final indicator = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isSelected
            ? (isInvalid ? t.danger : t.accent)
            : isInvalid
            ? Colors.transparent
            : variant == SpanControlVariant.primary
            ? t.field
            : t.defaultColor,
        border: isInvalid ? Border.all(color: t.danger) : null,
        boxShadow:
            !isSelected && !isInvalid && variant == SpanControlVariant.primary
            ? _fieldShadow(t)
            : null,
      ),
      child: AnimatedScale(
        scale: isSelected ? 1 : 0,
        duration: const Duration(milliseconds: 180),
        child: Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: t.accentForeground,
            boxShadow: _fieldShadow(t),
          ),
        ),
      ),
    );
    return _ControlTap(
      label: label,
      checked: isSelected,
      selected: isSelected,
      onTap: isDisabled || onSelectedChange == null
          ? null
          : () => onSelectedChange!(!isSelected),
      child: child == null
          ? indicator
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (indicatorAtStart) ...[indicator, const SizedBox(width: 12)],
                Expanded(child: child!),
                if (!indicatorAtStart) ...[
                  const SizedBox(width: 12),
                  indicator,
                ],
              ],
            ),
    );
  }
}

class SpanRadioOption<T> {
  const SpanRadioOption(
    this.value,
    this.label, {
    this.description,
    this.isDisabled = false,
    this.isInvalid,
  });
  final T value;
  final String label;
  final String? description;
  final bool isDisabled;
  final bool? isInvalid;
}

class SpanRadioGroup<T> extends StatelessWidget {
  const SpanRadioGroup({
    super.key,
    required this.value,
    required this.options,
    this.onValueChange,
    this.isDisabled = false,
    this.isInvalid = false,
    this.variant = SpanControlVariant.primary,
    this.indicatorAtStart = false,
  });
  final T? value;
  final List<SpanRadioOption<T>> options;
  final ValueChanged<T>? onValueChange;
  final bool isDisabled, isInvalid, indicatorAtStart;
  final SpanControlVariant variant;
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final option in options)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SpanRadio(
              label: option.label,
              isSelected: value == option.value,
              isDisabled: isDisabled || option.isDisabled,
              isInvalid: option.isInvalid ?? isInvalid,
              variant: variant,
              indicatorAtStart: indicatorAtStart,
              onSelectedChange: onValueChange == null
                  ? null
                  : (_) => onValueChange!(option.value),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    option.label,
                    style: TextStyle(
                      fontSize: 16,
                      color: t.foreground,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (option.description != null)
                    Text(
                      option.description!,
                      style: TextStyle(fontSize: 14, color: t.muted),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// 48x24 track and 28x20 thumb matching switch.css.
class SpanSwitch extends StatelessWidget {
  const SpanSwitch({
    super.key,
    required this.isSelected,
    this.onSelectedChange,
    this.isDisabled = false,
    this.label,
    this.thumb,
    this.startContent,
    this.endContent,
    this.background,
  });
  final bool isSelected, isDisabled;
  final ValueChanged<bool>? onSelectedChange;
  final String? label;
  final Widget? thumb, startContent, endContent, background;
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    return _ControlTap(
      label: label,
      toggled: isSelected,
      onTap: isDisabled || onSelectedChange == null
          ? null
          : () => onSelectedChange!(!isSelected),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 48,
        height: 24,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: isSelected ? t.accent : t.defaultColor,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (background != null) Positioned.fill(child: background!),
            if (startContent != null && isSelected)
              PositionedDirectional(start: 3, top: 4, child: startContent!),
            if (endContent != null && !isSelected)
              PositionedDirectional(end: 3, top: 4, child: endContent!),
            AnimatedPositionedDirectional(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              start: isSelected ? 18 : 2,
              top: 2,
              width: 28,
              height: 20,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: t.accentForeground,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: _fieldShadow(t),
                ),
                child: thumb,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A native-sized Span slider, supporting single or range values, stepped
/// gestures and vertical tracks. Controlled by a single value or a value list.
class SpanSlider extends StatefulWidget {
  const SpanSlider({
    super.key,
    this.value,
    this.values,
    this.defaultValue = 30,
    this.defaultValues,
    this.minValue = 0,
    this.maxValue = 100,
    this.step = 1,
    this.onChange,
    this.onRangeChange,
    this.onChangeEnd,
    this.onRangeChangeEnd,
    this.orientation = Axis.horizontal,
    this.isDisabled = false,
    this.length = 180,
    this.label,
    this.formatValue,
    this.showOutput = true,
  }) : assert(maxValue > minValue),
       assert(step > 0);
  final double? value;
  final List<double>? values, defaultValues;
  final double defaultValue, minValue, maxValue, step, length;
  final ValueChanged<double>? onChange, onChangeEnd;
  final ValueChanged<List<double>>? onRangeChange, onRangeChangeEnd;
  final Axis orientation;
  final bool isDisabled, showOutput;
  final String? label;
  final String Function(double)? formatValue;
  @override
  State<SpanSlider> createState() => _SpanSliderState();
}

class _SpanSliderState extends State<SpanSlider> {
  late List<double> _local;
  int? _dragIndex;
  @override
  void initState() {
    super.initState();
    _local = List.of(widget.defaultValues ?? [widget.defaultValue]);
  }

  List<double> get _values =>
      widget.values ?? (widget.value == null ? _local : [widget.value!]);
  double _fraction(double n) =>
      ((n - widget.minValue) / (widget.maxValue - widget.minValue)).clamp(0, 1);
  double _snap(double raw) =>
      (((raw - widget.minValue) / widget.step).round() * widget.step +
              widget.minValue)
          .clamp(widget.minValue, widget.maxValue)
          .toDouble();
  void _change(int index, double value) {
    final next = List<double>.of(_values);
    final low = index > 0 ? next[index - 1] : widget.minValue;
    final high = index < next.length - 1 ? next[index + 1] : widget.maxValue;
    next[index] = _snap(value).clamp(low, high).toDouble();
    if (widget.values == null && widget.value == null) {
      setState(() => _local = next);
    }
    if (next.length == 1) {
      widget.onChange?.call(next.first);
    } else {
      widget.onRangeChange?.call(next);
    }
  }

  void _finish() {
    if (_values.length == 1) {
      widget.onChangeEnd?.call(_values.first);
    } else {
      widget.onRangeChangeEnd?.call(List.of(_values));
    }
    _dragIndex = null;
  }

  String _format(double v) =>
      widget.formatValue?.call(v) ??
      (v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2));
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    final horizontal = widget.orientation == Axis.horizontal;
    final values = _values;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final track = LayoutBuilder(
      builder: (context, constraints) {
        final size = horizontal ? constraints.maxWidth : constraints.maxHeight;
        final span = (size - 28).clamp(1.0, double.infinity);
        double pos(double v) {
          final f = _fraction(v);
          return 14 + span * (horizontal && !rtl ? f : 1 - f);
        }

        double valueAt(Offset p) {
          final raw = ((horizontal ? p.dx : p.dy) - 14) / span;
          final f = (horizontal && !rtl ? raw : 1 - raw).clamp(0.0, 1.0);
          return widget.minValue + f * (widget.maxValue - widget.minValue);
        }

        void update(Offset p) {
          final v = valueAt(p);
          _dragIndex ??= List.generate(values.length, (i) => i).reduce(
            (a, b) => (values[a] - v).abs() <= (values[b] - v).abs() ? a : b,
          );
          _change(_dragIndex!, v);
        }

        final positions = <double>[
          if (values.length == 1) pos(widget.minValue),
          ...values.map(pos),
        ]..sort();
        return Semantics(
          label: widget.label ?? 'Slider',
          value: values.map(_format).join(' – '),
          increasedValue: widget.isDisabled
              ? null
              : <double>[
                  _snap(values.first + widget.step)
                      .clamp(widget.minValue,
                          values.length > 1 ? values[1] : widget.maxValue)
                      .toDouble(),
                  ...values.skip(1),
                ].map(_format).join(' – '),
          decreasedValue: widget.isDisabled
              ? null
              : <double>[
                  _snap(values.first - widget.step)
                      .clamp(widget.minValue,
                          values.length > 1 ? values[1] : widget.maxValue)
                      .toDouble(),
                  ...values.skip(1),
                ].map(_format).join(' – '),
          enabled: !widget.isDisabled,
          onIncrease: widget.isDisabled
              ? null
              : () => _change(0, values.first + widget.step),
          onDecrease: widget.isDisabled
              ? null
              : () => _change(0, values.first - widget.step),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: widget.isDisabled
                ? null
                : (d) {
                    _dragIndex = null;
                    update(d.localPosition);
                  },
            onTapUp: widget.isDisabled ? null : (_) => _finish(),
            onHorizontalDragStart: widget.isDisabled || !horizontal
                ? null
                : (d) => update(d.localPosition),
            onHorizontalDragUpdate: widget.isDisabled || !horizontal
                ? null
                : (d) => update(d.localPosition),
            onHorizontalDragEnd: widget.isDisabled || !horizontal
                ? null
                : (_) => _finish(),
            onVerticalDragStart: widget.isDisabled || horizontal
                ? null
                : (d) => update(d.localPosition),
            onVerticalDragUpdate: widget.isDisabled || horizontal
                ? null
                : (d) => update(d.localPosition),
            onVerticalDragEnd: widget.isDisabled || horizontal
                ? null
                : (_) => _finish(),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: t.defaultColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                Positioned(
                  left: horizontal ? positions.first : 0,
                  top: horizontal ? 0 : positions.first,
                  width: horizontal ? positions.last - positions.first : 20,
                  height: horizontal ? 20 : positions.last - positions.first,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: t.accent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                for (int i = 0; i < values.length; i++)
                  Positioned(
                    left: horizontal ? pos(values[i]) - 14 : 0,
                    top: horizontal ? 0 : pos(values[i]) - 14,
                    width: horizontal ? 28 : 20,
                    height: horizontal ? 20 : 28,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: t.accent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: t.accentForeground,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: _fieldShadow(t),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
    final content = horizontal
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.label != null || widget.showOutput)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.label ?? '',
                      style: TextStyle(color: t.foreground),
                    ),
                    if (widget.showOutput)
                      Text(
                        values.map(_format).join(' – '),
                        style: TextStyle(
                          color: t.muted,
                          fontWeight: FontWeight.w500,
                          fontSize: 14,
                        ),
                      ),
                  ],
                ),
              const SizedBox(height: 8),
              SizedBox(height: 20, child: track),
            ],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.showOutput)
                Text(
                  values.map(_format).join(' – '),
                  style: TextStyle(color: t.muted, fontSize: 14),
                ),
              const SizedBox(height: 8),
              SizedBox(width: 20, height: widget.length, child: track),
            ],
          );
    return Opacity(opacity: widget.isDisabled ? .5 : 1, child: content);
  }
}

/// Select options display a label, optional description, and a check indicator.
class SpanSelectOption<T> {
  const SpanSelectOption(
    this.value,
    this.label, {
    this.description,
    this.isDisabled = false,
  });
  final T value;
  final String label;
  final String? description;
  final bool isDisabled;
}

enum SpanSelectPresentation { popover, bottomSheet, dialog }

class SpanSelect<T> extends StatefulWidget {
  const SpanSelect({
    super.key,
    required this.options,
    this.value,
    this.values,
    this.onValueChange,
    this.onValuesChange,
    this.selectionModeMultiple = false,
    this.isDisabled = false,
    this.placeholder = 'Select an option',
    this.listLabel,
    this.presentation = SpanSelectPresentation.popover,
    this.trigger,
  });
  final List<SpanSelectOption<T>> options;
  final T? value;
  final List<T>? values;
  final ValueChanged<T>? onValueChange;
  final ValueChanged<List<T>>? onValuesChange;
  final bool selectionModeMultiple, isDisabled;
  final String placeholder;
  final String? listLabel;
  final SpanSelectPresentation presentation;
  final Widget? trigger;
  @override
  State<SpanSelect<T>> createState() => _SpanSelectState<T>();
}

class _SpanSelectState<T> extends State<SpanSelect<T>> {
  final _anchor = GlobalKey();
  bool _open = false;
  List<T> _local = [];
  List<T> get _selected => widget.selectionModeMultiple
      ? (widget.values ?? _local)
      : (widget.value == null ? _local : [widget.value as T]);
  Future<void> _show() async {
    if (_open || widget.isDisabled) return;
    setState(() => _open = true);
    var chosen = List<T>.of(_selected);
    final t = SpanTokens.of(context);
    Widget content(BuildContext routeContext, StateSetter setLocal) {
      return ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 350),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.listLabel != null)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: Text(
                    widget.listLabel!,
                    style: TextStyle(
                      color: t.muted,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              for (final opt in widget.options)
                Semantics(
                  selected: chosen.contains(opt.value),
                  enabled: !opt.isDisabled,
                  button: true,
                  child: InkWell(
                    onTap: opt.isDisabled
                        ? null
                        : () {
                            if (widget.selectionModeMultiple) {
                              setLocal(() {
                                if (chosen.contains(opt.value)) {
                                  chosen.remove(opt.value);
                                } else {
                                  chosen.add(opt.value);
                                }
                              });
                              if (widget.values == null) {
                                setState(() => _local = List.of(chosen));
                              }
                              widget.onValuesChange?.call(List.of(chosen));
                            } else {
                              chosen = [opt.value];
                              if (widget.value == null) {
                                setState(() => _local = chosen);
                              }
                              widget.onValueChange?.call(opt.value);
                              Navigator.of(routeContext).pop();
                            }
                          },
                    borderRadius: BorderRadius.circular(10),
                    child: Opacity(
                      opacity: opt.isDisabled ? .5 : 1,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    opt.label,
                                    style: TextStyle(
                                      color: t.foreground,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  if (opt.description != null)
                                    Text(
                                      opt.description!,
                                      style: TextStyle(
                                        color: t.muted,
                                        fontSize: 14,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (chosen.contains(opt.value))
                              Icon(
                                Icons.check_rounded,
                                color: t.accent,
                                size: 20,
                              )
                            else
                              const SizedBox(width: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              if (widget.selectionModeMultiple)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed: () => Navigator.of(routeContext).pop(),
                    child: const Text('Done'),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    Widget inner(BuildContext routeContext) => StatefulBuilder(
      builder: (c, s) => Material(
        color: t.overlay,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: content(routeContext, s),
        ),
      ),
    );
    try {
      if (widget.presentation == SpanSelectPresentation.bottomSheet) {
        await showModalBottomSheet<void>(
          context: context,
          backgroundColor: t.overlay,
          builder: (c) => SafeArea(child: inner(c)),
        );
      } else if (widget.presentation == SpanSelectPresentation.dialog) {
        await showDialog<void>(
          context: context,
          builder: (c) => Dialog(backgroundColor: t.overlay, child: inner(c)),
        );
      } else {
        final box = _anchor.currentContext?.findRenderObject() as RenderBox?;
        final offset = box?.localToGlobal(Offset.zero) ?? Offset.zero;
        final width = box?.size.width ?? 240;
        final bottom = offset.dy + (box?.size.height ?? 48);
        await showGeneralDialog<void>(
          context: context,
          barrierDismissible: true,
          barrierLabel: 'Dismiss options',
          barrierColor: Colors.transparent,
          transitionDuration: const Duration(milliseconds: 180),
          pageBuilder: (c, _, _) => LayoutBuilder(
            builder: (c, bounds) {
              final y = bottom + 8 + 350 > bounds.maxHeight
                  ? (offset.dy - 358).clamp(12.0, bounds.maxHeight - 48)
                  : bottom + 8;
              return Stack(
                children: [
                  Positioned(
                    left: offset.dx.clamp(
                      8.0,
                      (bounds.maxWidth - width - 8).clamp(8.0, double.infinity),
                    ),
                    top: y.toDouble(),
                    width: width.clamp(100.0, bounds.maxWidth - 16),
                    child: inner(c),
                  ),
                ],
              );
            },
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _open = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    final labels = widget.options
        .where((o) => _selected.contains(o.value))
        .map((o) => o.label)
        .join(', ');
    return Semantics(
      button: true,
      expanded: _open,
      enabled: !widget.isDisabled,
      child: GestureDetector(
        key: _anchor,
        onTap: widget.isDisabled ? null : _show,
        child: Opacity(
          opacity: widget.isDisabled ? .5 : 1,
          child:
              widget.trigger ??
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: t.field,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: _fieldShadow(t),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        labels.isEmpty ? widget.placeholder : labels,
                        style: TextStyle(
                          fontSize: 16,
                          color: labels.isEmpty ? t.muted : t.foreground,
                        ),
                      ),
                    ),
                    AnimatedRotation(
                      turns: _open ? .5 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: Icon(
                        Icons.keyboard_arrow_down,
                        color: t.muted,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
        ),
      ),
    );
  }
}

class SpanTab<T> {
  const SpanTab(
    this.value,
    this.label,
    this.content, {
    this.icon,
    this.isDisabled = false,
  });
  final T value;
  final String label;
  final Widget content;
  final Widget? icon;
  final bool isDisabled;
}

class SpanTabs<T> extends StatelessWidget {
  const SpanTabs({
    super.key,
    required this.value,
    required this.tabs,
    required this.onValueChange,
    this.variant = SpanControlVariant.primary,
  });
  final T value;
  final List<SpanTab<T>> tabs;
  final ValueChanged<T> onValueChange;
  final SpanControlVariant variant;
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    final primary = variant == SpanControlVariant.primary;
    final selected = tabs.where((tab) => tab.value == value);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: primary ? const EdgeInsets.all(3) : EdgeInsets.zero,
          decoration: BoxDecoration(
            color: primary ? t.fill : null,
            borderRadius: primary ? BorderRadius.circular(24) : null,
            border: primary
                ? null
                : Border(bottom: BorderSide(color: t.border)),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final tab in tabs)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Semantics(
                      selected: tab.value == value,
                      button: true,
                      enabled: !tab.isDisabled,
                      child: InkWell(
                        onTap: tab.isDisabled
                            ? null
                            : () => onValueChange(tab.value),
                        borderRadius: BorderRadius.circular(24),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: primary && tab.value == value
                                ? t.segment
                                : Colors.transparent,
                            borderRadius: primary
                                ? BorderRadius.circular(24)
                                : null,
                            border: primary
                                ? null
                                : Border(
                                    bottom: BorderSide(
                                      width: 2,
                                      color: tab.value == value
                                          ? t.accent
                                          : Colors.transparent,
                                    ),
                                  ),
                            boxShadow: primary && tab.value == value
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: .05,
                                      ),
                                      blurRadius: 3,
                                      offset: const Offset(0, 1),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Opacity(
                            opacity: tab.isDisabled ? .5 : 1,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (tab.icon != null) ...[
                                  tab.icon!,
                                  const SizedBox(width: 6),
                                ],
                                Text(
                                  tab.label,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                    color: tab.value == value
                                        ? t.foreground
                                        : t.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (selected.isNotEmpty) selected.first.content,
      ],
    );
  }
}
