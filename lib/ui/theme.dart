import 'package:material_ui/material_ui.dart';

/// Night Dojo design system: dark slate surfaces, ember accent, condensed
/// athletic numerals (Barlow Condensed + Barlow).
class MabuTheme {
  MabuTheme._();

  static const bg = Color(0xFF0F172A);
  static const surface = Color(0xFF1F2937);
  static const border = Color(0xFF374151);
  static const primary = Color(0xFFF97316);
  static const emberDeep = Color(0xFFEA580C);
  static const onPrimary = Color(0xFF0F172A);
  static const success = Color(0xFF22C55E);
  static const danger = Color(0xFFEF4444);
  static const onDanger = Color(0xFFFFFFFF);
  static const text = Color(0xFFF8FAFC);
  static const muted = Color(0xFFCBD5E1);
  static const navInk = Color(0xFF111C30);

  /// Expanded windows centre their content instead of stretching a phone
  /// column across the whole rail-to-edge width: tab content at this cap, and
  /// the practice column and week chart narrower still.
  static const contentMaxWidth = 840.0;
  static const columnMaxWidth = 560.0;

  /// Fallback for 馬步: neither Barlow family has CJK coverage, and Android
  /// silently substitutes a system font at a different weight. Bundling the
  /// two-glyph subset (see pubspec) keeps the mark on-brand and offline.
  static const cjkFamily = 'MabuCJK';
  static const cjkFallback = <String>[cjkFamily];

  // The DESIGN.md type scale, kept in one place. Screens reference these
  // styles instead of hand-picking a fontSize per surface. Material roles
  // (dialog titles, list body) keep their own sizes in [dark].
  static const displayStyle = TextStyle(
    fontFamily: 'BarlowCondensed',
    fontSize: 96,
    fontWeight: FontWeight.w700,
    height: 1,
    color: text,
  );

  static const displayMediumStyle = TextStyle(
    fontFamily: 'BarlowCondensed',
    fontSize: 76,
    fontWeight: FontWeight.w700,
    height: 1,
    color: text,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const headlineStyle = TextStyle(
    fontFamily: 'BarlowCondensed',
    fontSize: 28,
    fontWeight: FontWeight.w600,
    color: text,
  );

  static const titleStyle = TextStyle(
    fontFamily: 'BarlowCondensed',
    fontSize: 26,
    fontWeight: FontWeight.w600,
    color: primary,
  );

  static const actionStyle = TextStyle(
    fontFamily: 'Barlow',
    fontSize: 20,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.2,
  );

  static const wordmarkStyle = TextStyle(
    fontFamily: 'Barlow',
    fontSize: 24,
    letterSpacing: 1.2,
    color: text,
  );

  /// Style for the 馬步 mark: condensed display type for the numerals, the
  /// bundled CJK subset for the hanzi.
  static const markStyle = TextStyle(
    fontFamily: 'BarlowCondensed',
    fontFamilyFallback: cjkFallback,
    fontSize: 72,
    fontWeight: FontWeight.w700,
    color: primary,
  );

  static const markSplashStyle = TextStyle(
    fontFamily: 'BarlowCondensed',
    fontFamilyFallback: cjkFallback,
    fontSize: 96,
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
        error: danger,
        onError: onDanger,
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
        backgroundColor: navInk,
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
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: navInk,
        indicatorColor: primary.withValues(alpha: 0.18),
        selectedIconTheme: const IconThemeData(color: primary, size: 24),
        unselectedIconTheme: const IconThemeData(color: muted, size: 24),
        selectedLabelTextStyle: const TextStyle(
          fontFamily: 'Barlow',
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: text,
        ),
        unselectedLabelTextStyle: const TextStyle(
          fontFamily: 'Barlow',
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: muted,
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
      // Flat at rest: DESIGN.md's Light Is Earned Rule. Material defaults to
      // elevation 6 here, which would put shadows on both surfaces.
      dialogTheme: const DialogThemeData(
        backgroundColor: surface,
        elevation: 0,
        shadowColor: Colors.transparent,
      ),
      dividerTheme: const DividerThemeData(color: border, thickness: 1),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: surface,
        elevation: 0,
        contentTextStyle: TextStyle(color: text),
      ),
    );
  }
}
