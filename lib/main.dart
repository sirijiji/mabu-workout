import 'package:material_ui/material_ui.dart';

import 'ui/theme.dart';

void main() {
  runApp(const MabuWorkoutApp());
}

class MabuWorkoutApp extends StatelessWidget {
  const MabuWorkoutApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mabu Workout',
      theme: MabuTheme.light,
      home: Scaffold(
        body: Center(
          child: const Text('Mabu Workout'),
        ),
      ),
    );
  }
}
