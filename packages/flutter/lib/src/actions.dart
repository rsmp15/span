import 'dart:math' as math;
import 'package:flutter/material.dart';

import 'tokens.dart';

enum SpanActionSize { sm, md, lg }

enum SpanActionColor { accent, neutral, success, warning, danger }

enum SpanButtonVariant {
  primary,
  secondary,
  tertiary,
  outline,
  ghost,
  danger,
  dangerSoft,
}

enum SpanFeedbackVariant { scaleHighlight, scaleRipple, scale, none }

enum SpanAvatarVariant { standard, soft }

enum SpanChipVariant { primary, secondary, tertiary, soft }

enum SpanTagVariant { standard, surface }

enum SpanTagSelectionMode { none, single, multiple }

enum SpanTextType { h1, h2, h3, h4, h5, h6, body, bodySm, bodyXs, code }

double _size(SpanActionSize size, double sm, double md, double lg) =>
    switch (size) {
      SpanActionSize.sm => sm,
      SpanActionSize.md => md,
      SpanActionSize.lg => lg,
    };
Color _color(SpanTokens t, SpanActionColor color) => switch (color) {
  SpanActionColor.accent => t.accent,
  SpanActionColor.neutral => t.defaultColor,
  SpanActionColor.success => t.success,
  SpanActionColor.warning => t.warning,
  SpanActionColor.danger => t.danger,
};
Color _softForeground(SpanTokens t, SpanActionColor color) =>
    color == SpanActionColor.neutral
    ? t.foreground
    : Color.lerp(t.foreground, _color(t, color), switch (color) {
        SpanActionColor.warning => .65,
        SpanActionColor.success => .7,
        _ => .8,
      })!;

/// React Native PressableFeedback's scale, highlight and ripple variants.
class SpanPressableFeedback extends StatefulWidget {
  const SpanPressableFeedback({
    super.key,
    required this.child,
    this.onPressed,
    this.disabled = false,
    this.variant = SpanFeedbackVariant.scaleHighlight,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.scale = .985,
    this.highlightColor,
    this.sourceHighlight = false,
    this.semanticLabel,
    this.selected,
    this.button = true,
  });
  final Widget child;
  final VoidCallback? onPressed;
  final bool disabled;
  final SpanFeedbackVariant variant;
  final BorderRadius borderRadius;
  final double scale;
  final Color? highlightColor;
  final bool sourceHighlight;
  final String? semanticLabel;
  final bool? selected;
  final bool button;
  @override
  State<SpanPressableFeedback> createState() => _SpanPressableFeedbackState();
}

class _SpanPressableFeedbackState extends State<SpanPressableFeedback> {
  bool _pressed = false;
  final _surfaceKey = GlobalKey();
  double _width = 300;

  void _update(bool pressed) {
    if (_pressed == pressed || !mounted) return;
    final box = _surfaceKey.currentContext?.findRenderObject();
    setState(() {
      _pressed = pressed;
      if (box is RenderBox && box.hasSize && box.size.width > 0) {
        _width = box.size.width;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final active = !widget.disabled && widget.onPressed != null;
    final t = SpanTokens.of(context);
    final highlight = widget.variant == SpanFeedbackVariant.scaleHighlight;
    final ripple = widget.variant == SpanFeedbackVariant.scaleRipple;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final pressed = active && _pressed && !reduce;
    final targetScale = 1 - (1 - widget.scale) * (300 / _width);
    final highlightColor = widget.highlightColor ?? t.foreground.withValues(alpha: .08);
    return Semantics(
      button: widget.button ? true : null,
      label: widget.semanticLabel,
      enabled: active,
      selected: widget.selected,
      child: AnimatedScale(
        key: const ValueKey('span-press-scale'),
        scale: pressed && widget.variant != SpanFeedbackVariant.none
            ? targetScale
            : 1,
        duration: reduce ? Duration.zero : const Duration(milliseconds: 300),
        curve: const Cubic(0, 0, .58, 1),
        child: Material(
          key: _surfaceKey,
          type: MaterialType.transparency,
          borderRadius: widget.borderRadius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: widget.borderRadius,
            onTap: active ? widget.onPressed : null,
            onHighlightChanged: active ? _update : null,
            highlightColor: highlight && !widget.sourceHighlight && !reduce
                ? highlightColor
                : Colors.transparent,
            splashFactory: ripple
                ? InkRipple.splashFactory
                : NoSplash.splashFactory,
            splashColor:
                widget.highlightColor ?? t.foreground.withValues(alpha: .12),
            child: widget.sourceHighlight && highlight
                ? Stack(children: [
                    Positioned.fill(child: IgnorePointer(child: AnimatedOpacity(
                      key: const ValueKey('span-button-highlight'),
                      opacity: pressed ? 1 : 0,
                      duration: reduce ? Duration.zero : const Duration(milliseconds: 200),
                      curve: Curves.easeInOutQuad,
                      child: ColoredBox(color: highlightColor),
                    ))),
                    widget.child,
                  ])
                : widget.child,
          ),
        ),
      ),
    );
  }
}

/// Oklab mixing matches the upstream CSS hover-token interpolation.
Color _oklabMix(Color first, Color second, double amount) {
  double linear(double v) => v <= .04045 ? v / 12.92 : math.pow((v + .055) / 1.055, 2.4).toDouble();
  double cube(double v) => math.pow(v, 1 / 3).toDouble();
  List<double> lab(Color c) {
    final r = linear(c.r), g = linear(c.g), b = linear(c.b);
    final l = cube(.4122214708 * r + .5363325363 * g + .0514459929 * b);
    final m = cube(.2119034982 * r + .6806995451 * g + .1073969566 * b);
    final s = cube(.0883024619 * r + .2817188376 * g + .6299787005 * b);
    return [.2104542553*l + .7936177850*m - .0040720468*s,
      1.9779984951*l - 2.4285922050*m + .4505937099*s,
      .0259040371*l + .7827717662*m - .8086757660*s];
  }
  final x = lab(first), y = lab(second);
  final v = List<double>.generate(3, (i) => x[i] + (y[i] - x[i]) * amount);
  final l0 = v[0] + .3963377774*v[1] + .2158037573*v[2];
  final m0 = v[0] - .1055613458*v[1] - .0638541728*v[2];
  final s0 = v[0] - .0894841775*v[1] - 1.2914855480*v[2];
  final l = l0*l0*l0, m = m0*m0*m0, s = s0*s0*s0;
  int srgb(double value) {
    final v = value.clamp(0.0, 1.0).toDouble();
    return ((v <= .0031308 ? 12.92*v : 1.055*math.pow(v, 1/2.4)-.055)*255).round().clamp(0,255).toInt();
  }
  return Color.fromARGB(255, srgb(4.0767416621*l - 3.3077115913*m + .2309699292*s),
    srgb(-1.2684380046*l + 2.6097574011*m - .3413193965*s),
    srgb(-.0041960863*l - .7034186147*m + 1.7076147010*s));
}

/// Direct Dart equivalent of the Button root/label slots. A string label is
/// optional; custom children inherit the variant's default icon/text color.
class SpanButton extends StatelessWidget {
  const SpanButton({
    super.key,
    this.label,
    this.child,
    this.leading,
    this.trailing,
    this.onPressed,
    this.variant = SpanButtonVariant.primary,
    this.size = SpanActionSize.md,
    this.isIconOnly = false,
    this.disabled = false,
    this.feedbackVariant = SpanFeedbackVariant.scaleHighlight,
    this.semanticLabel,
    this.fullWidth = false,
  });
  final String? label;
  final Widget? child, leading, trailing;
  final VoidCallback? onPressed;
  final SpanButtonVariant variant;
  final SpanActionSize size;
  final bool isIconOnly, disabled, fullWidth;
  final SpanFeedbackVariant feedbackVariant;
  final String? semanticLabel;
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    final bg = switch (variant) {
      SpanButtonVariant.primary => t.accent,
      SpanButtonVariant.secondary ||
      SpanButtonVariant.tertiary => t.defaultColor,
      SpanButtonVariant.danger => t.danger,
      SpanButtonVariant.dangerSoft => t.danger.withValues(alpha: .15),
      _ => Colors.transparent,
    };
    final fg = switch (variant) {
      SpanButtonVariant.primary => t.accentForeground,
      SpanButtonVariant.secondary => _softForeground(t, SpanActionColor.accent),
      SpanButtonVariant.danger => t.dangerForeground,
      SpanButtonVariant.dangerSoft => _softForeground(
        t,
        SpanActionColor.danger,
      ),
      _ => t.foreground,
    };
    final neutralHover = _oklabMix(t.defaultColor, t.foreground, .04);
    final hover = switch (variant) {
      SpanButtonVariant.primary => _oklabMix(t.accent, t.accentForeground, .10),
      SpanButtonVariant.secondary || SpanButtonVariant.tertiary => neutralHover,
      SpanButtonVariant.outline || SpanButtonVariant.ghost => neutralHover.withValues(alpha: .3),
      SpanButtonVariant.danger => _oklabMix(t.danger, t.dangerForeground, .10),
      SpanButtonVariant.dangerSoft => t.danger.withValues(alpha: .20),
    };
    final radius = BorderRadius.circular(_size(size, 24, 24, 32));
    final height = _size(size, 40, 48, 56);
    final isDisabled = disabled || onPressed == null;
    final children = <Widget>[
      ?leading,
      if (child != null) child! else if (label != null) Text(label!),
      ?trailing,
    ];
    return Opacity(
      opacity: isDisabled ? .5 : 1,
      child: SpanPressableFeedback(
        disabled: isDisabled,
        onPressed: onPressed,
        variant: feedbackVariant,
        borderRadius: radius,
        sourceHighlight: true,
        highlightColor: hover,
        semanticLabel: semanticLabel,
        child: Ink(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: radius,
            border: variant == SpanButtonVariant.outline
                ? Border.all(color: t.border)
                : null,
          ),
          height: height,
          width: fullWidth
              ? double.infinity
              : isIconOnly
              ? height
              : null,
          padding: EdgeInsets.symmetric(
            horizontal: isIconOnly ? 0 : _size(size, 14, 16, 20),
          ),
          child: Center(
            widthFactor: fullWidth || isIconOnly ? null : 1,
            child: DefaultTextStyle.merge(
              style: TextStyle(
                color: fg,
                fontSize: _size(size, 14, 16, 18),
                fontWeight: FontWeight.w500,
              ),
              child: IconTheme(
                data: IconThemeData(color: fg, size: _size(size, 16, 20, 24)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < children.length; i++) ...[
                      if (i > 0) SizedBox(width: _size(size, 6, 8, 10)),
                      children[i],
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SpanCloseButton extends StatelessWidget {
  const SpanCloseButton({
    super.key,
    this.onPressed,
    this.disabled = false,
    this.iconSize = 18,
    this.iconColor,
    this.semanticLabel = 'Close',
    this.child,
  });
  final VoidCallback? onPressed;
  final bool disabled;
  final double iconSize;
  final Color? iconColor;
  final String semanticLabel;
  final Widget? child;
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    return Opacity(
      opacity: disabled || onPressed == null ? .5 : 1,
      child: SpanPressableFeedback(
        disabled: disabled,
        onPressed: onPressed,
        semanticLabel: semanticLabel,
        borderRadius: BorderRadius.circular(24),
        child: Ink(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: t.defaultColor,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Center(
            child:
                child ??
                Icon(Icons.close, size: iconSize, color: iconColor ?? t.muted),
          ),
        ),
      ),
    );
  }
}

class SpanLinkButton extends StatelessWidget {
  const SpanLinkButton({
    super.key,
    required this.label,
    this.onPressed,
    this.size = SpanActionSize.md,
    this.disabled = false,
    this.color,
    this.underline = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final SpanActionSize size;
  final bool disabled, underline;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    return Opacity(
      opacity: disabled || onPressed == null ? .5 : 1,
      child: SpanPressableFeedback(
        onPressed: onPressed,
        disabled: disabled,
        variant: SpanFeedbackVariant.scale,
        borderRadius: BorderRadius.zero,
        child: Text(
          label,
          style: TextStyle(
            color: color ?? t.foreground,
            fontSize: _size(size, 14, 16, 18),
            fontWeight: FontWeight.w500,
            decoration: underline ? TextDecoration.underline : null,
          ),
        ),
      ),
    );
  }
}

class SpanAvatar extends StatelessWidget {
  const SpanAvatar({
    super.key,
    this.fallback,
    this.image,
    this.size = SpanActionSize.md,
    this.variant = SpanAvatarVariant.standard,
    this.color = SpanActionColor.accent,
    this.semanticLabel,
  });
  final String? fallback;
  final ImageProvider? image;
  final SpanActionSize size;
  final SpanAvatarVariant variant;
  final SpanActionColor color;
  final String? semanticLabel;
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    final dim = _size(size, 40, 48, 64);
    final fg = _softForeground(t, color);
    final bg =
        variant == SpanAvatarVariant.soft && color != SpanActionColor.neutral
        ? _color(t, color).withValues(alpha: .15)
        : t.defaultColor;
    final fb = Center(
      child: fallback == null || fallback!.isEmpty
          ? Icon(Icons.person_outline, color: fg, size: _size(size, 20, 24, 32))
          : Text(
              fallback!,
              style: TextStyle(
                color: fg,
                fontWeight: FontWeight.w500,
                fontSize: _size(size, 12, 14, 16),
              ),
            ),
    );
    return Semantics(
      label: semanticLabel,
      image: image != null,
      child: Container(
        width: dim,
        height: dim,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        child: image == null
            ? fb
            : Image(
                image: image!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fb,
                frameBuilder: (_, child, frame, synchronous) =>
                    frame != null || synchronous ? child : fb,
              ),
      ),
    );
  }
}

class SpanChip extends StatelessWidget {
  const SpanChip({
    super.key,
    required this.label,
    this.size = SpanActionSize.md,
    this.variant = SpanChipVariant.primary,
    this.color = SpanActionColor.accent,
    this.leading,
    this.trailing,
    this.onPressed,
    this.disabled = false,
  });
  final String label;
  final SpanActionSize size;
  final SpanChipVariant variant;
  final SpanActionColor color;
  final Widget? leading, trailing;
  final VoidCallback? onPressed;
  final bool disabled;
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    final bg = switch (variant) {
      SpanChipVariant.primary => _color(t, color),
      SpanChipVariant.secondary => t.defaultColor,
      SpanChipVariant.tertiary => Colors.transparent,
      SpanChipVariant.soft =>
        color == SpanActionColor.neutral
            ? t.defaultColor
            : _color(t, color).withValues(alpha: .15),
    };
    final fg = variant == SpanChipVariant.primary
        ? switch (color) {
            SpanActionColor.accent => t.accentForeground,
            SpanActionColor.danger => t.dangerForeground,
            SpanActionColor.neutral => t.foreground,
            _ => const Color(0xff18181b),
          }
        : _softForeground(t, color);
    final radius = BorderRadius.circular(_size(size, 12, 16, 24));
    final content = Ink(
      padding: EdgeInsets.symmetric(
        horizontal: _size(size, 8, 12, 16),
        vertical: _size(size, 2, 4, 6),
      ),
      decoration: BoxDecoration(color: bg, borderRadius: radius),
      child: IconTheme(
        data: IconThemeData(size: _size(size, 12, 14, 16), color: fg),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 4)],
            Text(
              label,
              style: TextStyle(
                color: fg,
                fontWeight: FontWeight.w500,
                fontSize: _size(size, 12, 14, 16),
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 4), trailing!],
          ],
        ),
      ),
    );
    return Opacity(
      opacity: disabled ? .5 : 1,
      child: onPressed == null
          ? Material(type: MaterialType.transparency, child: content)
          : SpanPressableFeedback(
              onPressed: onPressed,
              disabled: disabled,
              borderRadius: radius,
              child: content,
            ),
    );
  }
}

class SpanTag {
  const SpanTag(this.id, this.label, {this.disabled = false});
  final String id, label;
  final bool disabled;
}

class SpanTagGroup extends StatelessWidget {
  const SpanTagGroup({
    super.key,
    required this.tags,
    this.selected = const {},
    this.onSelectionChanged,
    this.onRemove,
    this.size = SpanActionSize.md,
    this.variant = SpanTagVariant.standard,
    this.mode = SpanTagSelectionMode.multiple,
    this.disabled = false,
    this.semanticLabel,
    this.label,
    this.disallowEmptySelection = false,
  });
  final List<SpanTag> tags;
  final Set<String> selected;
  final ValueChanged<Set<String>>? onSelectionChanged;
  final ValueChanged<String>? onRemove;
  final SpanActionSize size;
  final SpanTagVariant variant;
  final SpanTagSelectionMode mode;
  final bool disabled, disallowEmptySelection;
  final String? semanticLabel, label;
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    final radius = BorderRadius.circular(_size(size, 12, 16, 24));
    return Semantics(
      label: semanticLabel ?? label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label != null) ...[
            SpanText(
              label!,
              type: SpanTextType.bodySm,
              weight: FontWeight.w500,
            ),
            const SizedBox(height: 12),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final tag in tags)
                Opacity(
                  opacity: disabled || tag.disabled ? .5 : 1,
                  child: Material(
                    borderRadius: radius,
                    color: selected.contains(tag.id)
                        ? t.accent.withValues(alpha: .15)
                        : variant == SpanTagVariant.surface
                        ? t.surface
                        : t.defaultColor,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SpanPressableFeedback(
                          disabled: disabled || tag.disabled,
                          selected: selected.contains(tag.id),
                          borderRadius: radius,
                          onPressed:
                              mode == SpanTagSelectionMode.none ||
                                  onSelectionChanged == null
                              ? null
                              : () {
                                  final next = <String>{...selected};
                                  if (next.contains(tag.id)) {
                                    if (disallowEmptySelection &&
                                        next.length == 1) {
                                      return;
                                    }
                                    next.remove(tag.id);
                                  } else {
                                    if (mode == SpanTagSelectionMode.single) {
                                      next.clear();
                                    }
                                    next.add(tag.id);
                                  }
                                  onSelectionChanged!(next);
                                },
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: _size(size, 8, 10, 12),
                              vertical: _size(size, 2, 4, 6),
                            ),
                            child: Text(
                              tag.label,
                              style: TextStyle(
                                fontSize: _size(size, 12, 14, 16),
                                fontWeight: FontWeight.w500,
                                color: selected.contains(tag.id)
                                    ? _softForeground(t, SpanActionColor.accent)
                                    : t.foreground,
                              ),
                            ),
                          ),
                        ),
                        if (onRemove != null) ...[
                          SpanPressableFeedback(
                            onPressed: () => onRemove!(tag.id),
                            disabled: disabled || tag.disabled,
                            semanticLabel: 'Remove ${tag.label}',
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(
                                Icons.close,
                                size: 12,
                                color: t.muted,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class SpanText extends StatelessWidget {
  const SpanText(
    this.data, {
    super.key,
    this.type = SpanTextType.body,
    this.muted = false,
    this.weight,
    this.align = TextAlign.start,
    this.color,
    this.maxLines,
  });
  final String data;
  final SpanTextType type;
  final bool muted;
  final FontWeight? weight;
  final TextAlign align;
  final Color? color;
  final int? maxLines;
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    final (font, line) = switch (type) {
      SpanTextType.h1 => (36.0, 40.0),
      SpanTextType.h2 => (30.0, 36.0),
      SpanTextType.h3 => (24.0, 32.0),
      SpanTextType.h4 => (20.0, 28.0),
      SpanTextType.h5 => (18.0, 28.0),
      SpanTextType.h6 => (16.0, 24.0),
      SpanTextType.body => (16.0, 28.0),
      SpanTextType.bodySm => (14.0, 24.0),
      SpanTextType.bodyXs => (12.0, 20.0),
      SpanTextType.code => (14.0, 20.0),
    };
    final heading = type.index <= SpanTextType.h6.index;
    final text = Text(
      data,
      maxLines: maxLines,
      textAlign: align,
      style: TextStyle(
        color: color ?? (muted ? t.muted : t.foreground),
        fontSize: font,
        height: line / font,
        letterSpacing: heading ? -.025 * font : null,
        fontWeight: weight ?? (heading ? FontWeight.w600 : FontWeight.w400),
        fontFamily: type == SpanTextType.code ? 'monospace' : null,
      ),
    );
    if (type == SpanTextType.code) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: t.defaultColor,
            borderRadius: BorderRadius.circular(6),
          ),
          child: text,
        ),
      );
    }
    return heading ? Semantics(header: true, child: text) : text;
  }
}

class SpanDescription extends StatelessWidget {
  const SpanDescription(
    this.data, {
    super.key,
    this.isInvalid = false,
    this.isDisabled = false,
    this.isInsideField = false,
  });
  final String data;
  final bool isInvalid, isDisabled, isInsideField;
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    return Opacity(
      opacity: isDisabled ? .5 : 1,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: isInsideField ? 6 : 0),
        child: Text(
          data,
          textAlign: TextAlign.start,
          style: TextStyle(
            fontSize: 14,
            height: 20 / 14,
            color: isInvalid ? t.danger : t.muted,
          ),
        ),
      ),
    );
  }
}
