import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'tokens.dart';

/// Flutter container primitives adapted from upstream; see NOTICE.
/// Reference: upstream 13a45304 (Apache 2.0).
enum SpanSurfaceVariant { standard, secondary, tertiary, transparent }

enum SpanAccordionVariant { standard, surface }

class SpanSurface extends StatelessWidget {
  const SpanSurface({
    super.key,
    required this.child,
    this.variant = SpanSurfaceVariant.standard,
    this.padding = const EdgeInsets.all(16),
    this.radius = 24,
    this.background,
    this.border,
  });
  final Widget child;
  final SpanSurfaceVariant variant;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Widget? background;
  final BoxBorder? border;
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    final color = switch (variant) {
      SpanSurfaceVariant.standard => t.surface,
      SpanSurfaceVariant.secondary => t.surfaceSecondary,
      SpanSurfaceVariant.tertiary => t.surfaceTertiary,
      SpanSurfaceVariant.transparent => Colors.transparent,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border:
            border ??
            (variant == SpanSurfaceVariant.standard
                ? Border.all(
                    color: t.foreground.withValues(alpha: t.dark ? .14 : .04),
                  )
                : null),
        boxShadow: variant == SpanSurfaceVariant.standard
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

class SpanCard extends StatelessWidget {
  const SpanCard({
    super.key,
    this.header,
    required this.body,
    this.footer,
    this.variant = SpanSurfaceVariant.standard,
    this.background,
    this.padding = const EdgeInsets.all(16),
    this.gap = 0,
  });
  final Widget? header, footer, background;
  final Widget body;
  final SpanSurfaceVariant variant;
  final EdgeInsetsGeometry padding;
  final double gap;
  @override
  Widget build(BuildContext context) => SpanSurface(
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

class SpanCardTitle extends StatelessWidget {
  const SpanCardTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 18,
      height: 28 / 18,
      fontWeight: FontWeight.w500,
      color: SpanTokens.of(context).foreground,
    ),
  );
}

class SpanCardDescription extends StatelessWidget {
  const SpanCardDescription(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 16,
      height: 1.5,
      color: SpanTokens.of(context).muted,
    ),
  );
}

class SpanSeparator extends StatelessWidget {
  const SpanSeparator({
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
    final fill = color ?? SpanTokens.of(context).separator;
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

class SpanListGroup extends StatelessWidget {
  const SpanListGroup({
    super.key,
    required this.children,
    this.variant = SpanSurfaceVariant.standard,
    this.dividers = false,
  });
  final List<Widget> children;
  final SpanSurfaceVariant variant;
  final bool dividers;
  @override
  Widget build(BuildContext context) => SpanSurface(
    variant: variant,
    padding: EdgeInsets.zero,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0 && dividers)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: SpanSeparator(),
            ),
          children[i],
        ],
      ],
    ),
  );
}

class SpanListGroupItem extends StatelessWidget {
  const SpanListGroupItem({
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
    final t = SpanTokens.of(context);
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

/// One item of the pinned HeroUI Native accordion.
/// The default built-in arrow has a distinct spring from the layout spring.
class SpanAccordionItem {
  const SpanAccordionItem({
    required this.value,
    required this.title,
    required this.content,
    this.disabled = false,
    this.prefix,
    this.indicator,
    this.prefixGap = 16,
    this.semanticLabel,
    this.indicatorDamping = 140,
    this.indicatorStiffness = 1000,
    this.indicatorMass = 4,
  });
  final String value;
  final Widget title, content;
  final bool disabled;
  final Widget? prefix;
  final Widget Function(bool expanded)? indicator;
  final String? semanticLabel;
  final double prefixGap, indicatorDamping, indicatorStiffness, indicatorMass;
}

/// Native accordion: source-backed independent layout, chevron and content
/// animations; no Material ExpansionTile or implicit ease-out size animation.
class SpanAccordion extends StatefulWidget {
  const SpanAccordion({
    super.key,
    required this.items,
    this.multiple = false,
    this.collapsible = true,
    this.defaultValues = const {},
    this.values,
    this.onChanged,
    this.variant = SpanAccordionVariant.standard,
    this.hideSeparator = false,
    this.animated = true,
    this.disabled = false,
    this.background,
  });
  final List<SpanAccordionItem> items;
  final bool multiple, collapsible, hideSeparator, animated, disabled;
  final Set<String> defaultValues;
  final Set<String>? values;
  final ValueChanged<Set<String>>? onChanged;
  final SpanAccordionVariant variant;
  final Widget? background;
  @override
  State<SpanAccordion> createState() => _SpanAccordionState();
}

class _SpanAccordionState extends State<SpanAccordion> {
  late Set<String> _current = Set.of(widget.defaultValues);
  Set<String> get current => widget.values ?? _current;
  void toggle(String id) {
    if (widget.disabled) return;
    final next = Set<String>.of(current);
    if (next.contains(id)) {
      if (!widget.collapsible) return;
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
    final t = SpanTokens.of(context);
    final surface = widget.variant == SpanAccordionVariant.surface;
    final pad = surface ? 20.0 : 12.0;
    final animate = widget.animated && !MediaQuery.disableAnimationsOf(context);
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < widget.items.length; i++) ...[
          if (i > 0 && !widget.hideSeparator)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: surface ? 12 : 0),
              child: const SpanSeparator(),
            ),
          _SpanAccordionItemView(
            key: ValueKey(widget.items[i].value),
            item: widget.items[i],
            expanded: current.contains(widget.items[i].value),
            animated: animate,
            enabled: !widget.disabled && !widget.items[i].disabled,
            horizontalPadding: pad,
            onToggle: () => toggle(widget.items[i].value),
          ),
        ],
      ],
    );
    if (!surface) return body;
    final corners = BorderRadius.circular(24);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: corners,
        border: Border.all(color: t.surface, width: 1),
        boxShadow: [
          BoxShadow(color: (t.dark ? Colors.white : Colors.black).withValues(alpha: t.dark ? .14 : .04), spreadRadius: 1),
          BoxShadow(color: Colors.black.withValues(alpha: t.dark ? .4 : .04), offset: const Offset(0, 1), blurRadius: 2),
        ],
      ),
      child: ClipRRect(
        borderRadius: corners,
        child: Stack(
          children: [
            if (widget.background != null) Positioned.fill(child: widget.background!),
            Padding(padding: const EdgeInsets.all(1), child: body),
          ],
        ),
      ),
    );
  }
}

/// Frame-driven port of the pinned Reanimated 4.7.1 physics calculations.
/// The engine chooses a critically damped solution for zeta >= 1, not the
/// mathematical overdamped solution. Keeping this branch and relative energy
/// threshold avoids a slower Flutter SpringSimulation chevron.
class _AccordionSpring extends ChangeNotifier {
  _AccordionSpring({
    required TickerProvider vsync, required this.position,
    required this.mass, required this.damping, required this.stiffness,
  }) : target = position {
    _ticker = vsync.createTicker(_tick);
  }
  final double mass, damping, stiffness;
  late final Ticker _ticker;
  double position, target, velocity = 0, _initialEnergy = 0;
  Duration _last = Duration.zero;
  bool get active => _ticker.isActive;
  double get _omega0 => math.sqrt(stiffness / mass);
  double get _zeta => damping / (2 * math.sqrt(stiffness * mass));

  void animateTo(double value) {
    if (active && target == value) return;
    _ticker.stop();
    target = value;
    final displacement = position - target;
    // Source computes initial energy with configured default velocity (zero).
    _initialEnergy = .5 * stiffness * displacement * displacement;
    if (_initialEnergy == 0) {
      snap(value);
      return;
    }
    _last = Duration.zero;
    _ticker.start();
  }

  void snap(double value) {
    _ticker.stop();
    position = target = value;
    velocity = 0;
    notifyListeners();
  }

  void _tick(Duration elapsed) {
    final dt = math.min(math.max((elapsed - _last).inMicroseconds / 1000000, 0.0), .064);
    _last = elapsed;
    final x0 = position - target, v0 = velocity, w0 = _omega0, zeta = _zeta;
    if (zeta < 1) {
      final w1 = w0 * math.sqrt(1 - zeta * zeta);
      final sin1 = math.sin(w1 * dt), cos1 = math.cos(w1 * dt);
      final envelope = math.exp(-zeta * w0 * dt);
      final fragment = envelope * (sin1 * ((v0 + zeta * w0 * x0) / w1) + x0 * cos1);
      position = target + fragment;
      velocity = -zeta * w0 * fragment + envelope * (cos1 * (v0 + zeta * w0 * x0) - w1 * x0 * sin1);
    } else {
      final envelope = math.exp(-w0 * dt);
      final fragment = x0 + (v0 + w0 * x0) * dt;
      position = target + envelope * fragment;
      velocity = envelope * -w0 * fragment + envelope * (v0 + w0 * x0);
    }
    final displacement = target - position;
    final energy = .5 * stiffness * displacement * displacement + .5 * mass * velocity * velocity;
    if (energy / _initialEnergy <= 6e-9) {
      position = target;
      velocity = 0;
      _ticker.stop();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}

class _SpanAccordionItemView extends StatefulWidget {
  const _SpanAccordionItemView({super.key, required this.item, required this.expanded,
    required this.animated, required this.enabled, required this.horizontalPadding,
    required this.onToggle});
  final SpanAccordionItem item;
  final bool expanded, animated, enabled;
  final double horizontalPadding;
  final VoidCallback onToggle;
  @override
  State<_SpanAccordionItemView> createState() => _SpanAccordionItemViewState();
}

class _SpanAccordionItemViewState extends State<_SpanAccordionItemView>
    with TickerProviderStateMixin {
  late final _AccordionSpring _layout;
  late _AccordionSpring _arrow;
  late final AnimationController _fade;
  late bool _retainContent;
  bool _disposing = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.expanded ? 1.0 : 0.0;
    _retainContent = widget.expanded;
    _layout = _AccordionSpring(vsync: this, position: initial,
      mass: 4, damping: 140, stiffness: 1600)..addListener(_maybeRemoveContent);
    _arrow = _makeArrow(initial);
    _fade = AnimationController(vsync: this, value: initial,
      duration: const Duration(milliseconds: 200))..addStatusListener((_) => _maybeRemoveContent());
  }

  _AccordionSpring _makeArrow(double value) => _AccordionSpring(vsync: this,
    position: value, mass: widget.item.indicatorMass, damping: widget.item.indicatorDamping,
    stiffness: widget.item.indicatorStiffness);

  @override
  void didUpdateWidget(_SpanAccordionItemView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.indicatorMass != widget.item.indicatorMass ||
        oldWidget.item.indicatorDamping != widget.item.indicatorDamping ||
        oldWidget.item.indicatorStiffness != widget.item.indicatorStiffness) {
      final previous = _arrow.position;
      _arrow.dispose();
      _arrow = _makeArrow(previous);
    }
    if (!widget.animated) {
      _retainContent = widget.expanded;
      final target = widget.expanded ? 1.0 : 0.0;
      _layout.snap(target);
      _arrow.snap(target);
      _fade.value = target;
      return;
    }
    if (oldWidget.expanded != widget.expanded) {
      if (widget.expanded) _retainContent = true;
      final target = widget.expanded ? 1.0 : 0.0;
      _layout.animateTo(target);
      _arrow.animateTo(target);
      _fade.animateTo(target, duration: const Duration(milliseconds: 200),
          curve: widget.expanded ? const Cubic(0, 0, .58, 1) : const Cubic(.42, 0, 1, 1));
    }
  }

  void _maybeRemoveContent() {
    if (!_disposing && mounted && !widget.expanded && _retainContent &&
        !_layout.active && !_fade.isAnimating && _fade.value == 0) {
      setState(() => _retainContent = false);
    }
  }

  @override
  void dispose() {
    _disposing = true;
    _layout.dispose();
    _arrow.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    final item = widget.item;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true, expanded: widget.expanded, enabled: widget.enabled,
          label: item.semanticLabel,
          excludeSemantics: item.semanticLabel != null,
          onTap: widget.enabled ? widget.onToggle : null,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              splashFactory: NoSplash.splashFactory,
              highlightColor: Colors.transparent,
              onTap: widget.enabled ? widget.onToggle : null,
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 16, horizontal: widget.horizontalPadding),
                child: Row(children: [
                  if (item.prefix != null) ...[item.prefix!, SizedBox(width: item.prefixGap)],
                  Expanded(child: item.title),
                  const SizedBox(width: 16),
                  if (item.indicator != null)
                    item.indicator!(widget.expanded)
                  else
                    AnimatedBuilder(
                      animation: _arrow,
                      builder: (_, _) => Transform.rotate(
                        key: ValueKey('span-accordion-chevron/${item.value}'),
                        angle: -math.pi * _arrow.position,
                        child: CustomPaint(size: const Size.square(16), painter: _AccordionChevronPainter(t.foreground)),
                      ),
                    ),
                ]),
              ),
            ),
          ),
        ),
        if (_retainContent)
          AnimatedBuilder(
            animation: Listenable.merge([_layout, _fade]),
            child: Padding(
              padding: EdgeInsets.fromLTRB(widget.horizontalPadding, 0, widget.horizontalPadding, 16),
              child: item.content,
            ),
            builder: (context, child) => ClipRect(
              child: Align(
                key: ValueKey('span-accordion-layout/${item.value}'),
                alignment: Alignment.topCenter,
                heightFactor: math.max(0.0, _layout.position),
                child: IgnorePointer(
                  ignoring: !widget.expanded,
                  child: ExcludeSemantics(
                    excluding: !widget.expanded,
                    child: Opacity(
                      key: ValueKey('span-accordion-fade/${item.value}'),
                      opacity: _fade.value,
                      child: SizedBox(width: double.infinity, child: child),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _AccordionChevronPainter extends CustomPainter {
  const _AccordionChevronPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    const radius = Radius.circular(1.125);
    final path = Path()
      ..moveTo(4.455, 8.205)
      ..arcToPoint(const Offset(6.045, 8.205), radius: radius)
      ..lineTo(12, 14.16)
      ..lineTo(17.955, 8.205)
      ..arcToPoint(const Offset(19.545, 9.795), radius: radius)
      ..lineTo(12.795, 16.545)
      ..arcToPoint(const Offset(11.205, 16.545), radius: radius)
      ..lineTo(4.455, 9.795)
      ..arcToPoint(const Offset(4.455, 8.205), radius: radius)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.restore();
  }
  @override
  bool shouldRepaint(_AccordionChevronPainter oldDelegate) => oldDelegate.color != color;
}

/// iOS uses backdrop blur; Android uses the opaque, theme-token fallback as in upstream.
class SpanGlassView extends StatelessWidget {
  const SpanGlassView({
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
    final t = SpanTokens.of(context);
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

class SpanThemeBackground extends StatelessWidget {
  const SpanThemeBackground({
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
          ? SpanGlassView(
              fallbackColor: fallbackColor,
              forceFallbackColor: forceFallbackColor,
            )
          : const SizedBox.shrink());
}

enum SpanScrollShadowVisibility { both, start, end, none }

class SpanScrollShadow extends StatefulWidget {
  const SpanScrollShadow({
    super.key,
    required this.child,
    this.size = 50,
    this.orientation = Axis.vertical,
    this.visibility = SpanScrollShadowVisibility.both,
    this.color,
    this.isEnabled = true,
    this.animated = true,
  });
  final Widget child;
  final double size;
  final Axis orientation;
  final SpanScrollShadowVisibility visibility;
  final Color? color;
  final bool isEnabled, animated;
  @override
  State<SpanScrollShadow> createState() => _SpanScrollShadowState();
}

class _SpanScrollShadowState extends State<SpanScrollShadow> {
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
    final fill = widget.color ?? SpanTokens.of(context).background;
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
          widget.visibility != SpanScrollShadowVisibility.none &&
          (start ? _start : _end) &&
          (widget.visibility == SpanScrollShadowVisibility.both ||
              widget.visibility ==
                  (start
                      ? SpanScrollShadowVisibility.start
                      : SpanScrollShadowVisibility.end));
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

enum SpanSkeletonVariant { shimmer, pulse, none }

class _SkeletonSettings extends InheritedWidget {
  const _SkeletonSettings({
    required this.loading,
    required this.variant,
    required this.progress,
    required super.child,
  });
  final bool loading;
  final SpanSkeletonVariant variant;
  final Animation<double> progress;
  static _SkeletonSettings? of(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<_SkeletonSettings>();
  @override
  bool updateShouldNotify(_SkeletonSettings old) =>
      loading != old.loading ||
      variant != old.variant ||
      progress != old.progress;
}

class SpanSkeleton extends StatefulWidget {
  const SpanSkeleton({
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
  final SpanSkeletonVariant? variant;
  final double? width, height;
  final double radius, speed, minOpacity, maxOpacity;
  final Duration? duration;
  final Color? highlightColor;
  @override
  State<SpanSkeleton> createState() => _SpanSkeletonState();
}

class _SpanSkeletonState extends State<SpanSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  bool _own = false;
  void _sync(bool own, SpanSkeletonVariant variant) {
    final duration =
        widget.duration ??
        Duration(
          milliseconds: variant == SpanSkeletonVariant.pulse ? 1000 : 1500,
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
        widget.variant ?? group?.variant ?? SpanSkeletonVariant.shimmer;
    final motion =
        !MediaQuery.disableAnimationsOf(context) &&
        variant != SpanSkeletonVariant.none &&
        loading;
    _sync(group == null && motion, variant);
    if (!loading) return widget.child ?? const SizedBox.shrink();
    final t = SpanTokens.of(context);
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
          opacity: motion && variant == SpanSkeletonVariant.pulse
              ? pulse.clamp(0, 1).toDouble()
              : 1,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(widget.radius),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: base,
                gradient: motion && variant == SpanSkeletonVariant.shimmer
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

class SpanSkeletonGroup extends StatefulWidget {
  const SpanSkeletonGroup({
    super.key,
    required this.child,
    this.isLoading = true,
    this.variant = SpanSkeletonVariant.shimmer,
    this.isSkeletonOnly = false,
    this.duration,
  });
  final Widget child;
  final bool isLoading, isSkeletonOnly;
  final SpanSkeletonVariant variant;
  final Duration? duration;
  @override
  State<SpanSkeletonGroup> createState() => _SpanSkeletonGroupState();
}

class _SpanSkeletonGroupState extends State<SpanSkeletonGroup>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  @override
  Widget build(BuildContext context) {
    final duration =
        widget.duration ??
        Duration(
          milliseconds: widget.variant == SpanSkeletonVariant.pulse
              ? 1000
              : 1500,
        );
    if (_controller.duration != duration) {
      _controller.stop();
      _controller.duration = duration;
    }
    final animate =
        widget.isLoading &&
        widget.variant != SpanSkeletonVariant.none &&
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

enum SpanSpinnerSize { sm, md, lg }

enum SpanSpinnerColor { standard, success, warning, danger }

class SpanSpinner extends StatefulWidget {
  const SpanSpinner({
    super.key,
    this.size = SpanSpinnerSize.md,
    this.color = SpanSpinnerColor.standard,
    this.customColor,
    this.isLoading = true,
    this.speed = 1,
    this.child,
  });
  final SpanSpinnerSize size;
  final SpanSpinnerColor color;
  final Color? customColor;
  final bool isLoading;
  final double speed;
  final Widget? child;
  @override
  State<SpanSpinner> createState() => _SpanSpinnerState();
}

class _SpanSpinnerState extends State<SpanSpinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    final size = switch (widget.size) {
      SpanSpinnerSize.sm => 16.0,
      SpanSpinnerSize.md => 24.0,
      SpanSpinnerSize.lg => 32.0,
    };
    final color =
        widget.customColor ??
        switch (widget.color) {
          SpanSpinnerColor.standard => t.foreground,
          SpanSpinnerColor.success => t.success,
          SpanSpinnerColor.warning => t.warning,
          SpanSpinnerColor.danger => t.danger,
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
