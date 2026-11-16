import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/main.dart';

void main() {
  testWidgets('app root shows the app name', (tester) async {
    await tester.pumpWidget(const MabuWorkoutApp());
    expect(find.text('Mabu Workout'), findsOneWidget);
  });
}
