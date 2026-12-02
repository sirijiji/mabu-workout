import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/ui/theme.dart';

void main() {
  test('the small uppercase label stays legible at 12 px', () {
    // Stat names, weekday initials and seal captions all use this style.
    // Below 12 px with 1.4 tracking the caps close up at phone distance.
    expect(MabuTheme.labelStyle.fontSize, 12);
  });
}
