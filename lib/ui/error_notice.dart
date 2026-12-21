import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Persistent inline error: stays until the user dismisses it, retries, or the
/// action succeeds. A transient snackbar is only for confirmations.
class ErrorNotice extends StatelessWidget {
  const ErrorNotice({
    super.key,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
  }) : assert(
         (actionLabel == null) == (onAction == null),
         'actionLabel and onAction belong together',
       );

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final hasActions = actionLabel != null || onDismiss != null;
    return Container(
      decoration: BoxDecoration(
        color: MabuTheme.surface,
        border: Border.all(color: MabuTheme.danger),
        borderRadius: BorderRadius.circular(4),
      ),
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.error_outline,
                  color: MabuTheme.danger,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  container: true,
                  child: Text(
                    message,
                    style: MabuTheme.bodyMediumStyle.copyWith(
                      color: MabuTheme.text,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (hasActions)
            Padding(
              padding: const EdgeInsets.only(left: 30, top: 2),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (actionLabel != null)
                    TextButton(onPressed: onAction, child: Text(actionLabel!)),
                  if (onDismiss != null)
                    TextButton(
                      onPressed: onDismiss,
                      child: const Text('Dismiss'),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
