import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/ui/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';

void main() {
  testWidgets('settings screen toggles and shows time', (tester) async {
    final built = await makeTestController();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SettingsScreen(controller: built.controller)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Daily reminder'), findsOneWidget);
    expect(find.text('18:00'), findsNothing);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(built.controller.reminderEnabled, isTrue);
    expect(find.text('18:00'), findsOneWidget);
  });
}
