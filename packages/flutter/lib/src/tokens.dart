import 'package:flutter/material.dart';

/// Semantic colors derived from the upstream default OKLCH tokens (see NOTICE)
/// (13a45304), converted to sRGB for Flutter.
class SpanTokens {
  const SpanTokens._(this.dark, [this.palette]);
  final SpanPalette? palette;
  Color? _override(String name) => palette?.colors[name];
  final bool dark;
  static SpanTokens of(BuildContext context) => SpanTokens._(
    Theme.of(context).brightness == Brightness.dark,
    Theme.of(context).extension<SpanPalette>(),
  );
  static const light = SpanTokens._(false);
  static const darkMode = SpanTokens._(true);
  Color get background => _override('background') ?? (dark ? const Color(0xff060607) : const Color(0xfff5f5f5));
  Color get foreground => _override('foreground') ?? (dark ? const Color(0xfffcfcfc) : const Color(0xff18181b));
  Color get surface => _override('surface') ?? (dark ? const Color(0xff18181b) : Colors.white);
  Color get surfaceSecondary => _override('surface-secondary') ?? (dark ? const Color(0xff232325) : const Color(0xffefeff0));
  Color get surfaceTertiary => _override('surface-tertiary') ?? (dark ? const Color(0xff262728) : const Color(0xffeaeaeb));
  Color get overlay => _override('overlay') ?? (surface);
  Color get muted => _override('muted') ?? (dark ? const Color(0xff9f9fa9) : const Color(0xff71717a));
  Color get defaultColor => _override('default') ?? (dark ? const Color(0xff27272a) : const Color(0xffebebec));
  Color get fill => foreground.withValues(alpha: dark ? 0.09 : 0.045);
  Color get accent => _override('accent') ?? (const Color(0xff0485f7));
  Color get accentForeground => _override('accent-foreground') ?? (const Color(0xfffcfcfc));
  Color get success => _override('success') ?? (const Color(0xff17c964));
  Color get warning => _override('warning') ?? (dark ? const Color(0xfff7b750) : const Color(0xfff5a524));
  Color get danger => _override('danger') ?? (dark ? const Color(0xffdb3b3e) : const Color(0xffff383c));
  Color get dangerForeground => _override('danger-foreground') ?? (const Color(0xfffcfcfc));
  Color get border => _override('border') ?? (dark ? const Color(0xff28282c) : const Color(0xffdedee0));
  Color get separator => _override('separator') ?? (dark ? const Color(0xff47474b) : const Color(0xffaaaaad));
  Color get field => _override('field-background') ?? (surface);
  Color get segment => _override('segment') ?? (dark ? const Color(0xff46464c) : Colors.white);
  static const double radius = 8;
  static const double fieldRadius = 14;
  static const double disabledOpacity = .5;
  static const double spacing = 4;
}

ThemeData spanTheme({Brightness brightness = Brightness.light, SpanPalette? palette}) {
  final t = SpanTokens._(brightness == Brightness.dark, palette);
  return ThemeData(
    useMaterial3: true,
    extensions: [if (palette != null) palette],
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

/// Optional color override. Default Span remains unchanged when not installed.
class SpanPalette extends ThemeExtension<SpanPalette> {
  const SpanPalette(this.colors);
  final Map<String, Color> colors;
  @override SpanPalette copyWith({Map<String,Color>? colors}) => SpanPalette(colors ?? this.colors);
  @override SpanPalette lerp(SpanPalette? other,double t) {
    if (other == null) return this;
    return SpanPalette({for(final key in {...colors.keys,...other.colors.keys})
      key: Color.lerp(colors[key],other.colors[key],t) ?? (colors[key]??other.colors[key]!)});
  }
}
/// Optional showcase color palettes, converted from HeroUI Native's Apache-2.0
/// example/themes/{lavander,mint,sky}.css at commit 13a45304.
/// Font and per-theme radii are not changed by these semantic color overrides.
SpanPalette? spanShowcasePalette(String name,Brightness b) {
  final dark = b == Brightness.dark;
  if (name == 'Lavender') return dark ? const SpanPalette({
    'background': Color(0xff07050a),
    'foreground': Color(0xfffcfcfc),
    'surface': Color(0xff1d1327),
    'surface-secondary': Color(0xff27202f),
    'surface-tertiary': Color(0xff2a2333),
    'overlay': Color(0xff1c1524),
    'muted': Color(0xffa49cb0),
    'default': Color(0xff29262d),
    'accent': Color(0xffc79ef7),
    'accent-foreground': Color(0xff0e0814),
    'success': Color(0xff00cc73),
    'warning': Color(0xfff2ba47),
    'danger': Color(0xffdd3a26),
    'danger-foreground': Color(0xfffcfcfc),
    'border': Color(0xff2b272f),
    'separator': Color(0xff57535c),
    'field-background': Color(0xff1c1524),
    'segment': Color(0xff48454d),
  }) : const SpanPalette({
    'background': Color(0xfff7f3fe),
    'foreground': Color(0xff19181b),
    'surface': Color(0xfffffeff),
    'surface-secondary': Color(0xfff2edf8),
    'surface-tertiary': Color(0xffede8f3),
    'overlay': Color(0xfffffeff),
    'muted': Color(0xff766e81),
    'default': Color(0xffede9f4),
    'accent': Color(0xffc79ef7),
    'accent-foreground': Color(0xff0e0814),
    'success': Color(0xff00cc73),
    'warning': Color(0xfff0a900),
    'danger': Color(0xffff3713),
    'danger-foreground': Color(0xfffcfcfc),
    'border': Color(0xffe0dce6),
    'separator': Color(0xffc6c2cc),
    'field-background': Color(0xfffffeff),
    'segment': Color(0xfffffdff),
  });
  if (name == 'Mint') return dark ? const SpanPalette({
    'background': Color(0xff030704),
    'foreground': Color(0xfffcfcfc),
    'surface': Color(0xff0e1c13),
    'surface-secondary': Color(0xff1c261f),
    'surface-tertiary': Color(0xff1f2a23),
    'overlay': Color(0xff0f1c13),
    'muted': Color(0xff95a599),
    'default': Color(0xff232925),
    'accent': Color(0xff80dba2),
    'accent-foreground': Color(0xff040e07),
    'success': Color(0xff5ec43b),
    'warning': Color(0xffffaf57),
    'danger': Color(0xffdb355c),
    'danger-foreground': Color(0xfffcfcfc),
    'border': Color(0xff242b26),
    'separator': Color(0xff505752),
    'field-background': Color(0xff0f1c13),
    'segment': Color(0xff424944),
  }) : const SpanPalette({
    'background': Color(0xffeff8f2),
    'foreground': Color(0xff161917),
    'surface': Color(0xfffcfffd),
    'surface-secondary': Color(0xffeaf1ec),
    'surface-tertiary': Color(0xffe5ece7),
    'overlay': Color(0xfffdfffe),
    'muted': Color(0xff67766c),
    'default': Color(0xffe5eee8),
    'accent': Color(0xff80dba2),
    'accent-foreground': Color(0xff040e07),
    'success': Color(0xff5ec43b),
    'warning': Color(0xffff9c37),
    'danger': Color(0xffff2e63),
    'danger-foreground': Color(0xfffcfcfc),
    'border': Color(0xffd8e0da),
    'separator': Color(0xffbec6c1),
    'field-background': Color(0xfffcfffd),
    'segment': Color(0xfff9fffc),
  });
  if (name == 'Sky') return dark ? const SpanPalette({
    'background': Color(0xff040607),
    'foreground': Color(0xfffcfcfc),
    'surface': Color(0xff121a1d),
    'surface-secondary': Color(0xff1f2427),
    'surface-tertiary': Color(0xff22282a),
    'overlay': Color(0xff14191c),
    'muted': Color(0xff9aa1a4),
    'default': Color(0xff252829),
    'accent': Color(0xff00cbff),
    'accent-foreground': Color(0xff000e15),
    'success': Color(0xff34c859),
    'warning': Color(0xfffbb551),
    'danger': Color(0xffdc3847),
    'danger-foreground': Color(0xfffcfcfc),
    'border': Color(0xff26292b),
    'separator': Color(0xff535657),
    'field-background': Color(0xff14191c),
    'segment': Color(0xff444749),
  }) : const SpanPalette({
    'background': Color(0xfff2f6f8),
    'foreground': Color(0xff16191a),
    'surface': Color(0xfffdffff),
    'surface-secondary': Color(0xffecf0f2),
    'surface-tertiary': Color(0xffe7ebed),
    'overlay': Color(0xfffeffff),
    'muted': Color(0xff6c7376),
    'default': Color(0xffe8eced),
    'accent': Color(0xff00cbff),
    'accent-foreground': Color(0xff000e15),
    'success': Color(0xff34c859),
    'warning': Color(0xfff9a228),
    'danger': Color(0xffff3448),
    'danger-foreground': Color(0xfffcfcfc),
    'border': Color(0xffdbdfe0),
    'separator': Color(0xffc1c5c6),
    'field-background': Color(0xfffdffff),
    'segment': Color(0xfffcffff),
  });
  return null;
}
