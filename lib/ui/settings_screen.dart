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
      // Always 24 h: the app is English-only and "06:45" reads unambiguously,
      // while the phone's 12/24 h setting would otherwise flip this dialog.
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child ?? const SizedBox.shrink(),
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
            maxWidth: MabuTheme.contentMaxWidth,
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
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 4,
                      ),
                      leading: const Icon(Icons.alarm),
                      title: const Text('Reminder time'),
                      trailing: Text(
                        _timeLabel,
                        style: const TextStyle(
                          fontFamily: MabuTheme.serif,
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: MabuTheme.text,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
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
