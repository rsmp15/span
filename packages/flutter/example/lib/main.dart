import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'catalog_usage.dart';
import 'catalog_web.dart';
import 'package:span/span.dart';
import 'actions_demo.dart';
import 'fields_demo.dart';
import 'controls_demo.dart';
import 'containers_demo.dart';
import 'overlays_demo.dart';

final componentDemos = <String, WidgetBuilder>{
  ...actionsDemos(),
  ...fieldsDemos(),
  ...controlsDemos(),
  ...containersDemos(),
  ...overlaysDemos(),
};

String componentTitle(String name) => name.split('-').map((word) =>
  word == 'otp' ? 'OTP' : word[0].toUpperCase() + word.substring(1)).join(' ');

void main() {
  final parameters = kIsWeb ? Uri.base.queryParameters : const <String, String>{};
  final component = parameters['component'];
  runApp(GalleryApp(
    initialComponent: componentDemos.containsKey(component) ? component : null,
    initialBrightness: parameters['theme'] == 'dark' ? Brightness.dark : Brightness.light,
    embedded: parameters['embed'] == '1',
  ));
}

class GalleryApp extends StatefulWidget {
  const GalleryApp({super.key, this.initialComponent, this.initialBrightness = Brightness.light, this.embedded = false});
  final String? initialComponent;
  final bool embedded;
  final Brightness initialBrightness;
  @override
  State<GalleryApp> createState() => _GalleryAppState();
}

class _GalleryAppState extends State<GalleryApp> {
  late bool _dark = widget.initialBrightness == Brightness.dark;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Span',
    theme: spanTheme(),
    darkTheme: spanTheme(brightness: Brightness.dark),
    themeMode: _dark ? ThemeMode.dark : ThemeMode.light,
    home: kIsWeb && widget.embedded && widget.initialComponent != null ? EmbeddedPreview(name: widget.initialComponent!) : kIsWeb ? CatalogWeb(demos: componentDemos, title: componentTitle, initialComponent: widget.initialComponent) : widget.initialComponent == null
      ? GalleryHome(dark: _dark, toggle: () => setState(() => _dark = !_dark))
      : ComponentPage(name: widget.initialComponent!),
  );
}

class GalleryHome extends StatefulWidget {
  const GalleryHome({super.key, required this.dark, required this.toggle});
  final bool dark;
  final VoidCallback toggle;
  @override
  State<GalleryHome> createState() => _GalleryHomeState();
}

class _GalleryHomeState extends State<GalleryHome> {
  String query = '';
  @override
  Widget build(BuildContext context) {
    final t = SpanTokens.of(context);
    final names = componentDemos.keys.where((n) => n.contains(query.toLowerCase().replaceAll(' ', '-'))).toList()..sort();
    return Scaffold(
      appBar: AppBar(title: const Text('Span', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [IconButton(tooltip: widget.dark ? 'Light theme' : 'Dark theme', onPressed: widget.toggle,
          icon: Icon(widget.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined))]),
      body: SafeArea(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Component library', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: t.foreground)),
            const SizedBox(height: 4),
            Text(kIsWeb ? '${componentDemos.length} components · Live Flutter previews and native SwiftUI / Kotlin code' : '${componentDemos.length} Flutter component previews', style: TextStyle(fontSize: 13, color: t.muted)),
            if (kIsWeb) const Text('One design system across three native frameworks.', style: TextStyle(fontSize: 14)),
            const SizedBox(height: 16),
            TextField(key: const ValueKey('component-search'), onChanged: (v) => setState(() => query = v),
              decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: 'Find a component',
                filled: true, fillColor: t.surface, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none))),
          ])),
        Expanded(child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          itemCount: names.length,
          separatorBuilder: (_, _) => const SizedBox(height: 6),
          itemBuilder: (context, i) {
            final name = names[i];
            return Material(color: t.surface, borderRadius: BorderRadius.circular(12),
              child: ListTile(key: ValueKey('nav/$name'), title: Text(componentTitle(name), style: const TextStyle(fontWeight: FontWeight.w500)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ComponentPage(name: name)))));
          },
        )),
      ])),
    );
  }
}

class ComponentPage extends StatelessWidget {
  const ComponentPage({super.key, required this.name});
  final String name;
  @override
  Widget build(BuildContext context) {
    final demo = componentDemos[name];
    final t = SpanTokens.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(componentTitle(name), key: ValueKey('title/$name'), style: const TextStyle(fontWeight: FontWeight.w600))),
      body: SafeArea(child: SingleChildScrollView(
        key: ValueKey('page/$name'),
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (kIsWeb) ...[
            Text('Span / Components / ${componentTitle(name)}', style: TextStyle(fontSize: 12, color: t.muted)),
            const SizedBox(height: 12),
            Text(componentTitle(name), style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: t.foreground)),
            const SizedBox(height: 16),
            if (demo != null) LayoutBuilder(builder: (context, constraints) {
              final preview = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('Interactive preview · Flutter web', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: t.foreground)),
                const SizedBox(height: 8),
                Text('Try the component here. SwiftUI and Kotlin tabs provide native source examples, not browser simulations.', style: TextStyle(fontSize: 13, color: t.muted)),
                const SizedBox(height: 16),
                Builder(builder: demo),
              ]);
              final usage = CatalogUsage(component: name);
              if (constraints.maxWidth >= 940) {
                return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: preview),
                  const SizedBox(width: 36),
                  Expanded(child: usage),
                ]);
              }
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                usage,
                const SizedBox(height: 32),
                preview,
              ]);
            }) else const Text('Component not found'),
            const SizedBox(height: 28),
            const CatalogAttribution(),
          ] else ...[
            Text('Span · Flutter', style: TextStyle(fontSize: 12, color: t.muted)),
            const SizedBox(height: 20),
            if (demo != null) Builder(builder: demo) else const Text('Component not found'),
          ],
          const SizedBox(height: 24),
        ]),
      )),
    );
  }
}

class EmbeddedPreview extends StatelessWidget {
  const EmbeddedPreview({super.key, required this.name});
  final String name;
  @override
  Widget build(BuildContext context) {
    final demo = componentDemos[name];
    return Scaffold(
      body: SafeArea(child: LayoutBuilder(builder: (context, constraints) {
        final child = SizedBox(width: 440, child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: demo == null ? const Text('Component not found') : Builder(builder: demo),
        ));
        return Center(child: constraints.maxWidth < 440
            ? SingleChildScrollView(scrollDirection: Axis.horizontal, child: child)
            : child);
      })),
    );
  }
}
