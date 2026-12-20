import 'package:material_ui/material_ui.dart';

import '../services/settings_controller.dart';
import 'theme.dart';

/// Settings tab: daily reminder toggle + time picker.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final SettingsController controller;

  String get _timeLabel {
    final h = controller.reminderHour.toString().padLeft(2, '0');
    final m = controller.reminderMinute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> _pickTime(BuildContext context) async {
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
    if (picked == null) return;
    final ok = await controller.setTime(picked.hour, picked.minute);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Couldn't update the reminder time. The old time is still set.",
          ),
        ),
      );
    }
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
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 4,
                      ),
                      // Both rows open with a 24 px icon so their titles share
                      // one text spine down the page.
                      secondary: const Icon(Icons.notifications_none),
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
                      onChanged: (value) async {
                        final ok = await controller.setEnabled(value);
                        if (!ok && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Notification permission denied'),
                            ),
                          );
                        }
                      },
                    ),
                  ),
                  if (controller.reminderEnabled)
                    _ReminderTimeRow(
                      timeLabel: _timeLabel,
                      onTap: () => _pickTime(context),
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
  const _ReminderTimeRow({required this.timeLabel, required this.onTap});

  final String timeLabel;
  final VoidCallback onTap;

  static const _timeStyle = TextStyle(
    fontFamily: MabuTheme.serif,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: MabuTheme.text,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final title = Text(
      'Reminder time',
      style: MabuTheme.bodyLargeStyle.copyWith(color: MabuTheme.text),
    );
    final time = Text(timeLabel, style: _timeStyle);
    return Semantics(
      button: true,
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
