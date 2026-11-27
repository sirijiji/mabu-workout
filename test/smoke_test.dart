import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/data/app_database.dart';
import 'package:mabu_workout/data/session_repository.dart';
import 'package:mabu_workout/main.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/fakes.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  testWidgets('app root shows the app name', (tester) async {
    final repo = SessionRepository(AppDatabase());
    final built = await makeTestController();
    await tester.pumpWidget(
      MabuWorkoutApp(repo: repo, controller: built.controller),
    );
    expect(find.text('Mabu Workout'), findsOneWidget);
    // Let the splash preload timer finish so no timer outlives the tree.
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  });
}
