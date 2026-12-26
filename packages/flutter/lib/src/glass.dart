import 'package:fluid_glass/fluid_glass.dart' as fg;
import 'package:flutter/material.dart';

export 'package:fluid_glass/fluid_glass.dart'
    show Backdrop, GlassQuality, GlassQualityScope, LayerBackdrop,
        LiquidGroupAction, LiquidMenuItem, LiquidSheetItem, LiquidGlassColors, LiquidGlassTheme;

/// Optional first-frame shader preload for native showcase apps.
Future<void> initializeSpanGlass() => fg.FluidGlass.ensureInitialized();

/// True only when the running native renderer supports shader image filters.
bool spanGlassShaderSupported() => fg.isRuntimeShaderSupported();
/// All seven exact FluidGlass shader programs were loaded on this renderer.
bool spanGlassShadersReady() => fg.FluidGlass.isReady;

/// The device selects the blur fallback automatically on unsupported/slow GPUs.
fg.GlassQuality spanGlassQuality({bool forceLiquid = false}) =>
    forceLiquid ? fg.GlassDeviceTier.instance.ceiling : fg.GlassDeviceTier.instance.quality;

/// Owns the live pixel source for liquid-glass controls. Use a bounded [height]
/// and place the source and controls in separate siblings (never nest them).
/// On unsupported renderers FluidGlass uses Flutter's composited Gaussian blur
/// rather than claiming a lens effect.
class SpanGlassStage extends StatefulWidget {
  const SpanGlassStage({
    super.key,
    required this.background,
    required this.builder,
    this.height = 280,
    this.quality,
    this.colors,
  });

  final Widget background;
  final Widget Function(BuildContext, fg.Backdrop) builder;
  final double height;
  final fg.GlassQuality? quality;
  /// Optional app palette; otherwise use the actual enclosing stock Flutter brightness.
  final fg.LiquidGlassColors? colors;

  @override
  State<SpanGlassStage> createState() => _SpanGlassStageState();
}

class _SpanGlassStageState extends State<SpanGlassStage> {
  final _backdrop = fg.LayerBackdrop();

  @override
  void dispose() {
    _backdrop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stage = SizedBox(
      height: widget.height,
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          fg.BackdropLayer(backdrop: _backdrop, child: widget.background),
          Center(child: widget.builder(context, _backdrop)),
        ],
      ),
    );
    final scoped=widget.quality==null?stage:fg.GlassQualityScope(quality:widget.quality!,child:stage);
    // FluidGlass consumes the official separate material_ui ThemeData. Explicitly
    // pass the host Flutter palette so legacy MaterialApp dark mode is not lost.
    return fg.LiquidGlassTheme(colors:widget.colors??fg.LiquidGlassColors.forBrightness(Theme.of(context).brightness),child:scoped);
  }
}

/// Draw an optical panel over a real [fg.Backdrop].
class SpanGlassCard extends StatelessWidget {
  const SpanGlassCard({
    super.key,
    required this.backdrop,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  final fg.Backdrop backdrop;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => fg.LiquidPanel(
    backdrop: backdrop,
    child: Padding(padding: padding, child: child),
  );
}

class SpanGlassButton extends StatelessWidget {
  const SpanGlassButton({
    super.key,
    required this.backdrop,
    required this.child,
    required this.onPressed,
    this.tooltip,
  });

  final fg.Backdrop backdrop;
  final Widget child;
  final VoidCallback? onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) => fg.LiquidButton(
    backdrop: backdrop,
    onPressed: onPressed,
    tooltip: tooltip,
    child: child,
  );
}

class SpanGlassToolbar extends StatelessWidget {
  const SpanGlassToolbar({
    super.key,
    required this.backdrop,
    required this.actions,
  });

  final fg.Backdrop backdrop;
  final List<fg.LiquidGroupAction> actions;

  @override
  Widget build(BuildContext context) =>
      fg.LiquidButtonGroup(backdrop: backdrop, actions: actions);
}

class SpanGlassTab {
  const SpanGlassTab(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// A draggable selection capsule with controlled selection.
class SpanGlassTabBar extends StatelessWidget {
  const SpanGlassTabBar({
    super.key,
    required this.backdrop,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
  }) : assert(tabs.length > 0),
       assert(selectedIndex >= 0 && selectedIndex < tabs.length);

  final fg.Backdrop backdrop;
  final List<SpanGlassTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => fg.LiquidBottomTabs(
    backdrop: backdrop,
    selectedTabIndex: selectedIndex,
    onTabSelected: onSelected,
    tabsCount: tabs.length,
    children: [
      for (var i = 0; i < tabs.length; i++)
        fg.LiquidBottomTab(
          onPressed: () => onSelected(i),
          children: [
            Icon(tabs[i].icon, size: 22),
            Text(tabs[i].label, style: const TextStyle(fontSize: 10)),
          ],
        ),
    ],
  );
}

class SpanGlassNavigationBar extends StatelessWidget {
  const SpanGlassNavigationBar({
    super.key,
    required this.backdrop,
    required this.title,
    this.onBack,
    this.onMore,
  });

  final fg.Backdrop backdrop;
  final String title;
  final VoidCallback? onBack;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) => fg.LiquidNavigationBar(
    backdrop: backdrop,
    title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
    includeTopPadding: false,
    titleMinWidth: 100,
    leading: onBack == null
        ? null
        : fg.LiquidNavigationAction(
            backdrop: backdrop,
            label: 'Back',
            icon: Icons.arrow_back_ios_new,
            onPressed: onBack!,
          ),
    trailing: onMore == null
        ? null
        : fg.LiquidNavigationAction(
            backdrop: backdrop,
            label: 'More',
            icon: Icons.more_horiz,
            onPressed: onMore!,
          ),
  );
}

/// Two actual glass regions share a signed-distance surface on shader-capable
/// devices. Their geometry changes with the controlled [joined] state; plain
/// mode keeps separate translucent controls. No captured video is played.
class SpanGlassMorphingControls extends StatelessWidget {
  const SpanGlassMorphingControls({
    super.key,
    required this.backdrop,
    required this.joined,
    required this.onChanged,
  });

  final fg.Backdrop backdrop;
  final bool joined;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 210,
    height: 80,
    child: TweenAnimationBuilder<double>(
      tween: Tween<double>(end: joined ? 1 : 0),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        final left = Rect.fromLTWH(15 + 30 * value, 14, 56, 52);
        final right = Rect.fromLTWH(139 - 30 * value, 14, 56, 52);
        return fg.LiquidFusion(
          backdrop: backdrop,
          blobs: [fg.LiquidBlob(left), fg.LiquidBlob(right)],
          smoothing: 34,
          children: [
            Positioned.fromRect(
              rect: left,
              child: IconButton(
                tooltip: 'Join glass controls',
                onPressed: () => onChanged(true),
                icon: const Icon(Icons.link),
              ),
            ),
            Positioned.fromRect(
              rect: right,
              child: IconButton(
                tooltip: 'Separate glass controls',
                onPressed: () => onChanged(false),
                icon: const Icon(Icons.link_off),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class SpanGlassSheet extends StatelessWidget {
  const SpanGlassSheet({
    super.key,
    required this.backdrop,
    required this.items,
    this.title,
    this.onSelected,
  });

  final fg.Backdrop backdrop;
  final List<fg.LiquidSheetItem> items;
  final String? title;
  final ValueChanged<fg.LiquidSheetItem>? onSelected;

  @override
  Widget build(BuildContext context) => fg.LiquidSheet(
    backdrop: backdrop,
    items: items,
    title: title,
    onSelected: onSelected,
  );
}

/// Uses Flutter's real modal route and the source-backed sheet surface.
/// By default the modal samples the compositor behind it; an explicit layer
/// enables refraction where it covers the captured source.
Future<T?> showSpanGlassSheet<T>({
  required BuildContext context,
  required List<fg.LiquidSheetItem> items,
  String? title,
  fg.Backdrop backdrop = fg.nativeBackdrop,
  fg.LiquidGlassColors? colors,
  fg.GlassQuality? quality,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: Colors.transparent,
  elevation: 0,
  showDragHandle: false,
  builder: (sheetContext) {
    final sheet=SpanGlassSheet(backdrop:backdrop,items:items,title:title,
      onSelected:(_) => Navigator.of(sheetContext).pop());
    return fg.LiquidGlassTheme(
      colors:colors??fg.LiquidGlassColors.forBrightness(Theme.of(sheetContext).brightness),
      child:quality==null?sheet:fg.GlassQualityScope(quality:quality,child:sheet),
    );
  },
);

/// Flutter SDK text editing inside a live refractive capsule. This avoids
/// depending on a separate Material widget tree for input and IME support.
class SpanGlassSearchBar extends StatefulWidget {
  const SpanGlassSearchBar({
    super.key,
    required this.backdrop,
    this.controller,
    this.onChanged,
    this.hint = 'Search',
  });

  final fg.Backdrop backdrop;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final String hint;

  @override
  State<SpanGlassSearchBar> createState() => _SpanGlassSearchBarState();
}

class _SpanGlassSearchBarState extends State<SpanGlassSearchBar> {
  final _internal = TextEditingController();
  TextEditingController get _controller => widget.controller ?? _internal;

  @override
  void dispose() {
    _internal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => fg.LiquidPanel(
    backdrop: widget.backdrop,
    shape: const fg.Capsule(),
    child: Material(
      type: MaterialType.transparency,
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: _controller,
        builder: (context, value, _) => Semantics(
          label:widget.hint,
          child:TextField(
          controller: _controller,
          onChanged: widget.onChanged,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hint:ExcludeSemantics(child:Text(widget.hint,
              style:Theme.of(context).inputDecorationTheme.hintStyle??Theme.of(context).textTheme.bodyLarge?.copyWith(color:Theme.of(context).colorScheme.onSurfaceVariant),
              maxLines:1,overflow:TextOverflow.ellipsis)),
            border: InputBorder.none,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: value.text.isEmpty ? null : IconButton(
              tooltip: 'Clear search',
              onPressed: () {
                _controller.clear();
                widget.onChanged?.call('');
              },
              icon: const Icon(Icons.close),
            ),
          ),
        )),
      ),
    ),
  );
}

class SpanGlassSegmentedControl extends StatelessWidget {
  const SpanGlassSegmentedControl({
    super.key,
    required this.backdrop,
    required this.segments,
    required this.selectedIndex,
    required this.onSelected,
  }) : assert(segments.length > 0),
       assert(selectedIndex >= 0 && selectedIndex < segments.length);

  final fg.Backdrop backdrop;
  final List<Widget> segments;
  final int selectedIndex;
  final ValueChanged<int>? onSelected;

  @override
  Widget build(BuildContext context) => fg.LiquidSegmentedControl(
    backdrop: backdrop,
    segments: segments,
    selectedIndex: selectedIndex,
    onSelected: onSelected,
  );
}

class SpanGlassSlider extends StatelessWidget {
  const SpanGlassSlider({
    super.key,
    required this.backdrop,
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
    this.label = 'Value',
  }) : assert(value >= 0 && value <= 1);

  final fg.Backdrop backdrop;
  final double value;
  final ValueChanged<double>? onChanged;
  final ValueChanged<double>? onChangeEnd;
  final String label;

  @override
  Widget build(BuildContext context) => fg.LiquidSlider(
    backdrop: backdrop,
    value: value,
    onValueChanged: onChanged,
    onChangeEnd: onChangeEnd,
    semanticLabel: label,
    semanticFormatterCallback: (v) => '${(v * 100).round()}%',
  );
}

class SpanGlassSwitch extends StatelessWidget {
  const SpanGlassSwitch({
    super.key,
    required this.backdrop,
    required this.value,
    required this.onChanged,
    this.label = 'Switch',
  });

  final fg.Backdrop backdrop;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String label;

  @override
  Widget build(BuildContext context) => fg.LiquidToggle(
    backdrop: backdrop,
    selected: value,
    onSelect: onChanged,
    semanticLabel: label,
  );
}

class SpanGlassMenu extends StatelessWidget {
  const SpanGlassMenu({
    super.key,
    required this.backdrop,
    required this.items,
    this.label = 'Options',
  });

  final fg.Backdrop backdrop;
  final List<fg.LiquidMenuItem> items;
  final String label;

  @override
  Widget build(BuildContext context) => fg.LiquidMenu(
    backdrop: backdrop,
    items: items,
    anchorBuilder: (context, isOpen, toggle) => SpanGlassButton(
      backdrop: backdrop,
      onPressed: toggle,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          const SizedBox(width: 8),
          Icon(isOpen ? Icons.expand_less : Icons.expand_more, size: 18),
        ],
      ),
    ),
  );
}
