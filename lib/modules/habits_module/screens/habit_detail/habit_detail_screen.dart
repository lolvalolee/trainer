import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/key_vault_repository.dart';
import '../../../../domain/models/condition.dart';
import '../../../../domain/models/habit.dart';
import '../../../../resources/constants.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/deciphered_text.dart';
import '../../cubits/habit_detail/habit_detail_cubit.dart';
import '../../habits_routes_config.dart';

/// The habit details screen: the name on top, three tabs below.
///
/// The tabs are results, conditions and comments. Conditions already show data
/// from `/api/condition/`; the other tabs are placeholders for now — the frame
/// is ready, only the body of each tab has to be replaced.
class HabitDetailScreen extends StatefulWidget {
  const HabitDetailScreen({super.key, required this.habitId});

  final int habitId;

  @override
  State<HabitDetailScreen> createState() => _HabitDetailScreenState();
}

class _HabitDetailScreenState extends State<HabitDetailScreen> {
  final HabitDetailCubit _cubit = Modular.get<HabitDetailCubit>();
  final KeyVaultRepository _keyVault = Modular.get<KeyVaultRepository>();

  @override
  void initState() {
    super.initState();
    _cubit.load(widget.habitId);
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: AppPage(
          title: 'habits.title'.tr(),
          child: BlocBuilder<HabitDetailCubit, HabitDetailState>(
            bloc: _cubit,
            builder: (context, state) => switch (state) {
              HabitDetailLoading() => const Center(
                  child: CircularProgressIndicator(),
                ),
              HabitDetailFailed(:final message) => AppMessage(
                  icon: Icons.error_outline,
                  title: 'common.unknownError'.tr(),
                  subtitle: message,
                  actionLabel: 'common.retry'.tr(),
                  onAction: () => _cubit.load(widget.habitId),
                ),
              HabitDetailReady(:final habit, :final conditions) => _HabitBody(
                  habit: habit,
                  conditions: conditions,
                  passwordFor: _keyVault.passwordFor,
                  onRetryConditions: () => _cubit.loadConditions(habit.id),
                  onAddCondition: () => _openCreateCondition(habit.id),
                ),
            },
          ),
        ),
      );

  /// Opens the condition creation form and reloads the list on return.
  Future<void> _openCreateCondition(int habitId) async {
    await Modular.to.pushNamed(ConditionCreateRoute(habitId).path());
    if (mounted) _cubit.loadConditions(habitId);
  }
}

/// The screen body: the name on top and the tab content below it.
class _HabitBody extends StatelessWidget {
  const _HabitBody({
    required this.habit,
    required this.conditions,
    required this.passwordFor,
    required this.onRetryConditions,
    required this.onAddCondition,
  });

  final Habit habit;

  /// The conditions state for the conditions tab.
  final HabitConditionsState conditions;

  /// The key password by key name — to decrypt the habit name.
  final String? Function(String name) passwordFor;

  /// Reload the conditions after an error.
  final VoidCallback onRetryConditions;

  /// Open the condition creation form.
  final VoidCallback onAddCondition;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The name is on top, above the tabs.
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: DecipheredText(
            value: habit.name,
            style: theme.textTheme.titleLarge,
            emptyText: 'common.noName'.tr(),
          ),
        ),
        // The tabs sit under the name.
        TabBar(
          tabs: [
            Tab(text: 'habits.tabResults'.tr()),
            Tab(text: 'habits.tabConditions'.tr()),
            Tab(text: 'habits.tabComments'.tr()),
          ],
        ),
        // The tab content fills the remaining height.
        Expanded(
          child: TabBarView(
            children: [
              const _TabPlaceholder(),
              _ConditionsTab(
                conditions: conditions,
                passwordFor: passwordFor,
                onRetry: onRetryConditions,
                onAdd: onAddCondition,
              ),
              const _TabPlaceholder(),
            ],
          ),
        ),
      ],
    );
  }
}

/// An empty tab placeholder — until there is content.
class _TabPlaceholder extends StatelessWidget {
  const _TabPlaceholder();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// The conditions tab: the habit's condition list with loading, error and
/// empty states.
class _ConditionsTab extends StatelessWidget {
  const _ConditionsTab({
    required this.conditions,
    required this.passwordFor,
    required this.onRetry,
    required this.onAdd,
  });

  final HabitConditionsState conditions;

  /// The key password by name — to decrypt the condition object's name.
  final String? Function(String name) passwordFor;

  /// Reload after an error.
  final VoidCallback onRetry;

  /// Open the condition creation form.
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          // The create button sits above the list and is available in any
          // state.
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add),
                label: Text('common.add'.tr()),
              ),
            ),
          ),
          Expanded(child: _body()),
        ],
      );

  Widget _body() => switch (conditions) {
        HabitConditionsLoading() => const Center(
            child: CircularProgressIndicator(),
          ),
        HabitConditionsFailed(:final message) => AppMessage(
            icon: Icons.error_outline,
            title: 'common.unknownError'.tr(),
            subtitle: message.isEmpty ? null : message,
            actionLabel: 'common.retry'.tr(),
            onAction: onRetry,
          ),
        HabitConditionsReady(:final conditions) => conditions.isEmpty
            ? AppMessage(
                icon: Icons.rule_folder_outlined,
                title: 'habits.conditionsEmpty'.tr(),
              )
            : ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 16),
                itemCount: conditions.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) => _ConditionCard(
                  conditions[index],
                  passwordFor: passwordFor,
                ),
              ),
      };
}

/// A single condition card: the object name, the case and the action.
class _ConditionCard extends StatelessWidget {
  const _ConditionCard(this.condition, {required this.passwordFor});

  final Condition condition;
  final String? Function(String name) passwordFor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // A human-readable condition description (action + case/object). When it is
    // empty the raw codes are shown, so the card is not completely blank.
    final description = condition.description(passwordFor);
    final text = description.isEmpty
        ? '${condition.caseValue} → ${condition.action}'
        : description;

    return Container(
      key: ValueKey(condition.id),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(cardRadius),
      ),
      child: Text(text, style: theme.textTheme.bodyMedium),
    );
  }
}

