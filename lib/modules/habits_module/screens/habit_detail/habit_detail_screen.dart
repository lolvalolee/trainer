import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/key_vault_repository.dart';
import '../../../../domain/models/habit.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../cubits/habit_detail/habit_detail_cubit.dart';

/// Екран перегляду привычки: зверху назва, знизу три таби.
///
/// Таби — «Результати», «Умови», «Коментарі». Поки що їхній вміст —
/// заглушки (даних під них сервер ще не віддає), але каркас готовий:
/// достатньо замінити тіло відповідного таба.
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
              HabitDetailReady(:final habit) => _HabitBody(
                  habit: habit,
                  passwordFor: _keyVault.passwordFor,
                ),
            },
          ),
        ),
      );
}

/// Тіло екрана: назва зверху + вміст табів під нею.
class _HabitBody extends StatelessWidget {
  const _HabitBody({required this.habit, required this.passwordFor});

  final Habit habit;

  /// Пароль ключа за його назвою — щоб розшифрувати назву привычки.
  final String? Function(String name) passwordFor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = habit.name.deciphered(passwordFor);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Назва — зверху, над табами.
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Text(
            name.isEmpty ? 'common.noName'.tr() : name,
            style: theme.textTheme.titleLarge,
          ),
        ),
        // Таби — під назвою.
        TabBar(
          tabs: [
            Tab(text: 'habits.tabResults'.tr()),
            Tab(text: 'habits.tabConditions'.tr()),
            Tab(text: 'habits.tabComments'.tr()),
          ],
        ),
        // Вміст табів — на решту висоти.
        const Expanded(
          child: TabBarView(
            children: [
              _TabPlaceholder(),
              _TabPlaceholder(),
              _TabPlaceholder(),
            ],
          ),
        ),
      ],
    );
  }
}

/// Заглушка порожнього таба — поки вмісту немає.
class _TabPlaceholder extends StatelessWidget {
  const _TabPlaceholder();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

