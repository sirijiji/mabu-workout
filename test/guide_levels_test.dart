import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/content/stance_guide.dart';
import 'package:mabu_workout/data/guide_levels.dart';

void main() {
  test('milestones advance at the exact best-hold thresholds', () {
    final cases = <int, ({int level, String name, int? next, int? target})>{
      0: (level: 1, name: 'Learn the shape', next: 2, target: 60),
      59: (level: 1, name: 'Learn the shape', next: 2, target: 60),
      60: (level: 2, name: 'First minute', next: 3, target: 180),
      179: (level: 2, name: 'First minute', next: 3, target: 180),
      180: (level: 3, name: 'Steady three', next: 4, target: 300),
      299: (level: 3, name: 'Steady three', next: 4, target: 300),
      300: (level: 4, name: 'Traditional five', next: 5, target: 900),
      899: (level: 4, name: 'Traditional five', next: 5, target: 900),
      900: (level: 5, name: 'Deep practice', next: null, target: null),
      3600: (level: 5, name: 'Deep practice', next: null, target: null),
    };

    for (final entry in cases.entries) {
      final milestone = milestoneForBest(entry.key);
      expect(milestone.levelNumber, entry.value.level, reason: '${entry.key}s');
      expect(milestone.levelName, entry.value.name, reason: '${entry.key}s');
      expect(
        milestone.nextLevelNumber,
        entry.value.next,
        reason: '${entry.key}s',
      );
      expect(
        milestone.nextTargetSeconds,
        entry.value.target,
        reason: '${entry.key}s',
      );
    }
  });

  test('the guide carries five levels, twelve FAQs and core notes', () {
    expect(stanceLevels.map((l) => l.number), [1, 2, 3, 4, 5]);
    expect(stanceFaq, hasLength(12));
    expect(stanceSetupSteps, hasLength(5));
    expect(guideSources, isNotEmpty);
    expect(stanceIntro, isNotEmpty);
    expect(levelsIntro, isNotEmpty);
    expect(lineageNote, isNotEmpty);
    expect(longEnduranceNote, isNotEmpty);
    expect(safetyNote, isNotEmpty);
  });
}
