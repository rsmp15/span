import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'tokens.dart';

/// Flutter equivalents of the HeroUI Native 1.1.2 container primitives.
/// Reference: upstream 13a45304 (Apache 2.0).
enum HeroSurfaceVariant { standard, secondary, tertiary, transparent }

enum HeroAccordionVariant { standard, surface }

class HeroSurface extends StatelessWidget {
  const HeroSurface({
    super.key,
    required this.child,
    this.variant = HeroSurfaceVariant.standard,
    this.padding = const EdgeInsets.all(16),
    this.radius = 24,
    this.background,
    this.border,
  });
  final Widget child;
  final HeroSurfaceVariant variant;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Widget? background;
  final BoxBorder? border;
  @override
  Widget build(BuildContext context) {
    final t = HeroTokens.of(context);
    final color = switch (variant) {
      HeroSurfaceVariant.standard => t.surface,
      HeroSurfaceVariant.secondary => t.surfaceSecondary,
      HeroSurfaceVariant.tertiary => t.surfaceTertiary,
      HeroSurfaceVariant.transparent => Colors.transparent,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border:
            border ??
            (variant == HeroSurfaceVariant.standard
                ? Border.all(
                    color: t.foreground.withValues(alpha: t.dark ? .14 : .04),
                  )
                : null),
        boxShadow: variant == HeroSurfaceVariant.standard
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: t.dark ? .4 : .04),
                  offset: const Offset(0, 1),
                  blurRadius: 2,
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          children: [
            if (background != null) Positioned.fill(child: background!),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

class HeroCard extends StatelessWidget {
  const HeroCard({
    super.key,
    this.header,
    required this.body,
    this.footer,
    this.variant = HeroSurfaceVariant.standard,
    this.background,
    this.padding = const EdgeInsets.all(16),
    this.gap = 0,
  });
  final Widget? header, footer, background;
  final Widget body;
  final HeroSurfaceVariant variant;
  final EdgeInsetsGeometry padding;
  final double gap;
  @override
  Widget build(BuildContext context) => HeroSurface(
    variant: variant,
    padding: padding,
    background: background,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (header != null) ...[
          Align(alignment: AlignmentDirectional.centerStart, child: header!),
          SizedBox(height: gap),
        ],
        body,
        if (footer != null) ...[SizedBox(height: gap), footer!],
      ],
    ),
  );
}

class HeroCardTitle extends StatelessWidget {
  const HeroCardTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 18,
      height: 28 / 18,
      fontWeight: FontWeight.w500,
      color: HeroTokens.of(context).foreground,
    ),
  );
}

class HeroCardDescription extends StatelessWidget {
  const HeroCardDescription(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 16,
      height: 1.5,
      color: HeroTokens.of(context).muted,
    ),
  );
}

class HeroSeparator extends StatelessWidget {
  const HeroSeparator({
    super.key,
    this.orientation = Axis.horizontal,
    this.thick = false,
    this.thickness,
    this.length,
    this.color,
  });
  final Axis orientation;
  final bool thick;
  final double? thickness, length;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final size =
        thickness ?? (thick ? 6 : 1 / MediaQuery.devicePixelRatioOf(context));
    final fill = color ?? HeroTokens.of(context).separator;
    return ColoredBox(
      color: fill,
      child: SizedBox(
        width: orientation == Axis.horizontal
            ? length ?? double.infinity
            : size,
        height: orientation == Axis.horizontal
            ? size
            : length ?? double.infinity,
      ),
    );
  }
}

class HeroListGroup extends StatelessWidget {
  const HeroListGroup({
    super.key,
    required this.children,
    this.variant = HeroSurfaceVariant.standard,
    this.dividers = false,
  });
  final List<Widget> children;
  final HeroSurfaceVariant variant;
  final bool dividers;
  @override
  Widget build(BuildContext context) => HeroSurface(
    variant: variant,
    padding: EdgeInsets.zero,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0 && dividers)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: HeroSeparator(),
            ),
          children[i],
        ],
      ],
    ),
  );
}

class HeroListGroupItem extends StatelessWidget {
  const HeroListGroupItem({
    super.key,
    required this.title,
    this.description,
    this.prefix,
    this.suffix,
    this.showSuffix = true,
    this.onTap,
    this.enabled = true,
  });
  final String title;
  final String? description;
  final Widget? prefix, suffix;
  final bool showSuffix, enabled;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final t = HeroTokens.of(context);
    return Semantics(
      button: onTap != null,
      enabled: enabled,
      child: Opacity(
        opacity: enabled ? 1 : .5,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: enabled ? onTap : null,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  if (prefix != null) ...[prefix!, const SizedBox(width: 12)],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 16,
                            height: 1.5,
                            fontWeight: FontWeight.w500,
                            color: t.foreground,
                          ),
                        ),
                        if (description != null)
                          Text(
                            description!,
                            style: TextStyle(
                              fontSize: 14,
                              height: 20 / 14,
                              color: t.muted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (showSuffix) ...[
                    const SizedBox(width: 12),
                    suffix ??
                        Icon(Icons.chevron_right, size: 16, color: t.muted),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HeroAccordionItem {
  const HeroAccordionItem({
    required this.value,
    required this.title,
    required this.content,
    this.disabled = false,
    this.prefix,
    this.indicator,
  });
  final String value;
  final Widget title, content;
  final bool disabled;
  final Widget? prefix;
  final Widget Function(bool expanded)? indicator;
}

class HeroAccordion extends StatefulWidget {
  const HeroAccordion({
    super.key,
    required this.items,
    this.multiple = false,
    this.collapsible = true,
    this.defaultValues = const {},
    this.values,
    this.onChanged,
    this.variant = HeroAccordionVariant.standard,
    this.hideSeparator = false,
    this.animated = true,
  });
  final List<HeroAccordionItem> items;
  final bool multiple, collapsible, hideSeparator, animated;
  final Set<String> defaultValues;
  final Set<String>? values;
  final ValueChanged<Set<String>>? onChanged;
  final HeroAccordionVariant variant;
  @override
  State<HeroAccordion> createState() => _HeroAccordionState();
}

class _HeroAccordionState extends State<HeroAccordion> {
  late Set<String> _current = Set.of(widget.defaultValues);
  Set<String> get current => widget.values ?? _current;
  void toggle(String id) {
    final next = Set<String>.of(current);
    if (next.contains(id)) {
      if (!widget.multiple && !widget.collapsible) return;
      next.remove(id);
    } else {
      if (!widget.multiple) next.clear();
      next.add(id);
    }
    if (widget.values == null) setState(() => _current = next);
    widget.onChanged?.call(Set.unmodifiable(next));
  }

  @override
  Widget build(BuildContext context) {
    final t = HeroTokens.of(context);
    final surface = widget.variant == HeroAccordionVariant.surface;
    final pad = surface ? 20.0 : 12.0;
    final duration = widget.animated
        ? const Duration(milliseconds: 200)
        : Duration.zero;
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < widget.items.length; i++) ...[
          if (i > 0 && !widget.hideSeparator)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: surface ? 12 : 0),
              child: const HeroSeparator(),
            ),
          Semantics(
            button: true,
            expanded: current.contains(widget.items[i].value),
            enabled: !widget.items[i].disabled,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: widget.items[i].disabled
                    ? null
                    : () => toggle(widget.items[i].value),
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 16, horizontal: pad),
                  child: Opacity(
                    opacity: widget.items[i].disabled ? .5 : 1,
                    child: Row(
                      children: [
                        if (widget.items[i].prefix != null) ...[
                          widget.items[i].prefix!,
                          const SizedBox(width: 16),
                        ],
                        Expanded(child: widget.items[i].title),
                        const SizedBox(width: 16),
                        widget.items[i].indicator?.call(
                              current.contains(widget.items[i].value),
                            ) ??
                            AnimatedRotation(
                              turns: current.contains(widget.items[i].value)
                                  ? .5
                                  : 0,
                              duration: duration,
                              child: Icon(
                                Icons.keyboard_arrow_down,
                                size: 16,
                                color: t.muted,
                              ),
                            ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: duration,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: current.contains(widget.items[i].value)
                ? SizedBox(
                    width: double.infinity,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(pad, 0, pad, 16),
                      child: widget.items[i].content,
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ],
    );
    return surface ? HeroSurface(padding: EdgeInsets.zero, child: body) : body;
  }
}

/// iOS uses backdrop blur; Android uses the opaque, theme-token fallback as in upstream.
class HeroGlassView extends StatelessWidget {
  const HeroGlassView({
    super.key,
    this.child,
    this.intensity = 25,
    this.fallbackColor,
    this.tint,
    this.forceFallbackColor = false,
    this.radius = 24,
  });
  final Widget? child;
  final double intensity, radius;
  final Color? fallbackColor, tint;
  final bool forceFallbackColor;
  @override
  Widget build(BuildContext context) {
    final t = HeroTokens.of(context);
    final fallback = Color.alphaBlend(fallbackColor ?? t.overlay, t.background);
    final blur =
        !forceFallbackColor && Theme.of(context).platform == TargetPlatform.iOS;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: blur
          ? BackdropFilter(
              filter: ui.ImageFilter.blur(
                sigmaX: intensity / 2,
                sigmaY: intensity / 2,
              ),
              child: ColoredBox(
                color: tint ?? fallback.withValues(alpha: .68),
                child: child ?? const SizedBox.expand(),
              ),
            )
          : ColoredBox(
              color: fallback,
              child: child ?? const SizedBox.expand(),
            ),
    );
  }
}

class HeroThemeBackground extends StatelessWidget {
  const HeroThemeBackground({
    super.key,
    this.child,
    this.glass = false,
    this.fallbackColor,
    this.forceFallbackColor = false,
  });
  final Widget? child;
  final bool glass, forceFallbackColor;
  final Color? fallbackColor;
  @override
  Widget build(BuildContext context) =>
      child ??
      (glass
          ? HeroGlassView(
              fallbackColor: fallbackColor,
              forceFallbackColor: forceFallbackColor,
            )
          : const SizedBox.shrink());
}

enum HeroScrollShadowVisibility { both, start, end, none }

class HeroScrollShadow extends StatefulWidget {
  const HeroScrollShadow({
    super.key,
    required this.child,
    this.size = 50,
    this.orientation = Axis.vertical,
    this.visibility = HeroScrollShadowVisibility.both,
    this.color,
    this.isEnabled = true,
    this.animated = true,
  });
  final Widget child;
  final double size;
  final Axis orientation;
  final HeroScrollShadowVisibility visibility;
  final Color? color;
  final bool isEnabled, animated;
  @override
  State<HeroScrollShadow> createState() => _HeroScrollShadowState();
}

class _HeroScrollShadowState extends State<HeroScrollShadow> {
  bool _start = false, _end = false;
  void _update(ScrollMetrics metrics) {
    if (metrics.axis != widget.orientation) return;
    final start = metrics.extentBefore > 1, end = metrics.extentAfter > 1;
    if (start != _start || end != _end) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && (start != _start || end != _end)) {
          setState(() {
            _start = start;
            _end = end;
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final fill = widget.color ?? HeroTokens.of(context).background;
    final horizontal = widget.orientation == Axis.horizontal;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final reversed = horizontal && rtl;
    Widget edge(bool start) {
      final edgeStart = start != reversed;
      final begin = horizontal
          ? (edgeStart ? Alignment.centerLeft : Alignment.centerRight)
          : (start ? Alignment.topCenter : Alignment.bottomCenter);
      final end = horizontal
          ? (edgeStart ? Alignment.centerRight : Alignment.centerLeft)
          : (start ? Alignment.bottomCenter : Alignment.topCenter);
      final visible =
          widget.isEnabled &&
          widget.visibility != HeroScrollShadowVisibility.none &&
          (start ? _start : _end) &&
          (widget.visibility == HeroScrollShadowVisibility.both ||
              widget.visibility ==
                  (start
                      ? HeroScrollShadowVisibility.start
                      : HeroScrollShadowVisibility.end));
      return Positioned(
        left: horizontal ? (edgeStart ? 0 : null) : 0,
        right: horizontal ? (edgeStart ? null : 0) : 0,
        top: horizontal ? 0 : (start ? 0 : null),
        bottom: horizontal ? 0 : (start ? null : 0),
        width: horizontal ? widget.size : null,
        height: horizontal ? null : widget.size,
        child: IgnorePointer(
          child: AnimatedOpacity(
            key: ValueKey(start ? 'hero-shadow-start' : 'hero-shadow-end'),
            opacity: visible ? 1 : 0,
            duration: widget.animated
                ? const Duration(milliseconds: 200)
                : Duration.zero,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: begin,
                  end: end,
                  colors: [fill, fill.withValues(alpha: 0)],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (n) {
        if (n.depth == 0) _update(n.metrics);
        return false;
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.depth == 0) _update(n.metrics);
          return false;
        },
        child: Stack(children: [widget.child, edge(true), edge(false)]),
      ),
    );
  }
}

enum HeroSkeletonVariant { shimmer, pulse, none }

class _SkeletonSettings extends InheritedWidget {
  const _SkeletonSettings({
    required this.loading,
    required this.variant,
    required this.progress,
    required super.child,
  });
  final bool loading;
  final HeroSkeletonVariant variant;
  final Animation<double> progress;
  static _SkeletonSettings? of(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<_SkeletonSettings>();
  @override
  bool updateShouldNotify(_SkeletonSettings old) =>
      loading != old.loading ||
      variant != old.variant ||
      progress != old.progress;
}

class HeroSkeleton extends StatefulWidget {
  const HeroSkeleton({
    super.key,
    this.child,
    this.isLoading,
    this.variant,
    this.width,
    this.height,
    this.radius = 8,
    this.duration,
    this.speed = 1,
    this.highlightColor,
    this.minOpacity = .5,
    this.maxOpacity = 1,
  });
  final Widget? child;
  final bool? isLoading;
  final HeroSkeletonVariant? variant;
  final double? width, height;
  final double radius, speed, minOpacity, maxOpacity;
  final Duration? duration;
  final Color? highlightColor;
  @override
  State<HeroSkeleton> createState() => _HeroSkeletonState();
}

class _HeroSkeletonState extends State<HeroSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  bool _own = false;
  void _sync(bool own, HeroSkeletonVariant variant) {
    final duration =
        widget.duration ??
        Duration(
          milliseconds: variant == HeroSkeletonVariant.pulse ? 1000 : 1500,
        );
    final time = Duration(
      milliseconds: (duration.inMilliseconds / math.max(.01, widget.speed))
          .round()
          .clamp(1, 1000000)
          .toInt(),
    );
    if (_controller.duration != time || _own != own) {
      _controller.stop();
      _controller.duration = time;
      _own = own;
      if (own) _controller.repeat();
    }
  }

  @override
  Widget build(BuildContext context) {
    final group = _SkeletonSettings.of(context);
    final loading = widget.isLoading ?? group?.loading ?? true;
    final variant =
        widget.variant ?? group?.variant ?? HeroSkeletonVariant.shimmer;
    final motion =
        !MediaQuery.disableAnimationsOf(context) &&
        variant != HeroSkeletonVariant.none &&
        loading;
    _sync(group == null && motion, variant);
    if (!loading) return widget.child ?? const SizedBox.shrink();
    final t = HeroTokens.of(context);
    final base = t.muted.withValues(alpha: .3);
    final progress = group?.progress ?? _controller;
    Widget frame(double v) {
      final x = v * 4 - 2;
      final pulse =
          widget.minOpacity +
          (widget.maxOpacity - widget.minOpacity) * (1 - (2 * v - 1).abs());
      return Semantics(
        label: 'Loading',
        child: Opacity(
          opacity: motion && variant == HeroSkeletonVariant.pulse
              ? pulse.clamp(0, 1).toDouble()
              : 1,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(widget.radius),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: base,
                gradient: motion && variant == HeroSkeletonVariant.shimmer
                    ? LinearGradient(
                        begin: Alignment(x - 1, 0),
                        end: Alignment(x + 1, 0),
                        colors: [
                          base,
                          widget.highlightColor ??
                              t.foreground.withValues(alpha: .14),
                          base,
                        ],
                      )
                    : null,
              ),
              child: SizedBox(
                width: widget.width,
                height: widget.height ?? (widget.child == null ? 20 : null),
                child: widget.child == null
                    ? null
                    : Opacity(opacity: 0, child: widget.child),
              ),
            ),
          ),
        ),
      );
    }

    return motion
        ? AnimatedBuilder(
            animation: progress,
            builder: (_, _) => frame(progress.value),
          )
        : frame(.5);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class HeroSkeletonGroup extends StatefulWidget {
  const HeroSkeletonGroup({
    super.key,
    required this.child,
    this.isLoading = true,
    this.variant = HeroSkeletonVariant.shimmer,
    this.isSkeletonOnly = false,
    this.duration,
  });
  final Widget child;
  final bool isLoading, isSkeletonOnly;
  final HeroSkeletonVariant variant;
  final Duration? duration;
  @override
  State<HeroSkeletonGroup> createState() => _HeroSkeletonGroupState();
}

class _HeroSkeletonGroupState extends State<HeroSkeletonGroup>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  @override
  Widget build(BuildContext context) {
    final duration =
        widget.duration ??
        Duration(
          milliseconds: widget.variant == HeroSkeletonVariant.pulse
              ? 1000
              : 1500,
        );
    if (_controller.duration != duration) {
      _controller.stop();
      _controller.duration = duration;
    }
    final animate =
        widget.isLoading &&
        widget.variant != HeroSkeletonVariant.none &&
        !MediaQuery.disableAnimationsOf(context);
    if (animate && !_controller.isAnimating) _controller.repeat();
    if (!animate && _controller.isAnimating) _controller.stop();
    if (widget.isSkeletonOnly && !widget.isLoading) {
      return const SizedBox.shrink();
    }
    return _SkeletonSettings(
      loading: widget.isLoading,
      variant: widget.variant,
      progress: _controller,
      child: widget.child,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

enum HeroSpinnerSize { sm, md, lg }

enum HeroSpinnerColor { standard, success, warning, danger }

class HeroSpinner extends StatefulWidget {
  const HeroSpinner({
    super.key,
    this.size = HeroSpinnerSize.md,
    this.color = HeroSpinnerColor.standard,
    this.customColor,
    this.isLoading = true,
    this.speed = 1,
    this.child,
  });
  final HeroSpinnerSize size;
  final HeroSpinnerColor color;
  final Color? customColor;
  final bool isLoading;
  final double speed;
  final Widget? child;
  @override
  State<HeroSpinner> createState() => _HeroSpinnerState();
}

class _HeroSpinnerState extends State<HeroSpinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  @override
  Widget build(BuildContext context) {
    final t = HeroTokens.of(context);
    final size = switch (widget.size) {
      HeroSpinnerSize.sm => 16.0,
      HeroSpinnerSize.md => 24.0,
      HeroSpinnerSize.lg => 32.0,
    };
    final color =
        widget.customColor ??
        switch (widget.color) {
          HeroSpinnerColor.standard => t.foreground,
          HeroSpinnerColor.success => t.success,
          HeroSpinnerColor.warning => t.warning,
          HeroSpinnerColor.danger => t.danger,
        };
    final duration = Duration(
      milliseconds: (1000 / math.max(widget.speed, .01)).round(),
    );
    if (_controller.duration != duration) {
      _controller.stop();
      _controller.duration = duration;
    }
    final animate =
        widget.isLoading && !MediaQuery.disableAnimationsOf(context);
    if (animate && !_controller.isAnimating) _controller.repeat();
    if (!animate && _controller.isAnimating) _controller.stop();
    return SizedBox(
      width: size,
      height: size,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: widget.isLoading ? 1 : 0,
        child: Semantics(
          label: widget.isLoading ? 'Loading' : null,
          child: RotationTransition(
            turns: _controller,
            child: widget.child ?? CustomPaint(painter: _SpinnerPainter(color)),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class _SpinnerPainter extends CustomPainter {
  const _SpinnerPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = size.shortestSide * .375;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.shortestSide / 8
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 2,
        colors: [
          color.withValues(alpha: 0),
          color.withValues(alpha: .55),
          color,
        ],
        stops: const [0, .5, 1],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi * .14,
      math.pi * 1.72,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(_SpinnerPainter old) => color != old.color;
}
