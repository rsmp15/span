import 'package:flutter/material.dart';
import 'package:span/span.dart';
import 'actions_demo.dart';
import 'fields_demo.dart';
import 'controls_demo.dart';
import 'containers_demo.dart';
import 'overlays_demo.dart';
import 'glass_demo.dart';
import 'advanced_demo.dart';

final componentDemos = <String, WidgetBuilder>{
  ...actionsDemos(),
  ...fieldsDemos(),
  ...controlsDemos(),
  ...containersDemos(),
  ...overlaysDemos(),
  ...glassDemos(),
  ...advancedDemos(),
  for (final family in spanMotionFamilies)
    'motion-$family': (_) => SpanMotionFamily(family: family),
};

String componentTitle(String name) => name.split('-').map((word) =>
  word == 'otp' ? 'OTP' : word[0].toUpperCase() + word.substring(1)).join(' ');

void main() => runApp(const GalleryApp());

class GalleryApp extends StatefulWidget {
  const GalleryApp({super.key, this.initialComponent, this.initialBrightness = Brightness.light});
  final String? initialComponent;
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
    home: widget.initialComponent == null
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
            Text('${componentDemos.length} native Flutter component previews', style: TextStyle(fontSize: 13, color: t.muted)),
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
          Text('Span · Flutter', style: TextStyle(fontSize: 12, color: t.muted)),
          const SizedBox(height: 20),
          if (demo != null) Builder(builder: demo) else const Text('Component not found'),
          const SizedBox(height: 24),
        ]),
      )),
    );
  }
}
