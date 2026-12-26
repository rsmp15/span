import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'tokens.dart';

/// Flutter overlay components adapted from upstream commit 13a45304; see NOTICE.
enum SpanStatus { normal, accent, success, warning, danger }

enum SpanOverlayPresentation { popover, bottomSheet }

enum SpanPlacement { top, bottom, left, right }

enum SpanOverlayAlign { start, center, end }

Color _statusColor(SpanTokens t, SpanStatus status) {
  return switch (status) {
    SpanStatus.normal => t.foreground,
    SpanStatus.accent => Color.lerp(t.accent, t.foreground, .2)!,
    SpanStatus.success => Color.lerp(t.success, t.foreground, .3)!,
    SpanStatus.warning => Color.lerp(t.warning, t.foreground, .35)!,
    SpanStatus.danger => Color.lerp(t.danger, t.foreground, .2)!,
  };
}

IconData _statusIcon(SpanStatus status) => switch (status) {
  SpanStatus.normal || SpanStatus.accent => Icons.info_outline,
  SpanStatus.success => Icons.check_circle_outline,
  SpanStatus.warning => Icons.warning_amber_rounded,
  SpanStatus.danger => Icons.error_outline,
};

class _Panel extends StatelessWidget {
  const _Panel({
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.surface = false,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool surface;
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: surface ? t.surface : t.overlay,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: t.dark
              ? Colors.white.withValues(alpha: .14)
              : Colors.black.withValues(alpha: .04),
        ),
        boxShadow: t.dark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: surface ? .04 : .03),
                  blurRadius: surface ? 2 : 28,
                  offset: Offset(0, surface ? 1 : 14),
                ),
              ],
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class SpanAlert extends StatelessWidget {
  const SpanAlert({
    super.key,
    required this.title,
    this.description,
    this.status = SpanStatus.normal,
    this.indicator,
    this.trailing,
    this.showIndicator = true,
  });
  final String title;
  final String? description;
  final SpanStatus status;
  final Widget? indicator, trailing;
  final bool showIndicator;
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    final color = _statusColor(t, status);
    return Semantics(
      container: true,
      liveRegion: true,
      child: _Panel(
        surface: true,
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showIndicator) ...[
              Padding(
                padding: const EdgeInsets.only(top: 3.5),
                child:
                    indicator ??
                    Icon(_statusIcon(status), color: color, size: 20),
              ),
              const SizedBox(width: 12),
            ],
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
                      color: color,
                    ),
                  ),
                  if (description != null)
                    Text(
                      description!,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.43,
                        color: t.muted,
                      ),
                    ),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
          ],
        ),
      ),
    );
  }
}

class SpanOverlayTitle extends StatelessWidget {
  const SpanOverlayTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: TextStyle(
        fontSize: 18,
        height: 1.55,
        fontWeight: FontWeight.w500,
        color: SpanTokens.of(context).foreground,
      ),
    ),
  );
}

class SpanOverlayDescription extends StatelessWidget {
  const SpanOverlayDescription(this.text, {super.key});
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

class SpanOverlayClose extends StatelessWidget {
  const SpanOverlayClose({super.key, this.onPressed});
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Close',
    onPressed: onPressed ?? () => Navigator.maybePop(context),
    icon: const Icon(Icons.close, size: 18),
  );
}

/// Generic, result-returning bottom sheet. Fractional detents use a draggable
/// scrollable sheet; regular auto-sized sheets follow their content.
class SpanBottomSheet {
  static Future<T?> show<T>(
    BuildContext context, {
    required WidgetBuilder builder,
    bool dismissible = true,
    bool draggable = true,
    bool showGrabber = true,
    double? initialFraction,
    double? minFraction,
    double maxFraction = .95,
  }) {
    final t = SpanTokens.of(context);
    return showModalBottomSheet<T>(
      context: context,
      backgroundColor: t.overlay,
      barrierColor: Colors.black.withValues(alpha: .2),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      isScrollControlled: true,
      isDismissible: dismissible,
      enableDrag: draggable,
      showDragHandle: showGrabber,
      useSafeArea: true,
      builder: (ctx) {
        final bottom = MediaQuery.viewInsetsOf(ctx).bottom;
        Widget content(ScrollController? controller) => SafeArea(
          top: false,
          child: SingleChildScrollView(
            controller: controller,
            padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottom),
            child: builder(ctx),
          ),
        );
        if (initialFraction == null) return content(null);
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: initialFraction,
          minChildSize: minFraction ?? initialFraction,
          maxChildSize: maxFraction,
          builder: (_, controller) => content(controller),
        );
      },
    );
  }
}

/// Centered portal with standard and blurred backdrops; supports result values.
class SpanDialog {
  static Future<T?> show<T>(
    BuildContext context, {
    required WidgetBuilder builder,
    bool dismissible = true,
    bool blur = false,
  }) {
    final navigator = Navigator.of(context, rootNavigator: true);
    return showGeneralDialog<T>(
      context: context,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierDismissible: dismissible,
      barrierColor: blur
          ? Colors.transparent
          : Colors.black.withValues(alpha: .2),
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (ctx, _, _) => Stack(
        children: [
          if (blur)
            Positioned.fill(
              child: GestureDetector(
                onTap: dismissible ? () => navigator.pop() : null,
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                  child: ColoredBox(color: Colors.black.withValues(alpha: .1)),
                ),
              ),
            ),
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Material(
                  type: MaterialType.transparency,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: _Panel(
                      child: SingleChildScrollView(child: builder(ctx)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      transitionBuilder: (_, animation, _, child) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween(begin: .97, end: 1.0).animate(animation),
          child: child,
        ),
      ),
    );
  }
}

/// Menu item with optional icon, description, dangerous and disabled states.
class SpanMenuItem<T> {
  const SpanMenuItem({
    required this.value,
    required this.title,
    this.description,
    this.icon,
    this.danger = false,
    this.enabled = true,
    this.selected = false,
  });
  final T value;
  final String title;
  final String? description;
  final IconData? icon;
  final bool danger, enabled, selected;
}

class _MenuItemView<T> extends StatelessWidget {
  const _MenuItemView(this.item);
  final SpanMenuItem<T> item;
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    return Semantics(
      enabled: item.enabled,
      selected: item.selected,
      child: Opacity(
        opacity: item.enabled ? 1 : .5,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              if (item.icon != null) ...[
                Icon(
                  item.icon,
                  color: item.danger ? t.danger : t.muted,
                  size: 18,
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 16,
                        height: 1.5,
                        fontWeight: FontWeight.w500,
                        color: item.danger ? t.danger : t.foreground,
                      ),
                    ),
                    if (item.description != null)
                      Text(
                        item.description!,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.375,
                          color: t.muted,
                        ),
                      ),
                  ],
                ),
              ),
              if (item.selected) Icon(Icons.check, size: 20, color: t.accent),
            ],
          ),
        ),
      ),
    );
  }
}

/// Anchored overlay supports four directions, alignment, viewport clamping and
/// outside dismissal. Bottom sheet presentation is delegated to SpanBottomSheet.
class SpanPopover {
  static Future<T?> show<T>(
    BuildContext anchor, {
    required WidgetBuilder builder,
    SpanPlacement placement = SpanPlacement.bottom,
    SpanOverlayAlign align = SpanOverlayAlign.center,
    double width = 320,
    double estimatedHeight = 200,
    SpanOverlayPresentation presentation = SpanOverlayPresentation.popover,
    bool arrow = false,
  }) {
    if (presentation == SpanOverlayPresentation.bottomSheet)
      return SpanBottomSheet.show<T>(anchor, builder: builder);
    final render = anchor.findRenderObject()! as RenderBox;
    final origin = render.localToGlobal(Offset.zero);
    final size = render.size;
    final viewport = MediaQuery.sizeOf(anchor);
    final safe = MediaQuery.paddingOf(anchor);
    final w = width.clamp(0.0, viewport.width - 24).toDouble();
    final h = estimatedHeight
        .clamp(0.0, viewport.height - safe.top - safe.bottom - 24)
        .toDouble();
    double aligned(double start, double avail, double content) =>
        switch (align) {
          SpanOverlayAlign.start => start,
          SpanOverlayAlign.center => start + (avail - content) / 2,
          SpanOverlayAlign.end => start + avail - content,
        };
    var actual = placement;
    if (actual == SpanPlacement.bottom &&
        origin.dy + size.height + h > viewport.height - safe.bottom &&
        origin.dy - safe.top >= h)
      actual = SpanPlacement.top;
    if (actual == SpanPlacement.top &&
        origin.dy - h < safe.top &&
        origin.dy + size.height + h < viewport.height - safe.bottom)
      actual = SpanPlacement.bottom;
    final horizontal =
        actual == SpanPlacement.left || actual == SpanPlacement.right;
    var x = horizontal
        ? (actual == SpanPlacement.left
              ? origin.dx - w - 8
              : origin.dx + size.width + 8)
        : aligned(origin.dx, size.width, w);
    var y = horizontal
        ? aligned(origin.dy, size.height, h)
        : (actual == SpanPlacement.top
              ? origin.dy - h - 8
              : origin.dy + size.height + 8);
    x = x.clamp(12.0, viewport.width - w - 12).toDouble();
    y = y.clamp(safe.top + 8, viewport.height - safe.bottom - h - 8).toDouble();
    return showGeneralDialog<T>(
      context: anchor,
      barrierLabel: MaterialLocalizations.of(anchor).modalBarrierDismissLabel,
      barrierColor: Colors.transparent,
      barrierDismissible: true,
      transitionDuration: const Duration(milliseconds: 160),
      pageBuilder: (ctx, _, _) => Stack(
        children: [
          Positioned(
            left: x,
            top: y,
            width: w,
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (arrow && actual == SpanPlacement.bottom)
                    Icon(
                      Icons.arrow_drop_up,
                      size: 22,
                      color: SpanTokens.of(ctx).overlay,
                    ),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: h),
                    child: _Panel(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: SingleChildScrollView(child: builder(ctx)),
                    ),
                  ),
                  if (arrow && actual == SpanPlacement.top)
                    Icon(
                      Icons.arrow_drop_down,
                      size: 22,
                      color: SpanTokens.of(ctx).overlay,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      transitionBuilder: (_, a, _, child) =>
          FadeTransition(opacity: a, child: child),
    );
  }
}

class SpanMenu {
  static Future<T?> show<T>(
    BuildContext anchor, {
    required List<SpanMenuItem<T>> items,
    String? label,
    String? dangerLabel,
    SpanOverlayPresentation presentation = SpanOverlayPresentation.popover,
    SpanPlacement placement = SpanPlacement.bottom,
    SpanOverlayAlign align = SpanOverlayAlign.start,
    double width = 260,
  }) {
    return SpanPopover.show<T>(
      anchor,
      presentation: presentation,
      placement: placement,
      align: align,
      width: width,
      estimatedHeight:
          items.fold<double>(
            32,
            (sum, item) => sum + (item.description == null ? 42 : 64),
          ) +
          (label == null ? 0 : 30) +
          (dangerLabel == null ? 0 : 30),
      builder: (ctx) {
        final t = SpanTokens.of(ctx);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (label != null)
              Padding(
                padding: const EdgeInsets.only(left: 12, bottom: 4),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: t.muted,
                  ),
                ),
              ),
            for (var i = 0; i < items.length; i++) ...[
              if (dangerLabel != null &&
                  items[i].danger &&
                  (i == 0 || !items[i - 1].danger)) ...[
                Divider(color: t.separator),
                Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Text(
                    dangerLabel,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: t.muted,
                    ),
                  ),
                ),
              ],
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: items[i].enabled
                    ? () => Navigator.of(ctx).pop(items[i].value)
                    : null,
                child: _MenuItemView(items[i]),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Animated nested menu with a back affordance and selection retention.
class SpanSubMenu<T> extends StatefulWidget {
  const SpanSubMenu({
    super.key,
    required this.title,
    required this.items,
    required this.onSelected,
    this.icon,
    this.enabled = true,
  });
  final String title;
  final IconData? icon;
  final bool enabled;
  final List<SpanMenuItem<T>> items;
  final ValueChanged<T> onSelected;
  @override
  State<SpanSubMenu<T>> createState() => _SpanSubMenuState<T>();
}

class _SpanSubMenuState<T> extends State<SpanSubMenu<T>> {
  bool open = false;
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      alignment: Alignment.topCenter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            button: true,
            expanded: open,
            enabled: widget.enabled,
            child: InkWell(
              onTap: widget.enabled ? () => setState(() => open = !open) : null,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    if (widget.icon != null) ...[
                      Icon(widget.icon, size: 18, color: t.muted),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Text(
                        widget.title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: t.foreground.withValues(
                            alpha: widget.enabled ? 1 : .5,
                          ),
                        ),
                      ),
                    ),
                    Icon(
                      open ? Icons.keyboard_arrow_down : Icons.chevron_right,
                      color: t.muted,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (open)
            for (final item in widget.items)
              Padding(
                padding: const EdgeInsets.only(left: 12),
                child: InkWell(
                  onTap: item.enabled
                      ? () => widget.onSelected(item.value)
                      : null,
                  borderRadius: BorderRadius.circular(16),
                  child: _MenuItemView(item),
                ),
              ),
        ],
      ),
    );
  }
}

/// A portal host that anchors a managed OverlayEntry to the nearest root overlay.
class SpanPortal {
  static OverlayEntry show(BuildContext context, WidgetBuilder builder) {
    final entry = OverlayEntry(builder: builder);
    Overlay.of(context, rootOverlay: true).insert(entry);
    return entry;
  }
}

class SpanToast {
  /// Returns a hide callback, also used by expiry, swiping, and close/action.
  static VoidCallback show(
    BuildContext context, {
    required String label,
    String? description,
    SpanStatus variant = SpanStatus.normal,
    bool top = true,
    bool swipeDismiss = true,
    Duration duration = const Duration(seconds: 4),
    String? actionLabel,
    VoidCallback? onAction,
    Widget? icon,
  }) {
    final overlay = Overlay.of(context, rootOverlay: true);
    final t = SpanTokens.of(context);
    final padding = MediaQuery.paddingOf(context);
    late OverlayEntry entry;
    Timer? timer;
    var hidden = false;
    void hide() {
      if (hidden) return;
      hidden = true;
      timer?.cancel();
      entry.remove();
    }

    entry = OverlayEntry(
      builder: (ctx) => Positioned(
        left: 16,
        right: 16,
        top: top ? padding.top + 12 : null,
        bottom: top ? null : padding.bottom + 12,
        child: Material(
          type: MaterialType.transparency,
          child: TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 240),
            tween: Tween(begin: 0, end: 1),
            builder: (_, v, child) => Transform.translate(
              offset: Offset(0, (1 - v) * (top ? -42 : 42)),
              child: Opacity(opacity: v, child: child),
            ),
            child: Dismissible(
              key: UniqueKey(),
              direction: swipeDismiss
                  ? DismissDirection.horizontal
                  : DismissDirection.none,
              onDismissed: (_) => hide(),
              child: Semantics(
                liveRegion: true,
                container: true,
                child: _Panel(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      icon ??
                          Icon(
                            _statusIcon(variant),
                            color: _statusColor(t, variant),
                            size: 20,
                          ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              label,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: _statusColor(t, variant),
                              ),
                            ),
                            if (description != null)
                              Text(
                                description,
                                style: TextStyle(
                                  fontSize: 14,
                                  height: 1.43,
                                  color: t.muted,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (actionLabel != null)
                        TextButton(
                          onPressed: () {
                            onAction?.call();
                            hide();
                          },
                          child: Text(actionLabel),
                        )
                      else
                        IconButton(
                          onPressed: hide,
                          tooltip: 'Close toast',
                          icon: Icon(Icons.close, size: 18, color: t.muted),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    timer = Timer(duration, hide);
    return hide;
  }
}
