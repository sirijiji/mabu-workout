import 'package:material_ui/material_ui.dart';

/// App-wide theme. Material 3, seeded with the deep martial red.
class MabuTheme {
  MabuTheme._();

  /// Deep martial red — the brand seed.
  static const seedRed = Color(0xFFC62828);

  static ThemeData get light => ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: seedRed,
        ),
      );
}
