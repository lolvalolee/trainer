import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/habit.dart';
import '../../../../resources/constants.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/deciphered_text.dart';
import '../../../core/auth_cubit.dart';
import '../../cubits/habits/habits_cubit.dart';
import '../../habits_routes_config.dart';
import 'habit_report_dialog.dart';

/// The habit list (names only for now).
class HabitsScreen extends StatefulWidget {
  const HabitsScreen({super.key});

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen> {
  final HabitsCubit _cubit = Modular.get<HabitsCubit>();

  @override
  void initState() {
    super.initState();
    // The cubit is a singleton: an already loaded list is shown and silently
    // reloaded when the screen is opened again.
    if (_cubit.state is! HabitsReady) {
      _cubit.load();
    } else {
      _cubit.refresh();
    }
  }

  Future<void> _openCreate() async {
    await Modular.to.pushNamed(HabitCreateRoute().path());
    if (mounted) _cubit.load();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'habits.title'.tr(),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _openCreate,
          icon: const Icon(Icons.add),
          label: Text('common.add'.tr()),
        ),
        child: BlocBuilder<HabitsCubit, HabitsState>(
          bloc: _cubit,
          builder: (context, state) => switch (state) {
            HabitsLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
            HabitsFailed(:final message) => AppMessage(
                icon: Icons.error_outline,
                title: 'common.unknownError'.tr(),
                subtitle: message,
                actionLabel: 'common.retry'.tr(),
                onAction: _cubit.load,
              ),
            HabitsReady(:final habits) => habits.isEmpty
                ? AppMessage(
                    icon: Icons.check_circle_outline,
                    title: 'habits.empty'.tr(),
                  )
                : _HabitsList(
                    habits: habits,
                    onReport: _report,
                  ),
          },
        ),
      );

  /// Opens the report dialog and sends the choice to the server.
  ///
  /// The cubit builds the date from the profile timezone. The result is reported
  /// only when a choice was actually made (closing the dialog is silent).
  Future<void> _report(Habit habit) async {
    final status = await showDialog<HabitReportStatus>(
      context: context,
      builder: (_) => const HabitReportDialog(),
    );
    if (status == null || !mounted) return;

    final ok = await _cubit.report(
      id: habit.id,
      status: status,
      timezone: Modular.get<AuthCubit>().state.user?.timezone,
    );
    if (!mounted) return;
    if (ok) {
      AppNotice.success('habits.reportSent'.tr());
    } else {
      AppNotice.error('common.unknownError'.tr());
    }
  }
}

/// The list of habit names.
class _HabitsList extends StatelessWidget {
  const _HabitsList({
    required this.habits,
    required this.onReport,
  });

  final List<Habit> habits;

  /// Open the report dialog for this habit.
  final ValueChanged<Habit> onReport;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 16),
      itemCount: habits.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final habit = habits[index];
        return Material(
          key: ValueKey(habit.id),
            color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(cardRadius),
          child: InkWell(
            borderRadius: BorderRadius.circular(cardRadius),
            onTap: () =>
                Modular.to.pushNamed(HabitDetailRoute(habit.id).path()),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: DecipheredText(
                      value: habit.name,
                      style: theme.textTheme.bodyMedium,
                      emptyText: 'common.noName'.tr(),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.assignment_turned_in_outlined),
                    tooltip: 'habits.reportTitle'.tr(),
                    onPressed: () => onReport(habit),
                  ),
                  Icon(Icons.chevron_right, color: theme.colorScheme.outline),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
