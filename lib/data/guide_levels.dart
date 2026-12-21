import '../content/stance_guide.dart';

/// The user's current practice level and the next hold milestone, derived
/// from their personal best. Time is only one measure of progress.
class GuideMilestone {
  const GuideMilestone({
    required this.levelNumber,
    required this.levelName,
    required this.nextLevelNumber,
    required this.nextTargetSeconds,
  });

  final int levelNumber;
  final String levelName;
  final int? nextLevelNumber;
  final int? nextTargetSeconds;
}

/// Single-hold thresholds for levels 2 through 5, in seconds.
const guideMilestoneThresholds = <int>[60, 180, 300, 900];

/// Looks up a level by its one-based number, or null when unset/invalid.
StanceLevel? stanceLevelByNumber(int? number) {
  if (number == null) return null;
  for (final level in stanceLevels) {
    if (level.number == number) return level;
  }
  return null;
}

GuideMilestone milestoneForBest(int bestSeconds) {
  if (bestSeconds < 60) {
    return _milestone(1, 2, 60);
  }
  if (bestSeconds < 180) {
    return _milestone(2, 3, 180);
  }
  if (bestSeconds < 300) {
    return _milestone(3, 4, 300);
  }
  if (bestSeconds < 900) {
    return _milestone(4, 5, 900);
  }
  return _milestone(5, null, null);
}

GuideMilestone _milestone(
  int levelNumber,
  int? nextLevelNumber,
  int? nextTargetSeconds,
) {
  final level = stanceLevels.firstWhere((l) => l.number == levelNumber);
  return GuideMilestone(
    levelNumber: levelNumber,
    levelName: level.name,
    nextLevelNumber: nextLevelNumber,
    nextTargetSeconds: nextTargetSeconds,
  );
}
