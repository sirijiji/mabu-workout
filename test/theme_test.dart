import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/ui/theme.dart';
import 'package:material_ui/material_ui.dart';

double _contrast(Color a, Color b) {
  double channel(double c) =>
      c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  double luminance(Color c) =>
      0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
  final la = luminance(a);
  final lb = luminance(b);
  final lighter = math.max(la, lb);
  final darker = math.min(la, lb);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  test('the small uppercase label stays legible at 12 px', () {
    // Stat names, weekday initials and seal captions all use this style.
    // Below 12 px with 1.4 tracking the caps close up at phone distance.
    expect(MabuTheme.labelStyle.fontSize, 12);
  });

  test('dialogs, snackbars and the picker share one 4 px hairline', () {
    RoundedRectangleBorder rounded(ShapeBorder? shape) =>
        shape! as RoundedRectangleBorder;

    final dialog = rounded(MabuTheme.dark.dialogTheme.shape);
    expect(dialog.borderRadius, BorderRadius.circular(4));
    expect(dialog.side.color, MabuTheme.border);
    expect(dialog.side.width, 1);

    final snackBar = rounded(MabuTheme.dark.snackBarTheme.shape);
    expect(snackBar.borderRadius, BorderRadius.circular(4));
    expect(snackBar.side.color, MabuTheme.border);
    expect(snackBar.side.width, 1);

    final picker = rounded(MabuTheme.dark.timePickerTheme.shape);
    expect(picker.borderRadius, BorderRadius.circular(4));
    expect(picker.side.color, MabuTheme.border);
  });

  test('text actions pass AA on both the ink page and the dialog surface', () {
    final style = MabuTheme.dark.textButtonTheme.style!;
    final color = style.foregroundColor!.resolve(<WidgetState>{})!;

    expect(
      _contrast(color, MabuTheme.ink),
      greaterThanOrEqualTo(4.5),
      reason: 'Text buttons on the page must reach 4.5:1',
    );
    expect(
      _contrast(color, MabuTheme.surface),
      greaterThanOrEqualTo(4.5),
      reason: 'Cancel and Discard on the dialog surface must reach 4.5:1',
    );
  });
}
