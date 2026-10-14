import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../domain/models/habit.dart';

/// Модальне вікно звіту про виконання привычки.
///
/// Показує три варіанти — «Виконано», «Пропущено», «Провалено» — і крестик,
/// щоб закрити без вибору. Повертає обраний [HabitReportStatus] або `null`,
/// якщо вікно закрили (крестиком, тапом поза ним чи кнопкою «назад»).
///
/// Сам запит не робить: це справа того, хто відкрив вікно, — щоб кубіт і
/// навігація лишались в екрані, а вікно було лише про вибір.
class HabitReportDialog extends StatelessWidget {
  const HabitReportDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      title: Row(
        children: [
          Expanded(child: Text('habits.reportTitle'.tr())),
          // Крестик: закриває вікно без звіту.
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

/// Кнопка одного статусу: підпис і іконка. При натисканні закриває вікно,
/// повертаючи обраний [status].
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
