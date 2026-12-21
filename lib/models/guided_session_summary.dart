import '../content/stance_guide.dart';
import 'session.dart';

/// The saved sets from one guided session. Every set is a normal [Session],
/// so the history and stats need no schema change.
class GuidedSessionSummary {
  const GuidedSessionSummary({required this.level, required this.sets});

  final StanceLevel level;
  final List<Session> sets;

  int get completedSets => sets.length;

  int get totalSeconds => sets.fold(0, (sum, set) => sum + set.seconds);

  int get bestSetSeconds =>
      sets.fold(0, (best, set) => set.seconds > best ? set.seconds : best);

  bool get completedAllSets => completedSets >= level.sessionSets;
}
