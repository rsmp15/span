import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:span/span.dart';
import 'package:url_launcher/url_launcher.dart';

import 'catalog_snippets.dart';

const _repo = 'https://github.com/rsmp15/span';
const _flutterRef = 'f7edabab94961ad7fe408d2ac2e31783f7727357';
const _swiftRef = '84109813a76757ff8d9eff78f353da96efe3433d';
const _kotlinRef = '05d123aacba86b45642bd6fe6e330b0f720cea2f';

extension on CatalogLanguage {
  String get label => switch (this) {
    CatalogLanguage.flutter => 'Flutter',
    CatalogLanguage.swift => 'SwiftUI',
    CatalogLanguage.kotlin => 'Kotlin',
  };

  String get setup => switch (this) {
    CatalogLanguage.flutter =>
      'Add span from packages/flutter in the repository as a Dart path dependency. Use spanTheme() in MaterialApp; build the example widget inside a Scaffold.',
    CatalogLanguage.swift =>
      'For iOS 16+, add the Swift package at packages/swift in Xcode. Link the SpanUI product and import SpanUI. Display ExampleView() in your app.',
    CatalogLanguage.kotlin =>
      'Use JDK 17, Android SDK 35 and Gradle 8.9. Add the packages/kotlin :span module as an implementation dependency; use Jetpack Compose and call Example() from setContent.',
  };

  String get status => switch (this) {
    CatalogLanguage.flutter =>
      'Flutter Android simulator: 44 component render/scroll checks passed at f7edaba. iOS simulator result not yet verified here.',
    CatalogLanguage.swift =>
      'Native SwiftUI source available. Simulator verification pending at the linked revision; not represented by the Flutter browser preview.',
    CatalogLanguage.kotlin =>
      'Kotlin Compose Android API 35 emulator CI passed at 05d123aa, including all 44 catalog families. Not represented by the Flutter browser preview.',
  };

  String get packageUrl => switch (this) {
    CatalogLanguage.flutter => '$_repo/tree/$_flutterRef/packages/flutter',
    CatalogLanguage.swift => '$_repo/tree/$_swiftRef/packages/swift',
    CatalogLanguage.kotlin => '$_repo/tree/$_kotlinRef/packages/kotlin',
  };
}

Future<void> openCatalogLink(BuildContext context, String url) async {
  try {
    if (await launchUrl(Uri.parse(url))) return;
  } catch (_) {
    // Browser pop-up settings or unavailable handlers can prevent a launch.
  }
  if (!context.mounted) return;
  await Clipboard.setData(ClipboardData(text: url));
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open the source; link copied.')),
    );
  }
}

class CatalogAttribution extends StatelessWidget {
  const CatalogAttribution({super.key});
  @override
  Widget build(BuildContext context) => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 4,
    children: [
      const Text('Independent Span adaptation of HeroUI Native v1.1.2 · Apache-2.0'),
      TextButton(
        onPressed: () => openCatalogLink(context, '$_repo/blob/$_flutterRef/LICENSE'),
        child: const Text('License'),
      ),
      TextButton(
        onPressed: () => openCatalogLink(context, '$_repo/blob/c7fed1af467623cdace3925e6f4b1e1d86f1b285/NOTICE'),
        child: const Text('Notice'),
      ),
    ],
  );
}

class CatalogUsage extends StatefulWidget {
  const CatalogUsage({super.key, required this.component});
  final String component;
  @override
  State<CatalogUsage> createState() => _CatalogUsageState();
}

class _CatalogUsageState extends State<CatalogUsage> {
  CatalogLanguage language = CatalogLanguage.flutter;
  bool copied = false;
  final ScrollController _vertical = ScrollController();
  final ScrollController _horizontal = ScrollController();

  @override
  void dispose() {
    _vertical.dispose();
    _horizontal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = SpanTokens.of(context);
    final snippets = catalogSnippets[widget.component];
    final snippet = snippets?[language];
    if (snippet == null) return const Text('Source example not available.');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Usage', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20, color: tokens.foreground)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final option in CatalogLanguage.values)
              ChoiceChip(
                key: ValueKey('language/${option.name}'),
                label: Text(option.label),
                selected: language == option,
                onSelected: (_) => setState(() {
                  language = option;
                  copied = false;
                  if (_vertical.hasClients) _vertical.jumpTo(0);
                  if (_horizontal.hasClients) _horizontal.jumpTo(0);
                }),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(language.status, style: TextStyle(fontSize: 13, color: tokens.muted)),
        const SizedBox(height: 8),
        Text(language.setup),
        Wrap(
          spacing: 4,
          children: [
            TextButton.icon(
              onPressed: () => openCatalogLink(context, language.packageUrl),
              icon: const Icon(Icons.open_in_new, size: 16),
              label: const Text('Package setup'),
            ),
            TextButton.icon(
              onPressed: () => openCatalogLink(context, snippet.details ?? snippet.source),
              icon: const Icon(Icons.code, size: 16),
              label: const Text('View source'),
            ),
            TextButton.icon(
              onPressed: () async {
                try {
                  await Clipboard.setData(ClipboardData(text: snippet.code));
                  if (mounted) setState(() => copied = true);
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Clipboard unavailable. Select the code to copy it manually.')),
                    );
                  }
                }
              },
              key: const ValueKey('copy-code'),
              icon: Icon(copied ? Icons.check : Icons.copy, size: 16),
              label: Text(copied ? 'Copied' : 'Copy code'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        DecoratedBox(
          decoration: BoxDecoration(
            color: tokens.surface,
            border: Border.all(color: tokens.border),
            borderRadius: BorderRadius.circular(12),
          ),
          child: SizedBox(
            height: 370,
            child: Scrollbar(
              controller: _vertical,
              thumbVisibility: true,
              child: SingleChildScrollView(
                controller: _vertical,
                padding: const EdgeInsets.all(14),
                child: Scrollbar(
                  controller: _horizontal,
                  thumbVisibility: true,
                  notificationPredicate: (notification) => notification.metrics.axis == Axis.horizontal,
                  child: SingleChildScrollView(
                    controller: _horizontal,
                    scrollDirection: Axis.horizontal,
                    child: SelectableText(
                      snippet.code,
                      key: ValueKey('code/${language.name}'),
                      style: TextStyle(fontFamily: 'monospace', fontSize: 13, height: 1.5, color: tokens.foreground),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text('Source-derived usage examples, not a claim of identical native rendering.', style: TextStyle(fontSize: 12, color: tokens.muted)),
      ],
    );
  }
}
