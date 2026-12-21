import 'package:material_ui/material_ui.dart';

import '../data/session_repository.dart';
import '../services/settings_controller.dart';
import '../services/training_mode_controller.dart';
import '../services/wakelock_service.dart';
import 'guide_screen.dart';
import 'history_screen.dart';
import 'settings_screen.dart';
import 'stance_icon.dart';
import 'theme.dart';
import 'train_screen.dart';

/// Bottom-navigation shell: Train / History / Settings over an IndexedStack,
/// so tab state (and the Train stats) survive tab switches.
class ShellScreen extends StatefulWidget {
  const ShellScreen({
    super.key,
    required this.repo,
    required this.controller,
    this.trainingMode,
    this.clock,
    this.wakelock,
  });

  final SessionRepository repo;
  final SettingsController controller;
  final TrainingModeController? trainingMode;

  /// Injected clock and wakelock, threaded down to the timer so tests can
  /// drive hold time without waiting.
  final DateTime Function()? clock;
  final WakelockService? wakelock;

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _index = 0;
  late final TrainingModeController _trainingMode;
  late final bool _ownsTrainingMode;

  static const _destinations = [
    NavigationDestination(
      icon: StanceIcon(key: Key('stance-nav-icon')),
      label: 'Train',
    ),
    NavigationDestination(icon: Icon(Icons.history), label: 'History'),
    NavigationDestination(icon: Icon(Icons.menu_book_outlined), label: 'Guide'),
    NavigationDestination(icon: Icon(Icons.settings), label: 'Settings'),
  ];

  static const _railDestinations = [
    NavigationRailDestination(
      icon: StanceIcon(key: Key('stance-nav-icon')),
      label: Text('Train'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.history),
      label: Text('History'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.menu_book_outlined),
      label: Text('Guide'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.settings),
      label: Text('Settings'),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _ownsTrainingMode = widget.trainingMode == null;
    _trainingMode = widget.trainingMode ?? TrainingModeController();
  }

  @override
  void dispose() {
    if (_ownsTrainingMode) _trainingMode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final body = IndexedStack(
      index: _index,
      children: [
        TrainScreen(
          repo: widget.repo,
          clock: widget.clock,
          wakelock: widget.wakelock,
          trainingMode: _trainingMode,
          settings: widget.controller,
        ),
        HistoryScreen(
          repo: widget.repo,
          // An empty ledger sends the user somewhere useful instead of
          // leaving them on a dead page.
          onStart: () => setState(() => _index = 0),
        ),
        GuideScreen(repo: widget.repo, trainingMode: _trainingMode),
        SettingsScreen(controller: widget.controller),
      ],
    );
    // Android's expanded window size class: a rail, not a stretched phone
    // bottom bar. Multi-window and folded foldables fall back to the bar on
    // their own, because the breakpoint follows the window, not the device.
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 600) {
          return Scaffold(
            body: body,
            // The bar meets the page on a hairline, not a shadow.
            bottomNavigationBar: DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: MabuTheme.border)),
              ),
              child: NavigationBar(
                selectedIndex: _index,
                onDestinationSelected: (i) => setState(() => _index = i),
                destinations: _destinations,
              ),
            ),
          );
        }
        return Scaffold(
          body: Row(
            children: [
              SafeArea(
                right: false,
                child: NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: (i) => setState(() => _index = i),
                  labelType: NavigationRailLabelType.all,
                  // Four destinations at 2.0 text scale can exceed a short
                  // landscape window; let the rail scroll instead of clipping.
                  scrollable: true,
                  destinations: _railDestinations,
                ),
              ),
              const VerticalDivider(width: 1),
              Expanded(child: body),
            ],
          ),
        );
      },
    );
  }
}
