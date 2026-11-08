import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/key_vault_repository.dart';
import '../../../../domain/models/user_status.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../cubits/user_status_cubit.dart';
import '../../user_status_routes_config.dart';

/// Список статусів користувача (`GET /api/user-status/`).
///
/// Кожен рядок: назва (шифроване поле) і шестерінка. Шестерінка відкриває
/// модальне вікно з двома діями — «Включить»/«Выключить» (залежно від `on`)
/// і «Удалить».
class UserStatusScreen extends StatefulWidget {
  const UserStatusScreen({super.key});

  @override
  State<UserStatusScreen> createState() => _UserStatusScreenState();
}

class _UserStatusScreenState extends State<UserStatusScreen> {
  final UserStatusCubit _cubit = Modular.get<UserStatusCubit>();
  final KeyVaultRepository _keyVault = Modular.get<KeyVaultRepository>();

  @override
  void initState() {
    super.initState();
    _cubit.load();
  }

  /// Відкриває форму створення статусу. Список оновить сам кубіт.
  Future<void> _openCreate() async {
    await Modular.to.pushNamed(UserStatusFormRoute().path());
    // Кубіт перечитав список, поки екран був перекритий формою; тут нічого
    // не дублюємо — стан уже актуальний.
  }

  /// Модальне вікно дій над статусом: перемикач і видалення.
  Future<void> _openActions(UserStatus status) async {
    final action = await showDialog<_StatusAction>(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        return AlertDialog(
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Напис залежить від поточного стану: `on` → «Выключить».
              ListTile(
                leading: Icon(
                  status.on
                      ? Icons.toggle_on_outlined
                      : Icons.toggle_off_outlined,
                ),
                title: Text(status.on ? 'Выключить' : 'Включить'),
                onTap: () =>
                    Navigator.of(context).pop(_StatusAction.toggle),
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
                onTap: () =>
                    Navigator.of(context).pop(_StatusAction.delete),
              ),
            ],
          ),
        );
      },
    );
    if (action == null || !mounted) return;

    switch (action) {
      case _StatusAction.toggle:
        final ok = await _cubit.toggle(status.id);
        if (!mounted) return;
        if (ok) {
          AppNotice.success(status.on ? 'Статус выключен' : 'Статус включен');
        } else {
          _showError();
        }
      case _StatusAction.delete:
        final ok = await _cubit.delete(status.id);
        if (!mounted) return;
        if (ok) {
          AppNotice.success('Статус удалён');
        } else {
          _showError();
        }
    }
  }

  /// Показує текст останньої помилки — той, що повернув сервер (`detail`).
  /// Своїх фраз не вигадуємо.
  void _showError() {
    final error = _cubit.takeError();
    if (error != null) AppNotice.error(error);
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Статус',
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _openCreate,
          icon: const Icon(Icons.add),
          label: Text('common.add'.tr()),
        ),
        child: BlocBuilder<UserStatusCubit, UserStatusState>(
          bloc: _cubit,
          builder: (context, state) => switch (state) {
            UserStatusLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
            UserStatusFailed(:final message) => AppMessage(
                icon: Icons.error_outline,
                title: 'Помилка',
                subtitle: message,
                actionLabel: 'Повторити',
                onAction: _cubit.load,
              ),
            UserStatusReady(:final statuses) => statuses.isEmpty
                ? const AppMessage(
                    icon: Icons.toggle_off_outlined,
                    title: 'Статусів поки немає',
                  )
                : RefreshIndicator(
                    onRefresh: _cubit.load,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      itemCount: statuses.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) => _StatusCard(
                        status: statuses[index],
                        passwordFor: _keyVault.passwordFor,
                        onActions: () => _openActions(statuses[index]),
                      ),
                    ),
                  ),
          },
        ),
      );
}

/// Що вибрали в модальному вікні дій.
enum _StatusAction { toggle, delete }

/// Картка одного статусу: назва (шифроване поле) і шестерінка.
class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.status,
    required this.passwordFor,
    required this.onActions,
  });

  final UserStatus status;

  /// Пароль ключа за назвою — для розшифровки [UserStatus.name].
  final String? Function(String name) passwordFor;

  /// Відкриває модальне вікно дій (перемикач і видалення).
  final VoidCallback onActions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = status.name.deciphered(passwordFor).trim();

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
        child: Row(
          children: [
            Icon(
              status.on
                  ? Icons.toggle_on_outlined
                  : Icons.toggle_off_outlined,
              color: status.on
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outline,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title.isEmpty ? 'Статус #${status.id}' : title,
                style: theme.textTheme.titleSmall,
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
