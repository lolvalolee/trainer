import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/key_vault_repository.dart';
import '../../../../domain/models/reward.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../cubits/reward_cubit.dart';
import '../../reward_routes_config.dart';

/// Список нагород (`GET /api/reward/`).
///
/// Кожен рядок: назва (шифроване поле) і шестерінка. Клік по назві відкриває
/// екран перегляду нагороди; шестерінка — модальне вікно з діями
/// «Редактировать» і «Удалить».
class RewardScreen extends StatefulWidget {
  const RewardScreen({super.key});

  @override
  State<RewardScreen> createState() => _RewardScreenState();
}

class _RewardScreenState extends State<RewardScreen> {
  final RewardCubit _cubit = Modular.get<RewardCubit>();
  final KeyVaultRepository _keyVault = Modular.get<KeyVaultRepository>();

  @override
  void initState() {
    super.initState();
    _cubit.load();
  }

  /// Відкриває форму створення або редагування ([reward] порожній — створення).
  Future<void> _openForm([Reward? reward]) async {
    await Modular.to.pushNamed(
      RewardFormRoute(rewardId: reward?.id).path(),
    );
  }

  /// Відкриває екран перегляду нагороди.
  Future<void> _openView(Reward reward) async {
    await Modular.to.pushNamed(
      RewardViewRoute(rewardId: reward.id).path(),
    );
  }

  /// Модальне вікно дій над нагородою.
  Future<void> _openActions(Reward reward) async {
    final action = await showDialog<_RewardAction>(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        return AlertDialog(
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Редактировать'),
                onTap: () => Navigator.of(context).pop(_RewardAction.edit),
              ),
              ListTile(
                leading: Icon(
                  Icons.delete_outline,
                  color: theme.colorScheme.error,
                ),
                title: Text(
                  'Удалить',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
                onTap: () => Navigator.of(context).pop(_RewardAction.delete),
              ),
            ],
          ),
        );
      },
    );
    if (action == null || !mounted) return;

    switch (action) {
      case _RewardAction.edit:
        await _openForm(reward);
      case _RewardAction.delete:
        final ok = await _cubit.delete(reward.id);
        if (!mounted) return;
        if (ok) {
          AppNotice.success('Нагорода удалена');
        } else {
          _showError();
        }
    }
  }

  /// Показує текст останньої помилки — той, що повернув сервер (`detail`).
  void _showError() {
    final error = _cubit.takeError();
    if (error != null) AppNotice.error(error);
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Награды',
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _openForm,
          icon: const Icon(Icons.add),
          label: Text('common.add'.tr()),
        ),
        child: BlocBuilder<RewardCubit, RewardState>(
          bloc: _cubit,
          builder: (context, state) => switch (state) {
            RewardLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
            RewardFailed(:final message) => AppMessage(
                icon: Icons.error_outline,
                title: 'Помилка',
                subtitle: message,
                actionLabel: 'Повторити',
                onAction: _cubit.load,
              ),
            RewardReady(:final rewards) => rewards.isEmpty
                ? const AppMessage(
                    icon: Icons.card_giftcard,
                    title: 'Нагород поки немає',
                  )
                : RefreshIndicator(
                    onRefresh: _cubit.load,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      itemCount: rewards.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) => _RewardCard(
                        reward: rewards[index],
                        passwordFor: _keyVault.passwordFor,
                        onOpen: () => _openView(rewards[index]),
                        onActions: () => _openActions(rewards[index]),
                      ),
                    ),
                  ),
          },
        ),
      );
}

/// Що вибрали в модальному вікні дій.
enum _RewardAction { edit, delete }

/// Картка однієї нагороди: назва (клік — перегляд) і шестерінка.
class _RewardCard extends StatelessWidget {
  const _RewardCard({
    required this.reward,
    required this.passwordFor,
    required this.onOpen,
    required this.onActions,
  });

  final Reward reward;

  /// Пароль ключа за назвою — для розшифровки [Reward.name].
  final String? Function(String name) passwordFor;

  /// Клік по назві — екран перегляду.
  final VoidCallback onOpen;

  /// Шестерінка — модальне вікно дій.
  final VoidCallback onActions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = reward.name.deciphered(passwordFor).trim();

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
        child: Row(
          children: [
            Icon(Icons.card_giftcard, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              // Уся площа назви — зона переходу в перегляд.
              child: InkWell(
                onTap: onOpen,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    title.isEmpty ? 'Нагорода #${reward.id}' : title,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              tooltip: 'Налаштування',
              onPressed: onActions,
            ),
          ],
        ),
      ),
    );
  }
}
