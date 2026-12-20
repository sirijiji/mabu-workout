import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// A compact 24 px horse-stance glyph for navigation.
///
/// The detailed stance silhouette used on the timer would blur at this size,
/// so this is a simple one-colour pictogram: head, upright torso, fists at the
/// waist and wide bent legs. It inherits [IconTheme], so NavigationBar and
/// NavigationRail tint and size it like any other destination icon.
class StanceIcon extends StatelessWidget {
  const StanceIcon({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final size = theme.size ?? 24.0;
    final color = theme.color ?? MabuTheme.muted;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _StanceGlyphPainter(color)),
    );
  }
}

class _StanceGlyphPainter extends CustomPainter {
  const _StanceGlyphPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 24.0;
    canvas.save();
    canvas.scale(scale);

    final fill = Paint()
      ..color = color
      ..isAntiAlias = true;
    Paint stroke(double width, {StrokeCap cap = StrokeCap.round}) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = cap
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    // Head.
    canvas.drawCircle(const Offset(12, 3.8), 1.9, fill);

    // Upright torso.
    canvas.drawLine(const Offset(12, 9.1), const Offset(12, 11.2), stroke(5.2));

    // Arms: elbows out, fists held at the waist.
    final arm = stroke(2.2);
    canvas.drawPath(
      Path()
        ..moveTo(9.7, 8.4)
        ..lineTo(6.1, 10.2)
        ..lineTo(8.2, 12.1),
      arm,
    );
    canvas.drawPath(
      Path()
        ..moveTo(14.3, 8.4)
        ..lineTo(17.9, 10.2)
        ..lineTo(15.8, 12.1),
      arm,
    );

    // Wide thighs, bent knees; feet turn outward.
    final leg = stroke(3.0);
    canvas.drawPath(
      Path()
        ..moveTo(10.3, 12.4)
        ..lineTo(5.5, 14.6)
        ..lineTo(4.6, 19.2),
      leg,
    );
    canvas.drawPath(
      Path()
        ..moveTo(13.7, 12.4)
        ..lineTo(18.5, 14.6)
        ..lineTo(19.4, 19.2),
      leg,
    );

    final foot = stroke(2.2);
    canvas.drawLine(const Offset(4.6, 19.5), const Offset(2.7, 20.0), foot);
    canvas.drawLine(const Offset(19.4, 19.5), const Offset(21.3, 20.0), foot);

    canvas.restore();
  }

  @override
  bool shouldRepaint(_StanceGlyphPainter oldDelegate) =>
      oldDelegate.color != color;
}
