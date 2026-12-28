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
  // Default: Prussian Blueprint — distinctly fahmtools (separate from delphitools green)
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
    required super.child,
  });

  final CanonPalette palette;

  static CanonPalette of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<CanonScope>();
    return scope?.palette ?? kCanonThemes.first.light;
  }

  @override
  bool updateShouldNotify(CanonScope oldWidget) =>
      oldWidget.palette.id != palette.id || oldWidget.palette.isDark != palette.isDark;
}

ThemeData buildMaterialTheme(CanonPalette p) {
  return ThemeData(
    useMaterial3: true,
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
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: p.border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.bg,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: p.borderStrong),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: p.borderStrong),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: p.primary, width: 2),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: p.primary,
        foregroundColor: p.primaryFg,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.fg,
        backgroundColor: p.muted,
        side: BorderSide(color: p.borderStrong),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      ),
    ),
  );
}
