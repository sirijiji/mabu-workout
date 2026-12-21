import 'dart:async';
import 'dart:ui' show SemanticsAction;

import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/content/stance_guide.dart';
import 'package:mabu_workout/data/app_database.dart';
import 'package:mabu_workout/data/guide_levels.dart';
import 'package:mabu_workout/data/session_repository.dart';
import 'package:mabu_workout/services/training_mode_controller.dart';
import 'package:mabu_workout/ui/guide_screen.dart';
import 'package:mabu_workout/ui/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _PendingGuideRepository extends SessionRepository {
  _PendingGuideRepository() : super(AppDatabase());

  final Completer<int> best = Completer<int>();

  @override
  Future<int> bestSeconds() => best.future;
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  late SessionRepository repo;

  setUp(() {
    repo = SessionRepository(AppDatabase());
  });

  Future<void> pumpGuide(
    WidgetTester tester, {
    TrainingModeController? trainingMode,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: MabuTheme.dark,
        home: Scaffold(
          body: GuideScreen(repo: repo, trainingMode: trainingMode),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  void useWindow(WidgetTester tester, Size size, {double textScale = 1}) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  testWidgets('opens on the stance setup with safety and FAQ', (tester) async {
    await pumpGuide(tester);

    expect(find.text('Guide'), findsOneWidget);
    expect(find.text('Stance'), findsOneWidget);
    expect(find.text('Levels'), findsOneWidget);
    expect(find.text(stanceIntro), findsOneWidget);
    expect(find.text('Set up'), findsOneWidget);
    for (final step in stanceSetupSteps) {
      expect(find.text(step.title), findsOneWidget);
    }
    expect(find.text('Safety'), findsOneWidget);
    expect(find.text(safetyNote), findsOneWidget);
    expect(find.text('FAQ'), findsOneWidget);
    expect(find.text(stanceFaq.first.question), findsOneWidget);
    expect(find.text(stanceFaq.first.answer), findsNothing);
  });

  testWidgets('guide heading aligns with the page text spine', (tester) async {
    await pumpGuide(tester);

    final headingLeft = tester.getTopLeft(find.text('Guide')).dx;
    final introLeft = tester.getTopLeft(find.text(stanceIntro)).dx;
    expect(headingLeft, closeTo(introLeft, 0.5));
  });

  testWidgets('shows generated schemas with captions and semantics', (
    tester,
  ) async {
    await pumpGuide(tester);

    expect(find.bySemanticsLabel(alignmentFigureLabel), findsOneWidget);
    expect(find.text(alignmentCaption), findsOneWidget);
    expect(find.bySemanticsLabel(kneeFigureLabel), findsOneWidget);
    expect(find.text(kneeCaption), findsOneWidget);

    await tester.tap(find.text('Levels'));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel(levelsFigureLabel), findsOneWidget);
    expect(find.text(levelsCaption), findsOneWidget);
  });

  testWidgets('expanding an FAQ row shows its answer and expanded state', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpGuide(tester);

    final row = find.byKey(const Key('guide-faq-0'));
    expect(
      tester
          .getSemantics(row)
          .getSemanticsData()
          .flagsCollection
          .isExpanded
          .toBoolOrNull(),
      isFalse,
    );

    await tester.ensureVisible(find.text(stanceFaq.first.question));
    await tester.pumpAndSettle();
    await tester.tap(find.text(stanceFaq.first.question));
    await tester.pumpAndSettle();

    expect(find.text(stanceFaq.first.answer), findsOneWidget);
    expect(
      tester
          .getSemantics(row)
          .getSemanticsData()
          .flagsCollection
          .isExpanded
          .toBoolOrNull(),
      isTrue,
    );
    semantics.dispose();
  });

  testWidgets('Levels tab lists five levels, lineage, endurance and safety', (
    tester,
  ) async {
    await pumpGuide(tester);
    await tester.tap(find.text('Levels'));
    await tester.pumpAndSettle();

    expect(find.text(levelsIntro), findsOneWidget);
    for (final level in stanceLevels) {
      expect(find.byKey(Key('guide-level-${level.number}')), findsOneWidget);
      expect(find.text(level.name), findsOneWidget);
    }
    expect(find.text(lineageNote), findsOneWidget);
    expect(find.text(longEnduranceNote), findsOneWidget);
    expect(find.text(safetyNote), findsOneWidget);
    expect(find.bySemanticsLabel('Your best, 0 seconds'), findsOneWidget);
    expect(find.bySemanticsLabel('Next milestone, 1 minute'), findsOneWidget);
    expect(
      find.text('Best-hold milestone: Level 1, Learn the shape'),
      findsOneWidget,
    );
    expect(find.text('Following: Free hold'), findsOneWidget);
  });

  testWidgets('guide figures open a zoomable viewer', (tester) async {
    await pumpGuide(tester);

    final figure = find.bySemanticsLabel(alignmentFigureLabel);
    await tester.ensureVisible(figure);
    await tester.pumpAndSettle();
    expect(
      tester
          .getSemantics(figure)
          .getSemanticsData()
          .hasAction(SemanticsAction.tap),
      isTrue,
    );
    await tester.tap(figure);
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsNothing);
  });

  testWidgets('schemas carry local legends beneath the figures', (
    tester,
  ) async {
    await pumpGuide(tester);

    expect(find.text(alignmentLegend), findsOneWidget);
    expect(find.text(kneeCaption), findsOneWidget);
    await tester.tap(find.text('Levels'));
    await tester.pumpAndSettle();
    expect(find.text(levelsLegend), findsOneWidget);
  });

  testWidgets('a level can be followed from the Guide', (tester) async {
    final mode = TrainingModeController();
    await pumpGuide(tester, trainingMode: mode);
    await tester.tap(find.text('Levels'));
    await tester.pumpAndSettle();

    final followLabel = find.bySemanticsLabel('Follow Level 2, First minute');
    expect(followLabel, findsOneWidget);
    expect(
      tester
          .getSemantics(followLabel)
          .getSemanticsData()
          .hasAction(SemanticsAction.tap),
      isTrue,
    );
    final follow = find.descendant(
      of: find.byKey(const Key('guide-level-2')),
      matching: find.text('Follow this level'),
    );
    await tester.ensureVisible(follow);
    await tester.pumpAndSettle();
    await tester.tap(follow);
    await tester.pumpAndSettle();

    expect(mode.mode, TrainingMode.guided);
    expect(mode.guidedLevel, 2);
    expect(find.text('Following: Level 2, First minute'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('guide-level-2')),
        matching: find.text('Following this level'),
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Following Level 2, First minute'),
      findsOneWidget,
    );
    final selectedButton = tester.widget<TextButton>(
      find.ancestor(
        of: find.text('Following this level'),
        matching: find.byType(TextButton),
      ),
    );
    expect(
      selectedButton.style?.foregroundColor?.resolve(<WidgetState>{
        WidgetState.disabled,
      }),
      isNot(MabuTheme.celadon),
    );
  });

  testWidgets('milestone follows the saved best and updates live', (
    tester,
  ) async {
    await repo.insert(seconds: 125, startedAt: DateTime(2026, 12, 21, 8));
    await pumpGuide(tester);
    await tester.tap(find.text('Levels'));
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsLabel('Your best, 2 minutes 5 seconds'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Next milestone, 3 minutes'), findsOneWidget);
    expect(
      find.text('Best-hold milestone: Level 2, First minute'),
      findsOneWidget,
    );

    await repo.insert(seconds: 900, startedAt: DateTime(2026, 12, 21, 9));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Your best, 15 minutes'), findsOneWidget);
    expect(find.bySemanticsLabel('Next milestone, Top level'), findsOneWidget);
    expect(
      find.text('Best-hold milestone: Level 5, Deep practice'),
      findsOneWidget,
    );
    expect(find.text('Top level'), findsOneWidget);
  });

  testWidgets('best-hold milestone and followed level stay distinct', (
    tester,
  ) async {
    final mode = TrainingModeController();
    await mode.setGuidedLevel(4);
    await pumpGuide(tester, trainingMode: mode);
    await tester.tap(find.text('Levels'));
    await tester.pumpAndSettle();

    expect(
      find.text('Best-hold milestone: Level 1, Learn the shape'),
      findsOneWidget,
    );
    expect(find.text('Following: Level 4, Traditional five'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('guide-level-4')),
        matching: find.text('Following this level'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('milestone shows a placeholder instead of false zeros', (
    tester,
  ) async {
    final pending = _PendingGuideRepository();
    await tester.pumpWidget(
      MaterialApp(
        theme: MabuTheme.dark,
        home: Scaffold(body: GuideScreen(repo: pending)),
      ),
    );
    await tester.tap(find.text('Levels'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('guide-loading')), findsOneWidget);
    expect(find.text('0s'), findsNothing);

    pending.best.complete(65);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('guide-loading')), findsNothing);
    expect(
      find.bySemanticsLabel('Your best, 1 minute 5 seconds'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Next milestone, 3 minutes'), findsOneWidget);
    expect(
      find.text('Best-hold milestone: Level 2, First minute'),
      findsOneWidget,
    );
  });

  testWidgets('Guide survives a 2.0 phone and landscape text scale', (
    tester,
  ) async {
    useWindow(tester, const Size(360, 640), textScale: 2);
    await pumpGuide(tester);
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(
      find.byKey(const Key('guide-faq-0')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Levels'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('guide-level-1')), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    useWindow(tester, const Size(640, 360), textScale: 2);
    await pumpGuide(tester);
    await tester.tap(find.text('Levels'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(
      find.byKey(const Key('guide-level-5')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.byKey(const Key('guide-level-5')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('milestone helper exposes levels at boundaries', () {
    expect(milestoneForBest(60).levelName, 'First minute');
    expect(milestoneForBest(900).nextTargetSeconds, isNull);
  });
}
