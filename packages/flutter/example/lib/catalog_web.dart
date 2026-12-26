// Independent Span documentation layout; no third-party website assets.
import 'package:flutter/material.dart';
import 'package:span/span.dart';

import 'catalog_usage.dart';

const _canvas = Color(0xff080808);
const _panel = Color(0xff101011);
const _border = Color(0xff262627);
const _muted = Color(0xffa1a1aa);
const _ink = Color(0xfff4f4f5);

const _groups = <String, List<String>>{
  'Actions': ['button','close-button','link-button','pressable-feedback','avatar','chip','tag-group','text','description'],
  'Fields': ['input','input-group','input-otp','label','control-field','field-error','search-field','text-area','text-field'],
  'Selection': ['checkbox','radio','radio-group','switch','slider','select','tabs'],
  'Layout': ['accordion','card','list-group','surface','separator','glass-view','theme-background','scroll-shadow','skeleton','skeleton-group','spinner'],
  'Overlays': ['alert','bottom-sheet','dialog','menu','sub-menu','popover','toast','portal'],
};

class CatalogWeb extends StatefulWidget {
  const CatalogWeb({super.key, required this.demos, required this.title, this.initialComponent});
  final Map<String, WidgetBuilder> demos;
  final String Function(String) title;
  final String? initialComponent;
  @override
  State<CatalogWeb> createState() => _CatalogWebState();
}

class _CatalogWebState extends State<CatalogWeb> {
  String? component;
  String section = 'All';
  String query = '';
  bool lightPreview = false;
  final ScrollController contentScroll = ScrollController();
  final searchController = TextEditingController();
  final anchors = <String, GlobalKey>{};
  @override
  void initState() {
    super.initState();
    component = widget.initialComponent;
  }
  @override
  void dispose() {
    contentScroll.dispose();
    searchController.dispose();
    super.dispose();
  }
  GlobalKey _anchor(String name) => anchors.putIfAbsent(name, GlobalKey.new);
  void _resetScroll() {
    if (contentScroll.hasClients) contentScroll.jumpTo(0);
  }
  void _choose(String? value) {
    setState(() => component = value);
    _resetScroll();
  }
  void _setSection(String value) {
    setState(() { section = value; component = null; });
    _resetScroll();
  }
  void _jump(String name) {
    final target = anchors[name]?.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(target, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    } else {
      _setSection(name);
    }
  }
  ThemeData get _previewTheme => spanTheme(brightness: lightPreview ? Brightness.light : Brightness.dark);
  bool _matches(String id) => widget.demos.containsKey(id) && widget.title(id).toLowerCase().contains(query.toLowerCase().trim());

  @override
  Widget build(BuildContext context) => Theme(
    data: spanTheme(brightness: Brightness.dark).copyWith(
      scaffoldBackgroundColor: _canvas,
      dividerColor: _border,
    ),
    child: LayoutBuilder(builder: (context, bounds) {
      final desktop = bounds.maxWidth >= 1000;
      final showRight = bounds.maxWidth >= 1220;
      return Scaffold(
        backgroundColor: _canvas,
        drawer: desktop ? null : Drawer(backgroundColor: _canvas, child: _sidebar(closeDrawer: true)),
        body: SafeArea(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (desktop) SizedBox(width: 225, child: DecoratedBox(
            decoration: const BoxDecoration(border: Border(right: BorderSide(color: _border))),
            child: _sidebar(),
          )),
          Expanded(child: Column(children: [
            Builder(builder: (context) => _topBar(context, desktop)),
            Expanded(child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: SingleChildScrollView(
                controller: contentScroll,
                padding: EdgeInsets.symmetric(horizontal: desktop ? 38 : 20, vertical: 36),
                child: Center(child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: component == null ? _overview() : _component(component!),
                )),
              )),
              if (showRight) SizedBox(width: 190, child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 40, 24, 0),
                child: _rightNav(),
              )),
            ])),
          ])),
        ])),
      );
    }),
  );

  Widget _brand() => const Row(children: [
    Icon(Icons.layers_outlined, color: _ink, size: 30),
    SizedBox(width: 9),
    Text('Span', style: TextStyle(fontSize: 23, letterSpacing: -1, fontWeight: FontWeight.w800, color: _ink)),
  ]);

  Widget _sidebar({bool closeDrawer = false}) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 20, 12, 24),
    children: [
      Padding(padding: const EdgeInsets.fromLTRB(8, 4, 0, 25), child: _brand()),
      const Padding(padding: EdgeInsets.fromLTRB(9, 0, 0, 8), child: Text('DOCUMENTATION', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _muted, letterSpacing: .7))),
      _navItem('All Components', component == null, () { _choose(null); if (closeDrawer) Navigator.maybePop(context); }),
      _navItem('GitHub repository', false, () => openCatalogLink(context, 'https://github.com/rsmp15/span')),
      for (final group in _groups.entries) ...[
        Padding(padding: const EdgeInsets.fromLTRB(9, 21, 0, 7), child: Text(group.key.toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _muted, letterSpacing: .7))),
        for (final id in group.value)
          _navItem(widget.title(id), component == id, () { _choose(id); if (closeDrawer) Navigator.maybePop(context); }),
      ],
    ],
  );

  Widget _navItem(String label, bool active, VoidCallback action) => Material(
    color: active ? _panel : Colors.transparent,
    borderRadius: BorderRadius.circular(8),
    child: InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: action,
      child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8), child: Text(label, style: TextStyle(color: active ? _ink : _muted, fontSize: 13, fontWeight: active ? FontWeight.w600 : FontWeight.w400))),
    ),
  );

  Widget _topBar(BuildContext context, bool desktop) => Container(
    height: 65,
    padding: EdgeInsets.symmetric(horizontal: desktop ? 28 : 12),
    decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: _border))),
    child: Row(children: [
      if (!desktop) IconButton(tooltip: 'Open components navigation', onPressed: () => Scaffold.of(context).openDrawer(), icon: const Icon(Icons.menu)),
      if (!desktop) _brand() else const Text('Docs / Components', style: TextStyle(color: _muted, fontSize: 13)),
      const Spacer(),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(foregroundColor: _ink, side: const BorderSide(color: _border), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12)),
        onPressed: () => setState(() => lightPreview = !lightPreview),
        icon: Icon(lightPreview ? Icons.dark_mode_outlined : Icons.light_mode_outlined, size: 16),
        label: Text(lightPreview ? 'Dark preview' : 'Light preview', style: const TextStyle(fontSize: 12)),
      ),
      const SizedBox(width: 8),
      IconButton(tooltip: 'Source repository', onPressed: () => openCatalogLink(context, 'https://github.com/rsmp15/span'), icon: const Icon(Icons.code, size: 19)),
    ]),
  );

  Widget _rightNav() {
    final labels = component == null ? ['Overview', ..._groups.keys] : ['Preview', 'Usage', 'Attribution'];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('On this page', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _ink)),
      const SizedBox(height: 12),
      for (final label in labels) TextButton(
        style: TextButton.styleFrom(foregroundColor: _muted, padding: EdgeInsets.zero, minimumSize: const Size(0, 32), alignment: Alignment.centerLeft),
        onPressed: () => label == 'Overview' ? _resetScroll() : _jump(label),
        child: Text(label, style: const TextStyle(fontSize: 13)),
      ),
    ]);
  }

  Widget _overview() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    const Text('All Components', style: TextStyle(fontSize: 38, letterSpacing: -1.4, fontWeight: FontWeight.w700, color: _ink)),
    const SizedBox(height: 12),
    const Text('Explore the Span design system. 44 interactive Flutter previews and real code examples across three native frameworks.', style: TextStyle(color: _muted, fontSize: 15, height: 1.55)),
    const SizedBox(height: 28),
    TextField(
      key: const ValueKey('component-search'),
      controller: searchController,
      onChanged: (text) => setState(() => query = text),
      style: const TextStyle(color: _ink, fontSize: 14),
      decoration: InputDecoration(
        hintText: 'Search components',
        prefixIcon: const Icon(Icons.search, size: 19),
        suffixIcon: query.isEmpty ? null : IconButton(tooltip: 'Clear search', onPressed: () { searchController.clear(); setState(() => query = ''); }, icon: const Icon(Icons.close, size: 18)),
        filled: true,
        fillColor: _panel,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: _border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: _border)),
      ),
    ),
    const SizedBox(height: 12),
    Wrap(spacing: 6, runSpacing: 6, children: [
      for (final group in ['All', ..._groups.keys])
        ChoiceChip(label: Text(group), selected: section == group, onSelected: (_) => _setSection(group)),
    ]),
    const SizedBox(height: 30),
    if (!_groups.entries.any((group) => (section == 'All' || section == group.key) && group.value.any(_matches))) const Text('No matching components.'),
    for (final group in _groups.entries)
      if ((section == 'All' || section == group.key) && group.value.any(_matches)) ...[
        Text(group.key, key: _anchor(group.key), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: _ink)),
        const SizedBox(height: 16),
        LayoutBuilder(builder: (context, bounds) {
          final names = group.value.where(_matches).toList();
          final count = bounds.maxWidth >= 650 ? 3 : bounds.maxWidth >= 390 ? 2 : 1;
          return GridView.builder(
            shrinkWrap: true,
            primary: false,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: names.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: count, mainAxisSpacing: 16, crossAxisSpacing: 16, mainAxisExtent: 278),
            itemBuilder: (_, index) => _thumbnail(names[index]),
          );
        }),
        const SizedBox(height: 34),
      ],
    const CatalogAttribution(),
  ]);

  Widget _thumbnail(String id) => Material(
    color: _panel,
    borderRadius: BorderRadius.circular(13),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      key: ValueKey('nav/$id'),
      onTap: () => _choose(id),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: ColoredBox(
              color: lightPreview ? const Color(0xffe4e4e7) : const Color(0xff19191c),
              child: Center(child: FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(width: 440, height: 720, child: IgnorePointer(
                  child: TickerMode(enabled: false, child: Theme(
                    data: _previewTheme,
                    child: Builder(builder: (context) => Material(
                      color: SpanTokens.of(context).background,
                      child: ClipRect(child: SingleChildScrollView(
                        physics: const NeverScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 22, 16, 20),
                        child: Builder(builder: widget.demos[id]!),
                      )),
                    )),
                  )),
                )),
              )),
            ),
          ),
        )),
        Padding(padding: const EdgeInsets.fromLTRB(13, 12, 12, 13), child: Row(children: [
          Expanded(child: Text(widget.title(id), style: const TextStyle(color: _ink, fontWeight: FontWeight.w600, fontSize: 14))),
          const Icon(Icons.arrow_outward, size: 15, color: _muted),
        ])),
      ]),
    ),
  );

  Widget _component(String id) {
    final demo = widget.demos[id];
    if (demo == null) return const Text('Component not found.');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Align(alignment: Alignment.centerLeft, child: TextButton.icon(
        onPressed: () => _choose(null),
        icon: const Icon(Icons.chevron_left, size: 19),
        label: const Text('All Components'),
      )),
      const SizedBox(height: 12),
      Text(widget.title(id), style: const TextStyle(fontSize: 38, letterSpacing: -1.4, fontWeight: FontWeight.w700, color: _ink)),
      const SizedBox(height: 9),
      const Text('Try the live Flutter example and inspect the implementation for your framework.', style: TextStyle(color: _muted, fontSize: 15)),
      const SizedBox(height: 26),
      Text('Preview', key: _anchor('Preview'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
      const SizedBox(height: 10),
      const Text('Interactive Flutter browser preview. Native SwiftUI and Kotlin are separate device examples.', style: TextStyle(color: _muted, fontSize: 13)),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: _panel, border: Border.all(color: _border), borderRadius: BorderRadius.circular(12)),
        alignment: Alignment.center,
        child: LayoutBuilder(builder: (context, bounds) {
          final preview = SizedBox(width: 440, child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 560),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Theme(data: _previewTheme, child: Builder(builder: (context) => Material(
                color: SpanTokens.of(context).background,
                child: SingleChildScrollView(padding: const EdgeInsets.all(18), child: Builder(builder: demo)),
              ))),
            ),
          ));
          return bounds.maxWidth < 440
              ? SingleChildScrollView(scrollDirection: Axis.horizontal, child: preview)
              : preview;
        }),
      ),
      const SizedBox(height: 32),
      KeyedSubtree(key: _anchor('Usage'), child: CatalogUsage(key: ValueKey('usage/$id'), component: id)),
      const SizedBox(height: 32),
      Text('Attribution', key: _anchor('Attribution'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600)),
      const SizedBox(height: 10),
      const CatalogAttribution(),
    ]);
  }
}
