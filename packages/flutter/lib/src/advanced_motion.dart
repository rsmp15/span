import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'tokens.dart';

Duration _duration(BuildContext context, [int ms = 320]) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : Duration(milliseconds: ms);

class SpanCarouselItem {
  const SpanCarouselItem({
    required this.title, required this.subtitle, required this.color, required this.icon,
  });
  final String title, subtitle;
  final Color color;
  final IconData icon;
}

class _Artwork extends StatelessWidget {
  const _Artwork({super.key, required this.item, this.parallax = 0});
  final SpanCarouselItem item;
  final double parallax;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(22),
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [item.color, Color.lerp(item.color, Colors.black, .45)!]),
      ),
      child: Stack(fit: StackFit.expand, children: [
        Align(alignment: Alignment.topRight, child: Transform.translate(
          offset: Offset(parallax * 42, 4),
          child: Icon(item.icon, size: 140, color: Colors.white.withValues(alpha: .22)),
        )),
        Align(alignment: Alignment.bottomLeft, child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
            const SizedBox(height: 6), Text(item.subtitle, style: const TextStyle(color: Colors.white)),
          ]),
        )),
      ]),
    ),
  );
}

/// Real scrollable pages with depth/offset derived from live page position.
/// App-defined cards instead of a canned video or external assets.
class SpanParallaxCarousel extends StatefulWidget {
  const SpanParallaxCarousel({
    super.key, required this.items, this.initialPage = 0, this.onPageChanged,
  }) : assert(items.length > 0), assert(initialPage >= 0 && initialPage < items.length);
  final List<SpanCarouselItem> items;
  final int initialPage;
  final ValueChanged<int>? onPageChanged;

  @override
  State<SpanParallaxCarousel> createState() => _SpanParallaxCarouselState();
}

class _SpanParallaxCarouselState extends State<SpanParallaxCarousel> {
  late final _controller = PageController(initialPage: widget.initialPage, viewportFraction: .84);
  late int _page = widget.initialPage;

  @override
  void dispose() { _controller.dispose(); super.dispose(); }

  void _go(int page) {
    if (!_controller.hasClients || page < 0 || page >= widget.items.length) return;
    final duration = _duration(context);
    if (duration == Duration.zero) { _controller.jumpToPage(page); }
    else { _controller.animateToPage(page, duration: duration, curve: Curves.easeOutCubic); }
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Column(children: [
      SizedBox(
        height: 220,
        child: PageView.builder(
          key: const ValueKey('parallax-pages'),
          controller: _controller, itemCount: widget.items.length,
          onPageChanged: (page) {
            setState(() => _page = page);
            widget.onPageChanged?.call(page);
          },
          itemBuilder: (context, index) => AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final distance = (_controller.hasClients && _controller.position.haveDimensions
                    ? (_controller.page ?? _page.toDouble()) - index : (_page - index).toDouble())
                  .clamp(-1.0, 1.0).toDouble();
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                child: Transform.scale(
                  scale: reduced ? 1 : 1 - distance.abs() * .08,
                  child: _Artwork(item: widget.items[index], parallax: reduced ? 0 : distance),
                ),
              );
            },
          ),
        ),
      ),
      _CarouselNavigation(index: _page, count: widget.items.length, onPage: _go),
    ]);
  }
}

/// Reversible layered carousel, not a dismiss-to-delete deck. Drag either
/// direction to move through the original card set.
class SpanStackCarousel extends StatefulWidget {
  const SpanStackCarousel({
    super.key, required this.items, required this.selectedIndex,
    required this.onSelected,
  }) : assert(items.length > 0), assert(selectedIndex >= 0 && selectedIndex < items.length);
  final List<SpanCarouselItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  State<SpanStackCarousel> createState() => _SpanStackCarouselState();
}

class _SpanStackCarouselState extends State<SpanStackCarousel> {
  var _drag = 0.0;
  var _tracking = false;

  void _finish(double velocity) {
    final move = _drag.abs() > 50 || velocity.abs() > 360;
    final direction = (_drag.abs() > 20 ? _drag : velocity) < 0 ? 1 : -1;
    final next = widget.selectedIndex + direction;
    setState(() { _tracking = false; _drag = 0; });
    if (move && next >= 0 && next < widget.items.length) widget.onSelected(next);
  }

  @override
  Widget build(BuildContext context) => Column(children: [
    GestureDetector(
      key: const ValueKey('stack-drag'),
      onHorizontalDragStart: (_) => setState(() => _tracking = true),
      onHorizontalDragUpdate: (event) => setState(() => _drag = (_drag + event.delta.dx).clamp(-110.0, 110.0).toDouble()),
      onHorizontalDragEnd: (event) => _finish(event.primaryVelocity ?? 0),
      onHorizontalDragCancel: () => _finish(0),
      child: SizedBox(
        height: 244,
        child: Stack(clipBehavior: Clip.none, children: [
          for (var layer = math.min(2, widget.items.length - widget.selectedIndex - 1); layer >= 1; layer--)
            Positioned(top: layer * 9, left: layer * 18, right: layer * 18, bottom: 30 - layer * 9,
              child: IgnorePointer(child: Opacity(opacity: 1 - layer * .12,
                child: _Artwork(item: widget.items[widget.selectedIndex + layer])))),
          AnimatedPositioned(
            duration: _tracking ? Duration.zero : _duration(context, 360),
            curve: Curves.easeOutCubic,
            top: 0, bottom: 30, left: _drag, right: -_drag,
            child: AnimatedSwitcher(
              duration: _duration(context, 240),
              child: _Artwork(key: ValueKey(widget.selectedIndex), item: widget.items[widget.selectedIndex]),
            ),
          ),
        ]),
      ),
    ),
    _CarouselNavigation(index: widget.selectedIndex, count: widget.items.length, onPage: widget.onSelected),
  ]);
}

class _CarouselNavigation extends StatelessWidget {
  const _CarouselNavigation({required this.index, required this.count, required this.onPage});
  final int index, count;
  final ValueChanged<int> onPage;
  @override
  Widget build(BuildContext context) => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
    IconButton(tooltip: 'Previous card', icon: const Icon(Icons.chevron_left),
      onPressed: index == 0 ? null : () => onPage(index - 1)),
    Semantics(liveRegion: true, child: Text('${index + 1} / $count')),
    IconButton(tooltip: 'Next card', icon: const Icon(Icons.chevron_right),
      onPressed: index == count - 1 ? null : () => onPage(index + 1)),
  ]);
}

class SpanSwipeAction {
  const SpanSwipeAction({required this.label, required this.icon, required this.color, required this.onPressed});
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;
}

/// Reveal two or more actions, select one or close without deleting. The
/// content never auto-dismisses: a data mutation belongs to the caller.
class SpanSwipeActions extends StatefulWidget {
  const SpanSwipeActions({super.key, required this.child, required this.actions})
      : assert(actions.length > 0);
  final Widget child;
  final List<SpanSwipeAction> actions;
  @override
  State<SpanSwipeActions> createState() => _SpanSwipeActionsState();
}

class _SpanSwipeActionsState extends State<SpanSwipeActions> {
  var _reveal = 0.0;
  var _dragging = false;
  var _actionsReady = false;
  double get _extent => widget.actions.length * 74.0;

  void _setOpen(bool value) {
    final alreadyVisible = _reveal >= _extent - .1;
    final reduce = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _dragging = false;
      _actionsReady = value && (alreadyVisible || reduce);
      _reveal = value ? _extent : 0;
    });
  }
  void _onRevealSettled() {
    if(mounted && !_dragging && _reveal >= _extent - .1 && !_actionsReady) {
      setState(() => _actionsReady = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(height: 76, child: Stack(children: [
        PositionedDirectional(end: 0, width: _extent, top: 0, bottom: 0,
          child: ExcludeSemantics(excluding: !_actionsReady,child: IgnorePointer(ignoring: !_actionsReady,child: Row(children: [
            for (final action in widget.actions)
              Expanded(child: Material(
                color: action.color,
                child: InkWell(
                  onTap: () { _setOpen(false); action.onPressed(); },
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(action.icon, color: Colors.white), const SizedBox(height: 4),
                    Text(action.label, style: const TextStyle(color: Colors.white, fontSize: 11),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  ]),
                ),
              )),
          ])))),
        AnimatedPositionedDirectional(
          onEnd: _onRevealSettled,
          duration: _dragging ? Duration.zero : _duration(context, 260),
          curve: Curves.easeOutCubic,
          start: -_reveal, end: _reveal, top: 0, bottom: 0,
          child: GestureDetector(
            key: const ValueKey('swipe-actions-row'),
            onHorizontalDragStart: (_) => setState(() { _dragging = true; _actionsReady = false; }),
            onHorizontalDragUpdate: (event) => setState(() {
              _reveal = (_reveal + (rtl ? event.delta.dx : -event.delta.dx)).clamp(0.0, _extent).toDouble();
            }),
            onHorizontalDragEnd: (_) => _setOpen(_reveal >= _extent * .34),
            onHorizontalDragCancel: () => _setOpen(false),
            child: ColoredBox(color: t.surface, child: Row(children: [
              Expanded(child: Padding(padding: const EdgeInsetsDirectional.only(start: 14), child: widget.child)),
              IconButton(
                tooltip: _reveal > 0 ? 'Hide actions' : 'Show actions',
                onPressed: () => _setOpen(_reveal == 0),
                icon: Icon(_reveal > 0 ? Icons.close : Icons.more_horiz),
              ),
            ])),
          ),
        ),
      ])),
    );
  }
}

enum SpanCardDock { start, end }

/// Free direct-manipulation card inside a bounded lane. On release it snaps to
/// the nearest dock; accessible explicit move actions are provided too.
class SpanDraggableCard extends StatefulWidget {
  const SpanDraggableCard({
    super.key, required this.child, required this.dock, required this.onDocked,
  });
  final Widget child;
  final SpanCardDock dock;
  final ValueChanged<SpanCardDock> onDocked;

  @override
  State<SpanDraggableCard> createState() => _SpanDraggableCardState();
}

class _SpanDraggableCardState extends State<SpanDraggableCard> {
  double? _dragX;
  var _tilt = 0.0;

  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    return LayoutBuilder(builder: (context, layout) {
      final width = math.min(146.0, math.max(48.0, (layout.maxWidth - 32) / 2));
      final lane = math.max(0.0, layout.maxWidth - width - 16);
      final dockX = widget.dock == SpanCardDock.start ? 8.0 : lane + 8;
      final x = _dragX ?? dockX;
      return Column(children: [
        SizedBox(height: 182, child: DecoratedBox(
          decoration: BoxDecoration(color: t.surfaceSecondary, borderRadius: BorderRadius.circular(22),
            border: Border.all(color: t.border)),
          child: Stack(children: [
            Positioned.fill(child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              for (final dock in [SpanCardDock.start, SpanCardDock.end])
                Container(width: width, height: 144, margin: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: t.muted.withValues(alpha: .22))),
                  alignment: Alignment.center, child: Icon(dock == SpanCardDock.start ? Icons.west : Icons.east, color: t.muted)),
            ])),
            AnimatedPositioned(
              duration: _dragX == null ? _duration(context, 400) : Duration.zero,
              curve: Curves.easeOutCubic, left: x, top: 19, width: width, height: 144,
              child: GestureDetector(
                key: const ValueKey('free-draggable-card'),
                onPanStart: (_) => setState(() => _dragX = dockX),
                onPanUpdate: (event) => setState(() {
                  _dragX = ((_dragX ?? dockX) + event.delta.dx).clamp(8.0, lane + 8).toDouble();
                  _tilt = (event.delta.dx / 40).clamp(-.09, .09).toDouble();
                }),
                onPanEnd: (_) {
                  final dock = (_dragX ?? dockX) > 8 + lane / 2 ? SpanCardDock.end : SpanCardDock.start;
                  setState(() { _dragX = null; _tilt = 0; });
                  widget.onDocked(dock);
                },
                onPanCancel: () => setState(() { _dragX = null; _tilt = 0; }),
                child: Transform.rotate(
                  angle: MediaQuery.disableAnimationsOf(context) ? 0 : _tilt,
                  child: Material(
                    color: t.accent, elevation: 5, borderRadius: BorderRadius.circular(18),
                    child: Center(child: DefaultTextStyle.merge(style: const TextStyle(color: Colors.white), child: widget.child)),
                  ),
                ),
              ),
            ),
          ]),
        )),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          TextButton(onPressed: widget.dock == SpanCardDock.start ? null : () => widget.onDocked(SpanCardDock.start),
            child: const Text('Move left')),
          TextButton(onPressed: widget.dock == SpanCardDock.end ? null : () => widget.onDocked(SpanCardDock.end),
            child: const Text('Move right')),
        ]),
      ]);
    });
  }
}
