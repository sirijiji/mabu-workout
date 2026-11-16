import 'package:material_ui/material_ui.dart';

import '../data/session_repository.dart';

/// Placeholder — replaced by Task 6 (stats cards + start button).
class TrainScreen extends StatelessWidget {
  const TrainScreen({super.key, required this.repo});

  final SessionRepository repo;

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('Train'));
  }
}
