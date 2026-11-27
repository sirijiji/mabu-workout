import 'package:material_ui/material_ui.dart';

/// Night Dojo design system: dark slate surfaces, ember accent, condensed
/// athletic numerals (Barlow Condensed + Barlow).
class MabuTheme {
  MabuTheme._();

  static const bg = Color(0xFF0F172A);
  static const surface = Color(0xFF1F2937);
  static const border = Color(0xFF374151);
  static const primary = Color(0xFFF97316);
  static const onPrimary = Color(0xFF0F172A);
  static const success = Color(0xFF22C55E);
  static const text = Color(0xFFF8FAFC);
  static const muted = Color(0xFFCBD5E1);

  /// Fallback for 馬步: neither Barlow family has CJK coverage, and Android
  /// silently substitutes a system font at a different weight. Bundling the
  /// two-glyph subset (see pubspec) keeps the mark on-brand and offline.
  static const cjkFamily = 'MabuCJK';
  static const cjkFallback = <String>[cjkFamily];

  /// Style for the 馬步 mark: condensed display type for the numerals, the
  /// bundled CJK subset for the hanzi.
  static const markStyle = TextStyle(
    fontFamily: 'BarlowCondensed',
    fontFamilyFallback: cjkFallback,
    fontWeight: FontWeight.w700,
    color: primary,
  );

  static ThemeData get dark {
    final base = ThemeData.dark().textTheme.apply(fontFamily: 'Barlow');
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      fontFamily: 'Barlow',
      colorScheme: const ColorScheme.dark(
        primary: primary,
        onPrimary: onPrimary,
        secondary: success,
        onSecondary: bg,
        surface: bg,
        onSurface: text,
        onSurfaceVariant: muted,
        outline: border,
        outlineVariant: border,
        error: Color(0xFFEF4444),
        onError: Colors.white,
        surfaceContainerHighest: surface,
      ),
      textTheme: base.copyWith(
        displayLarge: base.displayLarge?.copyWith(
          fontFamily: 'BarlowCondensed',
          fontWeight: FontWeight.w700,
        ),
        displayMedium: base.displayMedium?.copyWith(
          fontFamily: 'BarlowCondensed',
          fontWeight: FontWeight.w700,
        ),
        headlineSmall: base.headlineSmall?.copyWith(
          fontFamily: 'BarlowCondensed',
          fontWeight: FontWeight.w600,
        ),
        titleLarge: base.titleLarge?.copyWith(
          fontFamily: 'BarlowCondensed',
          fontWeight: FontWeight.w600,
        ),
        titleSmall: base.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: border),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: bg,
        foregroundColor: text,
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF111C30),
        indicatorColor: primary.withValues(alpha: 0.18),
        labelTextStyle: const WidgetStatePropertyAll(
          TextStyle(
            fontFamily: 'Barlow',
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? primary : muted,
            size: 24,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: 'Barlow',
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
        ),
      ),
      dialogTheme: const DialogThemeData(backgroundColor: surface),
      dividerTheme: const DividerThemeData(color: border, thickness: 1),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: surface,
        contentTextStyle: TextStyle(color: text),
      ),
    );
  }
}
