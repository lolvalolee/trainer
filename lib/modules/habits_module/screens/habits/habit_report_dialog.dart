import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../domain/models/habit.dart';

/// The dialog reporting a habit's completion.
///
/// Three options — completed, skipped, failed — plus a close icon that dismisses
/// it without a choice. Returns the chosen [HabitReportStatus], or `null` when
/// the dialog was dismissed (the icon, a tap outside, the back button).
///
/// It sends no request itself: that is up to whoever opened it, so the cubit and
/// the navigation stay in the screen and the dialog is only about the choice.
class HabitReportDialog extends StatelessWidget {
  const HabitReportDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      title: Row(
        children: [
          Expanded(child: Text('habits.reportTitle'.tr())),
          // The close icon: dismisses the dialog without a report.
          IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'common.close'.tr(),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ReportButton(
            status: HabitReportStatus.completed,
            icon: Icons.check_circle_outline,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 10),
          _ReportButton(
            status: HabitReportStatus.skipped,
            icon: Icons.remove_circle_outline,
            color: theme.colorScheme.outline,
          ),
          const SizedBox(height: 10),
          _ReportButton(
            status: HabitReportStatus.failed,
            icon: Icons.cancel_outlined,
            color: theme.colorScheme.error,
          ),
        ],
      ),
    );
  }
}

/// A single status button: a label and an icon. A tap closes the dialog,
/// returning the chosen [status].
class _ReportButton extends StatelessWidget {
  const _ReportButton({
    required this.status,
    required this.icon,
    required this.color,
  });

  final HabitReportStatus status;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final label = switch (status) {
      HabitReportStatus.completed => 'habits.reportCompleted'.tr(),
      HabitReportStatus.skipped => 'habits.reportSkipped'.tr(),
      HabitReportStatus.failed => 'habits.reportFailed'.tr(),
    };

    return FilledButton.tonalIcon(
      onPressed: () => Navigator.of(context).pop(status),
      icon: Icon(icon, color: color),
      label: Text(label),
      style: FilledButton.styleFrom(
        alignment: Alignment.centerLeft,
      ),
    );
  }
}
