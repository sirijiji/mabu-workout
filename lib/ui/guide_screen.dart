import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../content/stance_guide.dart';
import '../data/guide_levels.dart';
import '../data/session_repository.dart';
import '../data/stats.dart';
import '../services/training_mode_controller.dart';
import 'theme.dart';

/// Offline guide: how to set up the horse stance, FAQ, safety notes, and a
/// practical five-level ladder with a milestone line from the personal best.
class GuideScreen extends StatefulWidget {
  const GuideScreen({super.key, required this.repo, this.trainingMode});

  final SessionRepository repo;

  /// Lets a level be followed from the Guide as well as from Train.
  final TrainingModeController? trainingMode;

  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends State<GuideScreen> {
  int? _best;
  late final TrainingModeController _trainingMode;
  late final bool _ownsTrainingMode;

  @override
  void initState() {
    super.initState();
    _ownsTrainingMode = widget.trainingMode == null;
    _trainingMode = widget.trainingMode ?? TrainingModeController();
    _trainingMode.addListener(_onModeChanged);
    widget.repo.addListener(_loadBest);
    _loadBest();
  }

  @override
  void dispose() {
    _trainingMode.removeListener(_onModeChanged);
    if (_ownsTrainingMode) _trainingMode.dispose();
    widget.repo.removeListener(_loadBest);
    super.dispose();
  }

  void _onModeChanged() {
    if (mounted) setState(() {});
  }

  void _followLevel(int number) {
    unawaited(_trainingMode.setGuidedLevel(number));
  }

  Future<void> _loadBest() async {
    final best = await widget.repo.bestSeconds();
    if (!mounted) return;
    setState(() => _best = best);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: MabuTheme.columnMaxWidth),
          child: DefaultTabController(
            length: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: const Text(
                          'Guide',
                          style: MabuTheme.headlineStyle,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        width: 28,
                        height: 2,
                        color: MabuTheme.cinnabar,
                      ),
                    ],
                  ),
                ),
                const TabBar(
                  indicatorColor: MabuTheme.cinnabar,
                  indicatorWeight: 2,
                  labelColor: MabuTheme.text,
                  unselectedLabelColor: MabuTheme.muted,
                  dividerColor: MabuTheme.border,
                  labelStyle: TextStyle(
                    fontFamily: MabuTheme.sans,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.0,
                  ),
                  unselectedLabelStyle: TextStyle(
                    fontFamily: MabuTheme.sans,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 1.0,
                  ),
                  tabs: [
                    Tab(height: 52, text: 'Stance'),
                    Tab(height: 52, text: 'Levels'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      const _StanceTab(),
                      _LevelsTab(
                        best: _best,
                        selectedLevelNumber: _trainingMode.isGuided
                            ? _trainingMode.guidedLevel
                            : null,
                        onFollow: _followLevel,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StanceTab extends StatelessWidget {
  const _StanceTab();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 4),
            child: Text(
              stanceIntro,
              style: MabuTheme.bodyLargeStyle.copyWith(color: MabuTheme.text),
            ),
          ),
          const _GuideFigure(
            asset: alignmentFigureAsset,
            aspectRatio: 1024 / 768,
            semanticLabel: alignmentFigureLabel,
            caption: alignmentCaption,
            legend: alignmentLegend,
          ),
          const _SectionHeading('Set up'),
          for (var i = 0; i < stanceSetupSteps.length; i++)
            _SetupStepRow(index: i, step: stanceSetupSteps[i]),
          const _GuideFigure(
            asset: kneeFigureAsset,
            aspectRatio: 2,
            semanticLabel: kneeFigureLabel,
            caption: kneeCaption,
          ),
          const _SectionHeading('Safety'),
          const _NoteBlock(stanceNote: safetyNote),
          const _SectionHeading('FAQ'),
          for (var i = 0; i < stanceFaq.length; i++)
            _FaqRow(index: i, item: stanceFaq[i]),
          const _SectionHeading('Where this comes from'),
          const _SourceList(),
        ],
      ),
    );
  }
}

class _LevelsTab extends StatelessWidget {
  const _LevelsTab({
    required this.best,
    required this.selectedLevelNumber,
    required this.onFollow,
  });

  final int? best;
  final int? selectedLevelNumber;
  final ValueChanged<int> onFollow;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(top: 20, bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (best == null)
            const _MilestoneSkeleton()
          else
            _MilestoneBand(
              best: best!,
              selectedLevel: stanceLevelByNumber(selectedLevelNumber),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 4),
            child: Text(
              levelsIntro,
              style: MabuTheme.bodyMediumStyle.copyWith(color: MabuTheme.text),
            ),
          ),
          const _GuideFigure(
            asset: levelsFigureAsset,
            aspectRatio: 1024 / 640,
            semanticLabel: levelsFigureLabel,
            caption: levelsCaption,
            legend: levelsLegend,
          ),
          for (final level in stanceLevels)
            _LevelBlock(
              level: level,
              selected: level.number == selectedLevelNumber,
              onFollow: () => onFollow(level.number),
            ),
          const _SectionHeading('Lineage'),
          const _NoteBlock(stanceNote: lineageNote),
          const _SectionHeading('Long endurance'),
          const _NoteBlock(stanceNote: longEnduranceNote),
          const _SectionHeading('Safety'),
          const _NoteBlock(stanceNote: safetyNote),
        ],
      ),
    );
  }
}

class _GuideFigure extends StatelessWidget {
  const _GuideFigure({
    required this.asset,
    required this.aspectRatio,
    required this.semanticLabel,
    required this.caption,
    this.legend,
  });

  final String asset;
  final double aspectRatio;
  final String semanticLabel;
  final String caption;
  final String? legend;

  Future<void> _openZoom(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (ctx) {
        final size = MediaQuery.sizeOf(ctx);
        return Dialog(
          backgroundColor: MabuTheme.ink,
          insetPadding: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4),
            side: const BorderSide(color: MabuTheme.border),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 720,
              maxHeight: size.height * 0.85,
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: const Text(
                              'Enlarged diagram',
                              style: TextStyle(
                                fontFamily: MabuTheme.serif,
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                color: MabuTheme.text,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Close',
                          onPressed: () => Navigator.of(ctx).pop(),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    Flexible(
                      child: InteractiveViewer(
                        minScale: 1,
                        maxScale: 4,
                        child: Center(
                          child: AspectRatio(
                            aspectRatio: aspectRatio,
                            child: Image.asset(
                              asset,
                              fit: BoxFit.contain,
                              semanticLabel: semanticLabel,
                              filterQuality: FilterQuality.medium,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Pinch to zoom. Tap Close to return.',
                      textAlign: TextAlign.center,
                      style: MabuTheme.bodyMediumStyle.copyWith(
                        color: MabuTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            button: true,
            label: semanticLabel,
            onTap: () => _openZoom(context),
            child: ExcludeSemantics(
              child: Container(
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: MabuTheme.border),
                    bottom: BorderSide(color: MabuTheme.border),
                  ),
                ),
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Stack(
                  children: [
                    AspectRatio(
                      aspectRatio: aspectRatio,
                      child: Image.asset(
                        asset,
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                        filterQuality: FilterQuality.medium,
                      ),
                    ),
                    Positioned.fill(
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          onTap: () => _openZoom(context),
                          splashColor: MabuTheme.cinnabar.withValues(
                            alpha: 0.2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (legend != null) ...[
            const SizedBox(height: 10),
            Text(
              legend!,
              style: MabuTheme.bodyMediumStyle.copyWith(color: MabuTheme.text),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            caption,
            style: MabuTheme.bodyMediumStyle.copyWith(color: MabuTheme.muted),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              text,
              style: const TextStyle(
                fontFamily: MabuTheme.serif,
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: MabuTheme.text,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(width: 20, height: 2, color: MabuTheme.cinnabar),
        ],
      ),
    );
  }
}

class _NoteBlock extends StatelessWidget {
  const _NoteBlock({required this.stanceNote});

  final String stanceNote;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      padding: const EdgeInsets.fromLTRB(14, 2, 0, 2),
      decoration: const BoxDecoration(
        border: Border(left: BorderSide(color: MabuTheme.cinnabar, width: 2)),
      ),
      child: Text(
        stanceNote,
        style: MabuTheme.bodyMediumStyle.copyWith(color: MabuTheme.text),
      ),
    );
  }
}

class _SetupStepRow extends StatelessWidget {
  const _SetupStepRow({required this.index, required this.step});

  final int index;
  final GuideStep step;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '${index + 1}',
              style: const TextStyle(
                fontFamily: MabuTheme.serif,
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: MabuTheme.cinnabar,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step.title,
                  style: MabuTheme.bodyLargeStyle.copyWith(
                    color: MabuTheme.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  step.body,
                  style: MabuTheme.bodyMediumStyle.copyWith(
                    color: MabuTheme.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FaqRow extends StatefulWidget {
  const _FaqRow({required this.index, required this.item});

  final int index;
  final GuideFaqItem item;

  @override
  State<_FaqRow> createState() => _FaqRowState();
}

class _FaqRowState extends State<_FaqRow> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      key: Key('guide-faq-${widget.index}'),
      container: true,
      expanded: _expanded,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: MabuTheme.border)),
        ),
        child: ExpansionTile(
          onExpansionChanged: (value) => setState(() => _expanded = value),
          tilePadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(24, 0, 24, 18),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          shape: const Border(),
          collapsedShape: const Border(),
          backgroundColor: Colors.transparent,
          collapsedBackgroundColor: Colors.transparent,
          iconColor: MabuTheme.cinnabar,
          collapsedIconColor: MabuTheme.muted,
          title: Text(
            widget.item.question,
            style: MabuTheme.bodyLargeStyle.copyWith(
              color: MabuTheme.text,
              fontWeight: FontWeight.w500,
            ),
          ),
          children: [
            Text(
              widget.item.answer,
              style: MabuTheme.bodyMediumStyle.copyWith(color: MabuTheme.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceList extends StatelessWidget {
  const _SourceList();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final source in guideSources)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 3,
                    height: 3,
                    margin: const EdgeInsets.only(top: 8, right: 10),
                    color: MabuTheme.muted,
                  ),
                  Expanded(
                    child: Text(
                      source,
                      style: MabuTheme.bodyMediumStyle.copyWith(
                        color: MabuTheme.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 4),
          Text(
            'Full source links are kept in docs/mabu-stance-guide.md.',
            style: MabuTheme.bodyMediumStyle.copyWith(color: MabuTheme.muted),
          ),
        ],
      ),
    );
  }
}

class _MilestoneBand extends StatelessWidget {
  const _MilestoneBand({required this.best, required this.selectedLevel});

  final int best;
  final StanceLevel? selectedLevel;

  @override
  Widget build(BuildContext context) {
    final milestone = milestoneForBest(best);
    final nextLabel = milestone.nextTargetSeconds == null
        ? 'Top level'
        : formatDuration(milestone.nextTargetSeconds!);
    final nextColor = milestone.nextTargetSeconds == null
        ? MabuTheme.celadon
        : MabuTheme.cinnabar;
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.0;
    final bestStat = _MilestoneStat(
      label: 'Your best',
      value: formatDuration(best),
      spokenValue: formatSpokenDuration(best),
      valueKey: const Key('guide-best'),
    );
    final nextStat = _MilestoneStat(
      label: 'Next milestone',
      value: nextLabel,
      spokenValue: milestone.nextTargetSeconds == null
          ? nextLabel
          : formatSpokenDuration(milestone.nextTargetSeconds!),
      valueColor: nextColor,
      valueKey: const Key('guide-next'),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: MabuTheme.border),
                bottom: BorderSide(color: MabuTheme.border),
              ),
            ),
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: largeText
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      bestStat,
                      const SizedBox(height: 10),
                      Container(height: 1, color: MabuTheme.border),
                      const SizedBox(height: 10),
                      nextStat,
                    ],
                  )
                : IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: bestStat),
                        Container(width: 1, color: MabuTheme.border),
                        Expanded(child: nextStat),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: 10),
          Text(
            'Best-hold milestone: Level ${milestone.levelNumber}, '
            '${milestone.levelName}',
            key: const Key('guide-current-level'),
            style: MabuTheme.bodyMediumStyle.copyWith(color: MabuTheme.muted),
          ),
          const SizedBox(height: 4),
          Text(
            selectedLevel == null
                ? 'Following: Free hold'
                : 'Following: Level ${selectedLevel!.number}, '
                      '${selectedLevel!.name}',
            key: const Key('guide-following-level'),
            style: MabuTheme.bodyMediumStyle.copyWith(
              color: selectedLevel == null ? MabuTheme.muted : MabuTheme.text,
              fontWeight: selectedLevel == null
                  ? FontWeight.w400
                  : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _MilestoneStat extends StatelessWidget {
  const _MilestoneStat({
    required this.label,
    required this.value,
    required this.valueKey,
    this.spokenValue,
    this.valueColor,
  });

  final String label;
  final String value;
  final String? spokenValue;
  final Key valueKey;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: '$label, ${spokenValue ?? value}',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              key: valueKey,
              style: MabuTheme.titleStyle.copyWith(
                color: valueColor ?? MabuTheme.cinnabar,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: MabuTheme.bodyMediumStyle.copyWith(color: MabuTheme.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _MilestoneSkeleton extends StatelessWidget {
  const _MilestoneSkeleton();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Semantics(
        key: const Key('guide-loading'),
        container: true,
        label: 'Loading your best hold',
        child: ExcludeSemantics(
          child: Container(
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: MabuTheme.border),
                bottom: BorderSide(color: MabuTheme.border),
              ),
            ),
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      SizedBox(
                        width: 48,
                        height: 24,
                        child: ColoredBox(color: MabuTheme.surface),
                      ),
                      SizedBox(height: 8),
                      SizedBox(
                        width: 72,
                        height: 14,
                        child: ColoredBox(color: MabuTheme.surface),
                      ),
                    ],
                  ),
                ),
                Container(width: 1, height: 46, color: MabuTheme.border),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        SizedBox(
                          width: 48,
                          height: 24,
                          child: ColoredBox(color: MabuTheme.surface),
                        ),
                        SizedBox(height: 8),
                        SizedBox(
                          width: 96,
                          height: 14,
                          child: ColoredBox(color: MabuTheme.surface),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LevelBlock extends StatelessWidget {
  const _LevelBlock({
    required this.level,
    required this.selected,
    required this.onFollow,
  });

  final StanceLevel level;
  final bool selected;
  final VoidCallback onFollow;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: Key('guide-level-${level.number}'),
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: MabuTheme.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Level ${level.number}',
            style: MabuTheme.bodyMediumStyle.copyWith(
              color: MabuTheme.actionText,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Semantics(
            header: true,
            child: Text(
              level.name,
              style: const TextStyle(
                fontFamily: MabuTheme.serif,
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: MabuTheme.text,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            level.target,
            style: MabuTheme.bodyLargeStyle.copyWith(
              color: MabuTheme.text,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            level.focus,
            style: MabuTheme.bodyMediumStyle.copyWith(color: MabuTheme.muted),
          ),
          const SizedBox(height: 10),
          Text(
            'Typical pace: ${level.horizon}',
            style: MabuTheme.bodyMediumStyle.copyWith(color: MabuTheme.muted),
          ),
          const SizedBox(height: 4),
          Text(
            'Why this level: ${level.basis}',
            style: MabuTheme.bodyMediumStyle.copyWith(color: MabuTheme.muted),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              container: true,
              button: true,
              selected: selected,
              enabled: !selected,
              label: selected
                  ? 'Following Level ${level.number}, ${level.name}'
                  : 'Follow Level ${level.number}, ${level.name}',
              onTap: selected ? null : onFollow,
              child: ExcludeSemantics(
                child: TextButton(
                  onPressed: selected ? null : onFollow,
                  style: TextButton.styleFrom(
                    foregroundColor: MabuTheme.actionText,
                    disabledForegroundColor: MabuTheme.text,
                    minimumSize: const Size(64, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: Text(
                    selected ? 'Following this level' : 'Follow this level',
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
