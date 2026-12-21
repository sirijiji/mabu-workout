import 'package:material_ui/material_ui.dart';

/// Lamplit Hall design system: an ink-dark training hall, warm paper text,
/// one cinnabar seal, and celadon glaze for what is earned.
///
/// Display and numerals are Source Serif 4 (it carries tabular figures, so the
/// live clock cannot shift). Interface text is Noto Sans. The 馬步 text keeps
/// its bundled Noto Serif SC subset.
class MabuTheme {
  MabuTheme._();

  // Ground and surfaces.
  static const ink = Color(0xFF171310);
  static const surface = Color(0xFF221C16);

  /// Decorative 1 px rules, chart baselines and dialog hairlines.
  static const border = Color(0xFF3A3127);

  /// Interactive boundaries (outlined buttons, off switch track, enabled
  /// picker fields). It clears WCAG 1.4.11's 3:1 threshold on both ink (3.54:1)
  /// and surface (3.24:1), where [border] is only 1.45:1 and 1.32:1.
  static const controlBorder = Color(0xFF7A6A58);
  static const navInk = Color(0xFF12100C);

  // Ink and paper.
  static const text = Color(0xFFF2EADA);
  static const muted = Color(0xFFB9AC97);

  // One warm accent, one earned glaze. actionText is the lighter cut of
  // cinnabar used for text actions: it clears AA on the dialog surface as well
  // as on the ink page (5.3:1 and 5.8:1), where raw cinnabar only reaches 4.3:1
  // on surface.
  static const cinnabar = Color(0xFFD65A3A);
  static const actionText = Color(0xFFE07052);
  static const celadon = Color(0xFF8FBF9F);
  static const danger = Color(0xFFE5654A);
  static const onDanger = ink;

  /// Expanded windows centre their content instead of stretching a phone
  /// column across the whole rail-to-edge width: tab content at this cap, and
  /// the practice column and week chart narrower still.
  static const contentMaxWidth = 840.0;
  static const columnMaxWidth = 560.0;

  /// Fallback for 馬步 text (timer prompt, reminder nudge, notification): no
  /// Latin face has CJK coverage, and Android silently substitutes a system
  /// font at a different weight. Bundling the two-glyph subset (see pubspec)
  /// keeps those strings on-brand and offline.
  static const cjkFamily = 'MabuCJK';
  static const cjkFallback = <String>[cjkFamily];

  static const serif = 'SourceSerif4';
  static const sans = 'NotoSans';

  // The type scale, kept in one place. Screens reference these styles instead
  // of hand-picking a fontSize per surface.
  static const displayStyle = TextStyle(
    fontFamily: serif,
    fontSize: 96,
    fontWeight: FontWeight.w700,
    height: 1,
    color: text,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const displayMediumStyle = TextStyle(
    fontFamily: serif,
    fontSize: 76,
    fontWeight: FontWeight.w600,
    height: 1,
    color: text,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const headlineStyle = TextStyle(
    fontFamily: serif,
    fontSize: 30,
    fontWeight: FontWeight.w600,
    height: 1.1,
    color: text,
  );

  /// Stat values in the ledger band.
  static const titleStyle = TextStyle(
    fontFamily: serif,
    fontSize: 26,
    fontWeight: FontWeight.w600,
    height: 1.1,
    color: cinnabar,
  );

  static const bodyLargeStyle = TextStyle(
    fontFamily: sans,
    fontSize: 16,
    height: 1.5,
    color: text,
  );

  static const bodyMediumStyle = TextStyle(
    fontFamily: sans,
    fontSize: 14,
    height: 1.5,
    color: muted,
  );

  /// Small uppercase labels: stat names, weekday initials, seal captions.
  static const labelStyle = TextStyle(
    fontFamily: sans,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 1.4,
    color: muted,
  );

  static const actionStyle = TextStyle(
    fontFamily: sans,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.6,
    color: ink,
  );

  static const wordmarkStyle = TextStyle(
    fontFamily: serif,
    fontSize: 22,
    letterSpacing: 2.4,
    color: text,
  );

  /// Day-group heading in History (`Today, 49s total`).
  static const dayHeadingStyle = TextStyle(
    fontFamily: serif,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.3,
    color: text,
  );

  /// A single hold duration in the History ledger.
  static const holdRowStyle = TextStyle(
    fontFamily: serif,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: text,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// The reminder time value in Settings.
  static const timeValueStyle = TextStyle(
    fontFamily: serif,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: text,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static ThemeData get dark {
    final base = ThemeData.dark().textTheme.apply(
      fontFamily: sans,
      bodyColor: text,
      displayColor: text,
    );
    final textTheme = base.copyWith(
      displayLarge: displayStyle,
      displayMedium: displayMediumStyle,
      headlineSmall: const TextStyle(
        fontFamily: serif,
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: text,
      ),
      titleLarge: const TextStyle(
        fontFamily: serif,
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: text,
      ),
      titleMedium: const TextStyle(
        fontFamily: serif,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: text,
      ),
      titleSmall: const TextStyle(
        fontFamily: sans,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: text,
      ),
      bodyLarge: bodyLargeStyle,
      bodyMedium: bodyMediumStyle,
      bodySmall: const TextStyle(
        fontFamily: sans,
        fontSize: 12,
        height: 1.5,
        color: muted,
      ),
      labelLarge: const TextStyle(
        fontFamily: sans,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.0,
        color: text,
      ),
      labelMedium: const TextStyle(
        fontFamily: sans,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.4,
        color: muted,
      ),
      labelSmall: labelStyle,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: ink,
      fontFamily: sans,
      splashFactory: InkRipple.splashFactory,
      colorScheme: const ColorScheme.dark(
        primary: cinnabar,
        onPrimary: ink,
        secondary: celadon,
        onSecondary: ink,
        surface: ink,
        onSurface: text,
        onSurfaceVariant: muted,
        outline: border,
        outlineVariant: border,
        error: danger,
        onError: onDanger,
        surfaceContainerHighest: surface,
      ),
      textTheme: textTheme,
      iconTheme: const IconThemeData(color: muted),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: const BorderSide(color: border),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: ink,
        foregroundColor: text,
        elevation: 0,
      ),
      listTileTheme: ListTileThemeData(
        textColor: text,
        iconColor: muted,
        subtitleTextStyle: bodyMediumStyle,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: navInk,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        // No pill: the selected icon and label carry the state on their own.
        indicatorColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: sans,
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: selected ? text : muted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(color: selected ? cinnabar : muted, size: 24);
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: navInk,
        elevation: 0,
        indicatorColor: Colors.transparent,
        selectedIconTheme: const IconThemeData(color: cinnabar, size: 24),
        unselectedIconTheme: const IconThemeData(color: muted, size: 24),
        selectedLabelTextStyle: const TextStyle(
          fontFamily: sans,
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: text,
        ),
        unselectedLabelTextStyle: const TextStyle(
          fontFamily: sans,
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: muted,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: cinnabar,
          foregroundColor: ink,
          disabledBackgroundColor: surface,
          disabledForegroundColor: muted,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(
            fontFamily: sans,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.8,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: text,
          side: const BorderSide(color: controlBorder),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(
            fontFamily: sans,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.8,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: actionText,
          textStyle: const TextStyle(
            fontFamily: sans,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.4,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: muted),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return muted.withValues(alpha: 0.5);
          }
          return states.contains(WidgetState.selected) ? ink : muted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return surface;
          return states.contains(WidgetState.selected) ? cinnabar : surface;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? cinnabar
              : states.contains(WidgetState.disabled)
              ? border
              : controlBorder,
        ),
      ),
      // The picker is part of the printed page, not a Material sheet: a 4 px
      // ruled dialog, ink fields, serif tabular figures, and paper (never
      // cinnabar fill) for the selected value. Input mode is the default in
      // Settings; the dial toggle remains fully themed as a quiet fallback.
      timePickerTheme: TimePickerThemeData(
        backgroundColor: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: const BorderSide(color: border),
        ),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
        helpTextStyle: const TextStyle(
          fontFamily: serif,
          fontSize: 22,
          fontWeight: FontWeight.w600,
          height: 1.1,
          color: text,
        ),
        hourMinuteColor: ink,
        hourMinuteTextColor: text,
        hourMinuteTextStyle: const TextStyle(
          fontFamily: serif,
          fontSize: 40,
          fontWeight: FontWeight.w600,
          height: 1.1,
          color: text,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
        hourMinuteShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: controlBorder),
        ),
        inputDecorationTheme: InputDecorationThemeData(
          filled: true,
          fillColor: ink,
          contentPadding: EdgeInsets.zero,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: controlBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: actionText, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: danger),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: danger, width: 2),
          ),
        ),
        dialBackgroundColor: ink,
        dialHandColor: text,
        dialTextColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected) ? ink : text,
        ),
        dialTextStyle: bodyLargeStyle.copyWith(fontWeight: FontWeight.w500),
        entryModeIconColor: muted,
        cancelButtonStyle: TextButton.styleFrom(
          foregroundColor: actionText,
          textStyle: const TextStyle(
            fontFamily: sans,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.4,
          ),
        ),
        confirmButtonStyle: TextButton.styleFrom(
          foregroundColor: actionText,
          textStyle: const TextStyle(
            fontFamily: sans,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.4,
          ),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: cinnabar,
        circularTrackColor: surface,
        linearTrackColor: surface,
      ),
      // Flat at rest: no elevation on dialogs or snackbars.
      dialogTheme: const DialogThemeData(
        backgroundColor: surface,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(4)),
          side: BorderSide(color: border),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: border,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: const BorderSide(color: border),
        ),
        contentTextStyle: bodyMediumStyle.copyWith(color: text),
      ),
      bannerTheme: MaterialBannerThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        dividerColor: border,
        elevation: 0,
        contentTextStyle: bodyMediumStyle.copyWith(color: text),
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        leadingPadding: const EdgeInsets.only(right: 12),
      ),
    );
  }
}
