import 'package:material_ui/material_ui.dart';

import '../data/session_repository.dart';
import '../services/settings_controller.dart';
import '../services/wakelock_service.dart';
import 'history_screen.dart';
import 'settings_screen.dart';
import 'train_screen.dart';

/// Bottom-navigation shell: Train / History / Settings over an IndexedStack,
/// so tab state (and the Train stats) survive tab switches.
class ShellScreen extends StatefulWidget {
  const ShellScreen({
    super.key,
    required this.repo,
    required this.controller,
    this.clock,
    this.wakelock,
  });

  final SessionRepository repo;
  final SettingsController controller;

  /// Injected clock and wakelock, threaded down to the timer so tests can
  /// drive hold time without waiting.
  final DateTime Function()? clock;
  final WakelockService? wakelock;

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          TrainScreen(
            repo: widget.repo,
            clock: widget.clock,
            wakelock: widget.wakelock,
          ),
          HistoryScreen(repo: widget.repo),
          SettingsScreen(controller: widget.controller),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.self_improvement),
            label: 'Train',
          ),
          NavigationDestination(icon: Icon(Icons.history), label: 'History'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}
