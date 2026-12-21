import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/settings_controller.dart';
import 'error_notice.dart';
import 'theme.dart';

/// Settings tab: daily reminder toggle + time picker.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.controller});

  final SettingsController controller;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _toggling = false;
  bool _savingTime = false;
  String? _errorMessage;
  String? _errorActionLabel;
  VoidCallback? _errorAction;

  SettingsController get controller => widget.controller;
  bool get _busy => _toggling || _savingTime;

  String get _timeLabel {
    final h = controller.reminderHour.toString().padLeft(2, '0');
    final m = controller.reminderMinute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  void _clearError() {
    if (_errorMessage == null) return;
    setState(() {
      _errorMessage = null;
      _errorActionLabel = null;
      _errorAction = null;
    });
  }

  void _showError(
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    if (!mounted) return;
    setState(() {
      _errorMessage = message;
      _errorActionLabel = actionLabel;
      _errorAction = onAction;
    });
  }

  Future<void> _setEnabled(bool value) async {
    if (_busy) return;
    setState(() {
      _toggling = true;
      _errorMessage = null;
      _errorActionLabel = null;
      _errorAction = null;
    });
    final result = await controller.setEnabled(value);
    if (!mounted) return;
    setState(() => _toggling = false);
    switch (result) {
      case ReminderToggleResult.permissionDenied:
        _showError(
          'Notifications are blocked. Enable them for Mabu Workout in '
          'Android Settings.',
          actionLabel: 'Try again',
          onAction: () => _setEnabled(true),
        );
      case ReminderToggleResult.scheduleFailed:
        _showError(
          "Couldn't enable the reminder. Try again.",
          actionLabel: 'Try again',
          onAction: () => _setEnabled(true),
        );
      case ReminderToggleResult.on:
      case ReminderToggleResult.off:
        break;
    }
  }

  Future<void> _applyTime(int hour, int minute) async {
    if (_busy) return;
    setState(() {
      _savingTime = true;
      _errorMessage = null;
      _errorActionLabel = null;
      _errorAction = null;
    });
    final ok = await controller.setTime(hour, minute);
    if (!mounted) return;
    setState(() => _savingTime = false);
    if (!ok) {
      _showError(
        "Couldn't update the reminder time. The old time is still set.",
        actionLabel: 'Try again',
        onAction: () => _applyTime(hour, minute),
      );
    }
  }

  Future<void> _pickTime() async {
    if (_busy) return;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: controller.reminderHour,
        minute: controller.reminderMinute,
      ),
      // Input first: the 24 h dial stacks two rings of numbers into one small
      // circle. Two ruled fields read like the ledger and stay easy to type.
      initialEntryMode: TimePickerEntryMode.input,
      helpText: 'Reminder time',
      hourLabelText: 'HOUR',
      minuteLabelText: 'MINUTE',
      // Always 24 h: the app is English-only and "06:45" reads unambiguously,
      // while the phone's 12/24 h setting would otherwise flip this dialog.
      // The Material picker has fixed dialog geometry and its number fields
      // ignore text scaling; cap its own title and labels at 1.2x so the
      // 2.0x system scale cannot push the actions out of the dialog. Every
      // other surface scales to the full system size.
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );
    if (picked == null || !mounted) return;
    await _applyTime(picked.hour, picked.minute);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            // Settings is a short list of ruled rows, not a full-width page:
            // the practice column keeps each label near its control on tablets.
            maxWidth: MabuTheme.columnMaxWidth,
          ),
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              return ListView(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: const Text(
                            'Settings',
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
                  // Ruled rows: hairlines separate the settings, no cards.
                  Container(
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: MabuTheme.border),
                        bottom: BorderSide(color: MabuTheme.border),
                      ),
                    ),
                    child: SwitchListTile(
                      key: const Key('reminder-switch'),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 4,
                      ),
                      // Both rows open with a 24 px icon so their titles share
                      // one text spine down the page.
                      secondary: _toggling
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.notifications_none),
                      title: const Text('Daily reminder'),
                      subtitle: Text(
                        'A nudge to hold your 馬步',
                        style: TextStyle(
                          fontFamily: MabuTheme.sans,
                          fontFamilyFallback: MabuTheme.cjkFallback,
                          color: MabuTheme.muted,
                        ),
                      ),
                      value: controller.reminderEnabled,
                      onChanged: _busy ? null : _setEnabled,
                    ),
                  ),
                  if (controller.reminderEnabled)
                    Container(
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: MabuTheme.border),
                        ),
                      ),
                      child: _ReminderTimeRow(
                        timeLabel: _timeLabel,
                        busy: _savingTime,
                        onTap: _busy ? null : _pickTime,
                      ),
                    ),
                  Container(
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: MabuTheme.border),
                      ),
                    ),
                    child: SwitchListTile(
                      key: const Key('audio-cues-switch'),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 4,
                      ),
                      secondary: const Icon(Icons.volume_up_outlined),
                      title: const Text('Audio cues'),
                      subtitle: Text(
                        'Short spoken cues during a hold',
                        style: TextStyle(
                          fontFamily: MabuTheme.sans,
                          fontFamilyFallback: MabuTheme.cjkFallback,
                          color: MabuTheme.muted,
                        ),
                      ),
                      value: controller.audioCuesEnabled,
                      onChanged: (value) {
                        unawaited(controller.setAudioCuesEnabled(value));
                      },
                    ),
                  ),
                  if (_errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                      child: ErrorNotice(
                        message: _errorMessage!,
                        actionLabel: _errorActionLabel,
                        onAction: _errorAction,
                        onDismiss: _clearError,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The reminder time row: a ruled tap target with the alarm glyph, its label
/// and the tabular serif time. At large text scales the time drops beneath the
/// label instead of squeezing one word per line beside it.
class _ReminderTimeRow extends StatelessWidget {
  const _ReminderTimeRow({
    required this.timeLabel,
    required this.busy,
    required this.onTap,
  });

  final String timeLabel;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final title = Text(
      'Reminder time',
      style: MabuTheme.bodyLargeStyle.copyWith(color: MabuTheme.text),
    );
    final time = Text(timeLabel, style: MabuTheme.timeValueStyle);
    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      label: 'Reminder time, $timeLabel',
      onTap: onTap,
      child: ExcludeSemantics(
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            child: Row(
              crossAxisAlignment: largeText
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.center,
              children: [
                if (busy)
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  const Icon(Icons.alarm, color: MabuTheme.muted),
                const SizedBox(width: 16),
                Expanded(
                  child: largeText
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [title, const SizedBox(height: 8), time],
                        )
                      : title,
                ),
                if (!largeText) ...[const SizedBox(width: 16), time],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
