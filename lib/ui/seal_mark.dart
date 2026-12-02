import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// The 馬步 seal: a square cinnabar frame with the two characters stacked.
///
/// The characters live in one [Text] so the mark has a single semantic-free
/// string and the bundled CJK subset stays the only font that draws them. The
/// seal is decorative, so it does not follow the system text scale; callers
/// hide it when a short window needs the room.
class SealMark extends StatelessWidget {
  const SealMark({
    super.key,
    this.size = 156,
    this.color = MabuTheme.cinnabar,
    this.characters = '馬步',
  });

  final double size;
  final Color color;
  final String characters;

  @override
  Widget build(BuildContext context) {
    final borderWidth = (size * 0.014).clamp(1.5, 3.0);
    final glyphSize = size * 0.36;
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: color, width: borderWidth),
          ),
          child: Padding(
            padding: EdgeInsets.all(size * 0.07),
            child: Center(
              // One character fits; the second is forced onto the next line,
              // so the seal reads top to bottom without a fixed two-line copy.
              child: SizedBox(
                width: glyphSize * 1.12,
                child: Text(
                  characters,
                  textScaler: TextScaler.noScaling,
                  textAlign: TextAlign.center,
                  style: MabuTheme.markStyle.copyWith(
                    fontSize: glyphSize,
                    color: color,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
