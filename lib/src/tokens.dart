import 'package:flutter/material.dart';

/// Semantic colors derived from the upstream HeroUI Native default OKLCH tokens
/// (13a45304), converted to sRGB for Flutter.
class HeroTokens {
  const HeroTokens._(this.dark);
  final bool dark;
  static HeroTokens of(BuildContext context) => HeroTokens._(
    Theme.of(context).brightness == Brightness.dark,
  );
  static const light = HeroTokens._(false);
  static const darkMode = HeroTokens._(true);
  Color get background => dark ? const Color(0xff060607) : const Color(0xfff5f5f5);
  Color get foreground => dark ? const Color(0xfffcfcfc) : const Color(0xff18181b);
  Color get surface => dark ? const Color(0xff18181b) : Colors.white;
  Color get surfaceSecondary => dark ? const Color(0xff232325) : const Color(0xffefeff0);
  Color get surfaceTertiary => dark ? const Color(0xff262728) : const Color(0xffeaeaeb);
  Color get overlay => surface;
  Color get muted => dark ? const Color(0xff9f9fa9) : const Color(0xff71717a);
  Color get defaultColor => dark ? const Color(0xff27272a) : const Color(0xffebebec);
  Color get fill => foreground.withValues(alpha: dark ? 0.09 : 0.045);
  Color get accent => const Color(0xff0485f7);
  Color get accentForeground => const Color(0xfffcfcfc);
  Color get success => const Color(0xff17c964);
  Color get warning => dark ? const Color(0xfff7b750) : const Color(0xfff5a524);
  Color get danger => dark ? const Color(0xffdb3b3e) : const Color(0xffff383c);
  Color get dangerForeground => const Color(0xfffcfcfc);
  Color get border => dark ? const Color(0xff28282c) : const Color(0xffdedee0);
  Color get separator => dark ? const Color(0xff47474b) : const Color(0xffaaaaad);
  Color get field => surface;
  Color get segment => dark ? const Color(0xff46464c) : Colors.white;
  static const double radius = 8;
  static const double fieldRadius = 14;
  static const double disabledOpacity = .5;
  static const double spacing = 4;
}

ThemeData heroTheme({Brightness brightness = Brightness.light}) {
  final t = brightness == Brightness.dark ? HeroTokens.darkMode : HeroTokens.light;
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: t.background,
    colorScheme: ColorScheme.fromSeed(seedColor: t.accent, brightness: brightness).copyWith(
      primary: t.accent, onPrimary: t.accentForeground, surface: t.surface,
      onSurface: t.foreground, error: t.danger, onError: t.dangerForeground,
      outline: t.border,
    ),
    splashFactory: NoSplash.splashFactory,
    fontFamily: 'Inter',
    textTheme: const TextTheme(bodyMedium: TextStyle(fontSize: 14), bodyLarge: TextStyle(fontSize: 16)),
    appBarTheme: AppBarTheme(backgroundColor: t.background, foregroundColor: t.foreground, elevation: 0),
  );
}
