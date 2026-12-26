import 'package:flutter/material.dart';

import 'tokens.dart';

enum HeroActionSize { sm, md, lg }

enum HeroActionColor { accent, neutral, success, warning, danger }

enum HeroButtonVariant {
  primary,
  secondary,
  tertiary,
  outline,
  ghost,
  danger,
  dangerSoft,
}

enum HeroFeedbackVariant { scaleHighlight, scaleRipple, scale, none }

enum HeroAvatarVariant { standard, soft }

enum HeroChipVariant { primary, secondary, tertiary, soft }

enum HeroTagVariant { standard, surface }

enum HeroTagSelectionMode { none, single, multiple }

enum HeroTextType { h1, h2, h3, h4, h5, h6, body, bodySm, bodyXs, code }

double _size(HeroActionSize size, double sm, double md, double lg) =>
    switch (size) {
      HeroActionSize.sm => sm,
      HeroActionSize.md => md,
      HeroActionSize.lg => lg,
    };
Color _color(HeroTokens t, HeroActionColor color) => switch (color) {
  HeroActionColor.accent => t.accent,
  HeroActionColor.neutral => t.defaultColor,
  HeroActionColor.success => t.success,
  HeroActionColor.warning => t.warning,
  HeroActionColor.danger => t.danger,
};
Color _softForeground(HeroTokens t, HeroActionColor color) =>
    color == HeroActionColor.neutral
    ? t.foreground
    : Color.lerp(t.foreground, _color(t, color), switch (color) {
        HeroActionColor.warning => .65,
        HeroActionColor.success => .7,
        _ => .8,
      })!;

/// React Native PressableFeedback's scale, highlight and ripple variants.
class HeroPressableFeedback extends StatefulWidget {
  const HeroPressableFeedback({
    super.key,
    required this.child,
    this.onPressed,
    this.disabled = false,
    this.variant = HeroFeedbackVariant.scaleHighlight,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.scale = .985,
    this.highlightColor,
    this.semanticLabel,
    this.selected,
    this.button = true,
  });
  final Widget child;
  final VoidCallback? onPressed;
  final bool disabled;
  final HeroFeedbackVariant variant;
  final BorderRadius borderRadius;
  final double scale;
  final Color? highlightColor;
  final String? semanticLabel;
  final bool? selected;
  final bool button;
  @override
  State<HeroPressableFeedback> createState() => _HeroPressableFeedbackState();
}

class _HeroPressableFeedbackState extends State<HeroPressableFeedback> {
  bool _pressed = false;
  void _update(bool pressed) {
    if (_pressed != pressed && mounted) setState(() => _pressed = pressed);
  }

  @override
  Widget build(BuildContext context) {
    final active = !widget.disabled && widget.onPressed != null;
    final t = HeroTokens.of(context);
    final highlight = widget.variant == HeroFeedbackVariant.scaleHighlight;
    final ripple = widget.variant == HeroFeedbackVariant.scaleRipple;
    return Semantics(
      button: widget.button ? true : null,
      label: widget.semanticLabel,
      enabled: active,
      selected: widget.selected,
      child: AnimatedScale(
        scale: active && _pressed && widget.variant != HeroFeedbackVariant.none
            ? widget.scale
            : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Material(
          type: MaterialType.transparency,
          borderRadius: widget.borderRadius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: widget.borderRadius,
            onTap: active ? widget.onPressed : null,
            onHighlightChanged: active ? _update : null,
            highlightColor: highlight
                ? (widget.highlightColor ?? t.foreground.withValues(alpha: .08))
                : Colors.transparent,
            splashFactory: ripple
                ? InkRipple.splashFactory
                : NoSplash.splashFactory,
            splashColor:
                widget.highlightColor ?? t.foreground.withValues(alpha: .12),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Direct Dart equivalent of the Button root/label slots. A string label is
/// optional; custom children inherit the variant's default icon/text color.
class HeroButton extends StatelessWidget {
  const HeroButton({
    super.key,
    this.label,
    this.child,
    this.leading,
    this.trailing,
    this.onPressed,
    this.variant = HeroButtonVariant.primary,
    this.size = HeroActionSize.md,
    this.isIconOnly = false,
    this.disabled = false,
    this.feedbackVariant = HeroFeedbackVariant.scaleHighlight,
    this.semanticLabel,
    this.fullWidth = false,
  });
  final String? label;
  final Widget? child, leading, trailing;
  final VoidCallback? onPressed;
  final HeroButtonVariant variant;
  final HeroActionSize size;
  final bool isIconOnly, disabled, fullWidth;
  final HeroFeedbackVariant feedbackVariant;
  final String? semanticLabel;
  @override
  Widget build(BuildContext context) {
    final t = HeroTokens.of(context);
    final bg = switch (variant) {
      HeroButtonVariant.primary => t.accent,
      HeroButtonVariant.secondary ||
      HeroButtonVariant.tertiary => t.defaultColor,
      HeroButtonVariant.danger => t.danger,
      HeroButtonVariant.dangerSoft => t.danger.withValues(alpha: .15),
      _ => Colors.transparent,
    };
    final fg = switch (variant) {
      HeroButtonVariant.primary => t.accentForeground,
      HeroButtonVariant.secondary => _softForeground(t, HeroActionColor.accent),
      HeroButtonVariant.danger => t.dangerForeground,
      HeroButtonVariant.dangerSoft => _softForeground(
        t,
        HeroActionColor.danger,
      ),
      _ => t.foreground,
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
      child: HeroPressableFeedback(
        disabled: isDisabled,
        onPressed: onPressed,
        variant: feedbackVariant,
        borderRadius: radius,
        semanticLabel: semanticLabel,
        child: Ink(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: radius,
            border: variant == HeroButtonVariant.outline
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

class HeroCloseButton extends StatelessWidget {
  const HeroCloseButton({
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
    final t = HeroTokens.of(context);
    return Opacity(
      opacity: disabled || onPressed == null ? .5 : 1,
      child: HeroPressableFeedback(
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

class HeroLinkButton extends StatelessWidget {
  const HeroLinkButton({
    super.key,
    required this.label,
    this.onPressed,
    this.size = HeroActionSize.md,
    this.disabled = false,
    this.color,
    this.underline = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final HeroActionSize size;
  final bool disabled, underline;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final t = HeroTokens.of(context);
    return Opacity(
      opacity: disabled || onPressed == null ? .5 : 1,
      child: HeroPressableFeedback(
        onPressed: onPressed,
        disabled: disabled,
        variant: HeroFeedbackVariant.scale,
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

class HeroAvatar extends StatelessWidget {
  const HeroAvatar({
    super.key,
    this.fallback,
    this.image,
    this.size = HeroActionSize.md,
    this.variant = HeroAvatarVariant.standard,
    this.color = HeroActionColor.accent,
    this.semanticLabel,
  });
  final String? fallback;
  final ImageProvider? image;
  final HeroActionSize size;
  final HeroAvatarVariant variant;
  final HeroActionColor color;
  final String? semanticLabel;
  @override
  Widget build(BuildContext context) {
    final t = HeroTokens.of(context);
    final dim = _size(size, 40, 48, 64);
    final fg = _softForeground(t, color);
    final bg =
        variant == HeroAvatarVariant.soft && color != HeroActionColor.neutral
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

class HeroChip extends StatelessWidget {
  const HeroChip({
    super.key,
    required this.label,
    this.size = HeroActionSize.md,
    this.variant = HeroChipVariant.primary,
    this.color = HeroActionColor.accent,
    this.leading,
    this.trailing,
    this.onPressed,
    this.disabled = false,
  });
  final String label;
  final HeroActionSize size;
  final HeroChipVariant variant;
  final HeroActionColor color;
  final Widget? leading, trailing;
  final VoidCallback? onPressed;
  final bool disabled;
  @override
  Widget build(BuildContext context) {
    final t = HeroTokens.of(context);
    final bg = switch (variant) {
      HeroChipVariant.primary => _color(t, color),
      HeroChipVariant.secondary => t.defaultColor,
      HeroChipVariant.tertiary => Colors.transparent,
      HeroChipVariant.soft =>
        color == HeroActionColor.neutral
            ? t.defaultColor
            : _color(t, color).withValues(alpha: .15),
    };
    final fg = variant == HeroChipVariant.primary
        ? switch (color) {
            HeroActionColor.accent => t.accentForeground,
            HeroActionColor.danger => t.dangerForeground,
            HeroActionColor.neutral => t.foreground,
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
          : HeroPressableFeedback(
              onPressed: onPressed,
              disabled: disabled,
              borderRadius: radius,
              child: content,
            ),
    );
  }
}

class HeroTag {
  const HeroTag(this.id, this.label, {this.disabled = false});
  final String id, label;
  final bool disabled;
}

class HeroTagGroup extends StatelessWidget {
  const HeroTagGroup({
    super.key,
    required this.tags,
    this.selected = const {},
    this.onSelectionChanged,
    this.onRemove,
    this.size = HeroActionSize.md,
    this.variant = HeroTagVariant.standard,
    this.mode = HeroTagSelectionMode.multiple,
    this.disabled = false,
    this.semanticLabel,
    this.label,
    this.disallowEmptySelection = false,
  });
  final List<HeroTag> tags;
  final Set<String> selected;
  final ValueChanged<Set<String>>? onSelectionChanged;
  final ValueChanged<String>? onRemove;
  final HeroActionSize size;
  final HeroTagVariant variant;
  final HeroTagSelectionMode mode;
  final bool disabled, disallowEmptySelection;
  final String? semanticLabel, label;
  @override
  Widget build(BuildContext context) {
    final t = HeroTokens.of(context);
    final radius = BorderRadius.circular(_size(size, 12, 16, 24));
    return Semantics(
      label: semanticLabel ?? label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label != null) ...[
            HeroText(
              label!,
              type: HeroTextType.bodySm,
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
                        : variant == HeroTagVariant.surface
                        ? t.surface
                        : t.defaultColor,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        HeroPressableFeedback(
                          disabled: disabled || tag.disabled,
                          selected: selected.contains(tag.id),
                          borderRadius: radius,
                          onPressed:
                              mode == HeroTagSelectionMode.none ||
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
                                    if (mode == HeroTagSelectionMode.single) {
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
                                    ? _softForeground(t, HeroActionColor.accent)
                                    : t.foreground,
                              ),
                            ),
                          ),
                        ),
                        if (onRemove != null) ...[
                          HeroPressableFeedback(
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

class HeroText extends StatelessWidget {
  const HeroText(
    this.data, {
    super.key,
    this.type = HeroTextType.body,
    this.muted = false,
    this.weight,
    this.align = TextAlign.start,
    this.color,
    this.maxLines,
  });
  final String data;
  final HeroTextType type;
  final bool muted;
  final FontWeight? weight;
  final TextAlign align;
  final Color? color;
  final int? maxLines;
  @override
  Widget build(BuildContext context) {
    final t = HeroTokens.of(context);
    final (font, line) = switch (type) {
      HeroTextType.h1 => (36.0, 40.0),
      HeroTextType.h2 => (30.0, 36.0),
      HeroTextType.h3 => (24.0, 32.0),
      HeroTextType.h4 => (20.0, 28.0),
      HeroTextType.h5 => (18.0, 28.0),
      HeroTextType.h6 => (16.0, 24.0),
      HeroTextType.body => (16.0, 28.0),
      HeroTextType.bodySm => (14.0, 24.0),
      HeroTextType.bodyXs => (12.0, 20.0),
      HeroTextType.code => (14.0, 20.0),
    };
    final heading = type.index <= HeroTextType.h6.index;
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
        fontFamily: type == HeroTextType.code ? 'monospace' : null,
      ),
    );
    if (type == HeroTextType.code) {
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

class HeroDescription extends StatelessWidget {
  const HeroDescription(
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
    final t = HeroTokens.of(context);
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
