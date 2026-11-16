import 'package:material_ui/material_ui.dart';

/// App-wide theme. Material 3, seeded with the deep martial red.
class MabuTheme {
  MabuTheme._();

  static ThemeData get light => ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFC62828),
        ),
      );
}
