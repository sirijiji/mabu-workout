import 'package:material_ui/material_ui.dart';

import '../data/session_repository.dart';

/// Placeholder — replaced by Task 7 (7-day bars + grouped list).
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key, required this.repo});

  final SessionRepository repo;

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('History'));
  }
}
