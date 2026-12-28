import 'package:material_ui/material_ui.dart';

class CanonPalette {
  const CanonPalette({
    required this.id,
    required this.name,
    required this.bg,
    required this.card,
    required this.fg,
    required this.fgSecondary,
    required this.muted,
    required this.mutedFg,
    required this.accentBg,
    required this.border,
    required this.borderStrong,
    required this.primary,
    required this.primaryFg,
    required this.destructive,
    required this.warning,
    required this.success,
    required this.isDark,
    this.fontFamily,
  });

  final String id;
  final String name;
  final Color bg;
  final Color card;
  final Color fg;
  final Color fgSecondary;
  final Color muted;
  final Color mutedFg;
  final Color accentBg;
  final Color border;
  final Color borderStrong;
  final Color primary;
  final Color primaryFg;
  final Color destructive;
  final Color warning;
  final Color success;
  final bool isDark;
  final String? fontFamily;

  Color get primarySoft => primary.withValues(alpha: isDark ? 0.16 : 0.11);
}

class CanonThemeDef {
  const CanonThemeDef({
    required this.id,
    required this.name,
    required this.light,
    required this.dark,
  });

  final String id;
  final String name;
  final CanonPalette light;
  final CanonPalette dark;

  CanonPalette resolve(bool isDark) => isDark ? dark : light;
}

const kCanonThemes = <CanonThemeDef>[
  // Default: FahmTools Coral — matches the official Swiss-army-knife logo (#F06D42)
  CanonThemeDef(
    id: 'fahm',
    name: 'FahmTools',
    light: CanonPalette(
      id: 'fahm',
      name: 'FahmTools',
      bg: Color(0xFFFAF6F1),
      card: Color(0xFFFFFCF8),
      fg: Color(0xFF1A2230),
      fgSecondary: Color(0xFF2B374C),
      muted: Color(0xFFF0EAE1),
      mutedFg: Color(0xFF5D6673),
      accentBg: Color(0xFFF7E2D4),
      border: Color(0xFFDFD5C8),
      borderStrong: Color(0xFFC4B6A4),
      primary: Color(0xFFDF5A2B),
      primaryFg: Color(0xFFFFFCF8),
      destructive: Color(0xFFC62828),
      warning: Color(0xFFB96F08),
      success: Color(0xFF1E7B42),
      isDark: false,
    ),
    dark: CanonPalette(
      id: 'fahm',
      name: 'FahmTools',
      bg: Color(0xFF0F141D),
      card: Color(0xFF161D29),
      fg: Color(0xFFF2ECE6),
      fgSecondary: Color(0xFFD5DCE6),
      muted: Color(0xFF1D2534),
      mutedFg: Color(0xFF939DAC),
      accentBg: Color(0xFF2D2322),
      border: Color(0xFF263042),
      borderStrong: Color(0xFF39465D),
      primary: Color(0xFFF48252),
      primaryFg: Color(0xFF14110F),
      destructive: Color(0xFFEF6B73),
      warning: Color(0xFFE5A94C),
      success: Color(0xFF64C87E),
      isDark: true,
    ),
  ),
  CanonThemeDef(
    id: 'blueprint',
    name: 'Blueprint',
    light: CanonPalette(
      id: 'blueprint',
      name: 'Blueprint',
      bg: Color(0xFFF3F6FA),
      card: Color(0xFFFAFCFF),
      fg: Color(0xFF0F2035),
      fgSecondary: Color(0xFF1A3A5E),
      muted: Color(0xFFE4EBF3),
      mutedFg: Color(0xFF4E647D),
      accentBg: Color(0xFFD6E3F0),
      border: Color(0xFFC8D5E3),
      borderStrong: Color(0xFF9FB4C9),
      primary: Color(0xFF1B5288),
      primaryFg: Color(0xFFF8FBFF),
      destructive: Color(0xFFC62828),
      warning: Color(0xFFB96F08),
      success: Color(0xFF217A3C),
      isDark: false,
    ),
    dark: CanonPalette(
      id: 'blueprint',
      name: 'Blueprint',
      bg: Color(0xFF08131F),
      card: Color(0xFF0F1E30),
      fg: Color(0xFFE2ECF6),
      fgSecondary: Color(0xFFBDD2E8),
      muted: Color(0xFF14263B),
      mutedFg: Color(0xFF819DBB),
      accentBg: Color(0xFF1B334E),
      border: Color(0xFF1F3855),
      borderStrong: Color(0xFF2F5077),
      primary: Color(0xFF72B6EC),
      primaryFg: Color(0xFF071422),
      destructive: Color(0xFFEF6B73),
      warning: Color(0xFFE5A94C),
      success: Color(0xFF64C87E),
      isDark: true,
    ),
  ),
  CanonThemeDef(
    id: 'terracotta',
    name: 'Terracotta',
    light: CanonPalette(
      id: 'terracotta',
      name: 'Terracotta',
      bg: Color(0xFFFBF5EC),
      card: Color(0xFFFFFBF4),
      fg: Color(0xFF2A1811),
      fgSecondary: Color(0xFF532C1E),
      muted: Color(0xFFF0E5D7),
      mutedFg: Color(0xFF765D51),
      accentBg: Color(0xFFE9D5C1),
      border: Color(0xFFDECBB8),
      borderStrong: Color(0xFFC2A790),
      primary: Color(0xFFB34321),
      primaryFg: Color(0xFFFFFBF4),
      destructive: Color(0xFFB71C1C),
      warning: Color(0xFFB96F08),
      success: Color(0xFF217A3C),
      isDark: false,
    ),
    dark: CanonPalette(
      id: 'terracotta',
      name: 'Terracotta',
      bg: Color(0xFF160E0B),
      card: Color(0xFF211511),
      fg: Color(0xFFF4E6DC),
      fgSecondary: Color(0xFFE2C9B9),
      muted: Color(0xFF2A1B16),
      mutedFg: Color(0xFFA78A7C),
      accentBg: Color(0xFF39251E),
      border: Color(0xFF3D2820),
      borderStrong: Color(0xFF5B3D31),
      primary: Color(0xFFE88D67),
      primaryFg: Color(0xFF1D0D07),
      destructive: Color(0xFFEF6B73),
      warning: Color(0xFFE5A94C),
      success: Color(0xFF64C87E),
      isDark: true,
    ),
  ),
  CanonThemeDef(
    id: 'forest',
    name: 'Forest Paper',
    light: CanonPalette(
      id: 'forest',
      name: 'Forest Paper',
      bg: Color(0xFFFAF5E6),
      card: Color(0xFFFCF8ED),
      fg: Color(0xFF14270F),
      fgSecondary: Color(0xFF1B451E),
      muted: Color(0xFFEDE8D9),
      mutedFg: Color(0xFF576953),
      accentBg: Color(0xFFE9E2C4),
      border: Color(0xFFDDD8C2),
      borderStrong: Color(0xFFC2BC9F),
      primary: Color(0xFF1E6626),
      primaryFg: Color(0xFFFAF5E6),
      destructive: Color(0xFFCC272E),
      warning: Color(0xFFB96F08),
      success: Color(0xFF248A3D),
      isDark: false,
    ),
    dark: CanonPalette(
      id: 'forest',
      name: 'Forest Paper',
      bg: Color(0xFF091509),
      card: Color(0xFF101F10),
      fg: Color(0xFFEBE4D2),
      fgSecondary: Color(0xFFD4CCB6),
      muted: Color(0xFF182619),
      mutedFg: Color(0xFF959074),
      accentBg: Color(0xFF1E311F),
      border: Color(0xFF213321),
      borderStrong: Color(0xFF324C32),
      primary: Color(0xFFC2AD61),
      primaryFg: Color(0xFF091B0A),
      destructive: Color(0xFFE55359),
      warning: Color(0xFFDB9334),
      success: Color(0xFF5CC976),
      isDark: true,
    ),
  ),
  CanonThemeDef(
    id: 'risograph',
    name: 'Risograph',
    light: CanonPalette(
      id: 'risograph',
      name: 'Risograph',
      bg: Color(0xFFFAF2EE),
      card: Color(0xFFFEF8F5),
      fg: Color(0xFF2C1419),
      fgSecondary: Color(0xFF5C1E2A),
      muted: Color(0xFFF0E1DA),
      mutedFg: Color(0xFF7A585F),
      accentBg: Color(0xFFEBD0C5),
      border: Color(0xFFE2CBC1),
      borderStrong: Color(0xFFC8A89A),
      primary: Color(0xFFB02A46),
      primaryFg: Color(0xFFFEF8F5),
      destructive: Color(0xFFCC272E),
      warning: Color(0xFFB96F08),
      success: Color(0xFF217A3C),
      isDark: false,
    ),
    dark: CanonPalette(
      id: 'risograph',
      name: 'Risograph',
      bg: Color(0xFF190D10),
      card: Color(0xFF241317),
      fg: Color(0xFFF4E4E7),
      fgSecondary: Color(0xFFE3C3C9),
      muted: Color(0xFF2E191E),
      mutedFg: Color(0xFFA68087),
      accentBg: Color(0xFF3D2127),
      border: Color(0xFF42242A),
      borderStrong: Color(0xFF623740),
      primary: Color(0xFFEB768C),
      primaryFg: Color(0xFF210A0F),
      destructive: Color(0xFFEF6B73),
      warning: Color(0xFFE5A94C),
      success: Color(0xFF64C87E),
      isDark: true,
    ),
  ),
  CanonThemeDef(
    id: 'pixel',
    name: 'Retro LCD',
    light: CanonPalette(
      id: 'pixel',
      name: 'Retro LCD',
      bg: Color(0xFFE7F0D6),
      card: Color(0xFFF3F8E9),
      fg: Color(0xFF1A2811),
      fgSecondary: Color(0xFF2D451D),
      muted: Color(0xFFD5E3BF),
      mutedFg: Color(0xFF4F663C),
      accentBg: Color(0xFFC6D9A8),
      border: Color(0xFF8EA773),
      borderStrong: Color(0xFF3E562E),
      primary: Color(0xFF2B5F24),
      primaryFg: Color(0xFFF3F8E9),
      destructive: Color(0xFFB3261E),
      warning: Color(0xFFA86400),
      success: Color(0xFF1E7B42),
      isDark: false,
    ),
    dark: CanonPalette(
      id: 'pixel',
      name: 'Retro LCD',
      bg: Color(0xFF0D101B),
      card: Color(0xFF151A2B),
      fg: Color(0xFFEDF4FF),
      fgSecondary: Color(0xFFB8C9EA),
      muted: Color(0xFF1D243B),
      mutedFg: Color(0xFF8295BF),
      accentBg: Color(0xFF283252),
      border: Color(0xFF303E63),
      borderStrong: Color(0xFF566CA3),
      primary: Color(0xFFF5B700),
      primaryFg: Color(0xFF0D101B),
      destructive: Color(0xFFFF6B6B),
      warning: Color(0xFFFFB74D),
      success: Color(0xFF5CE08C),
      isDark: true,
    ),
  ),
  CanonThemeDef(
    id: 'slate',
    name: 'Slate Mono',
    light: CanonPalette(
      id: 'slate',
      name: 'Slate Mono',
      bg: Color(0xFFF4F4F1),
      card: Color(0xFFFAFAF8),
      fg: Color(0xFF181816),
      fgSecondary: Color(0xFF32322D),
      muted: Color(0xFFE7E7E2),
      mutedFg: Color(0xFF606058),
      accentBg: Color(0xFFDBDBD3),
      border: Color(0xFFCFCFC5),
      borderStrong: Color(0xFFA9A99D),
      primary: Color(0xFF272722),
      primaryFg: Color(0xFFFAFAF8),
      destructive: Color(0xFFCC272E),
      warning: Color(0xFFB96F08),
      success: Color(0xFF217A3C),
      isDark: false,
    ),
    dark: CanonPalette(
      id: 'slate',
      name: 'Slate Mono',
      bg: Color(0xFF121210),
      card: Color(0xFF1A1A18),
      fg: Color(0xFFECECE6),
      fgSecondary: Color(0xFFD4D4CB),
      muted: Color(0xFF22221F),
      mutedFg: Color(0xFF909085),
      accentBg: Color(0xFF2C2C28),
      border: Color(0xFF31312C),
      borderStrong: Color(0xFF494941),
      primary: Color(0xFFE0DFCF),
      primaryFg: Color(0xFF141411),
      destructive: Color(0xFFEF6B73),
      warning: Color(0xFFE5A94C),
      success: Color(0xFF64C87E),
      isDark: true,
    ),
  ),
];

class CanonFontDef {
  const CanonFontDef({
    required this.id,
    required this.name,
    this.family,
  });

  final String id;
  final String name;
  final String? family;
}

const kCanonFonts = <CanonFontDef>[
  CanonFontDef(id: 'default', name: 'Default', family: null),
  CanonFontDef(id: 'pixelify', name: 'Pixelify', family: 'PixelifySans'),
  CanonFontDef(id: 'silkscreen', name: 'Silkscreen', family: 'Silkscreen'),
  CanonFontDef(id: 'mono', name: 'Mono', family: 'monospace'),
];

String? resolveCanonFontFamily(String fontId) {
  for (final f in kCanonFonts) {
    if (f.id == fontId) return f.family;
  }
  return null;
}

CanonPalette resolveCanonPalette(String themeId, bool isDark) {
  final def = kCanonThemes.firstWhere(
    (t) => t.id == themeId,
    orElse: () => kCanonThemes.first,
  );
  return def.resolve(isDark);
}

class CanonScope extends InheritedWidget {
  const CanonScope({
    super.key,
    required this.palette,
    required this.fontId,
    required super.child,
  });

  final CanonPalette palette;
  final String fontId;

  static CanonPalette of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<CanonScope>();
    return scope?.palette ?? kCanonThemes.first.light;
  }

  @override
  bool updateShouldNotify(CanonScope oldWidget) =>
      oldWidget.palette.id != palette.id ||
      oldWidget.palette.isDark != palette.isDark ||
      oldWidget.fontId != fontId;
}

ThemeData buildMaterialTheme(CanonPalette p, [String fontId = 'default']) {
  final family = resolveCanonFontFamily(fontId) ?? p.fontFamily;
  return ThemeData(
    useMaterial3: true,
    fontFamily: family,
    brightness: p.isDark ? Brightness.dark : Brightness.light,
    scaffoldBackgroundColor: p.bg,
    colorScheme: ColorScheme(
      brightness: p.isDark ? Brightness.dark : Brightness.light,
      primary: p.primary,
      onPrimary: p.primaryFg,
      secondary: p.fgSecondary,
      onSecondary: p.bg,
      error: p.destructive,
      onError: Colors.white,
      surface: p.card,
      onSurface: p.fg,
      outline: p.borderStrong,
    ),
    dividerColor: p.border,
    appBarTheme: AppBarTheme(
      backgroundColor: p.card,
      foregroundColor: p.fg,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: Border(bottom: BorderSide(color: p.border, width: 1)),
    ),
    cardTheme: CardThemeData(
      color: p.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: p.border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.card,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: p.borderStrong),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: p.borderStrong),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: p.primary, width: 2),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: p.primary,
        foregroundColor: p.primaryFg,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.fg,
        backgroundColor: p.muted,
        side: BorderSide(color: p.borderStrong),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
      ),
    ),
  );
}
