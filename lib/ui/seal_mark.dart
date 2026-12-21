import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// The seal: a square cinnabar frame carrying the generated horse-stance
/// silhouette. It replaces the former hanzi mark while keeping the seal shape
/// and one-colour stamp treatment.
///
/// The silhouette is decorative, so it does not follow the system text scale
/// and is excluded from semantics. Callers pass a muted colour for quiet empty
/// states; the hero and splash marks use cinnabar.
class SealMark extends StatelessWidget {
  const SealMark({super.key, this.size = 156, this.color = MabuTheme.cinnabar});

  final double size;
  final Color color;

  static const asset = 'assets/images/mabu-stance.png';

  @override
  Widget build(BuildContext context) {
    final borderWidth = (size * 0.014).clamp(1.5, 3.0);
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: color, width: borderWidth),
          ),
          child: Padding(
            // The asset already carries about 10 percent margin around the
            // figure; 5 percent here keeps the silhouette at roughly 82 percent
            // of the seal, matching the launcher icon's proportion.
            padding: EdgeInsets.all(size * 0.05),
            child: Image.asset(
              asset,
              fit: BoxFit.contain,
              color: color,
              filterQuality: FilterQuality.medium,
            ),
          ),
        ),
      ),
    );
  }
}
