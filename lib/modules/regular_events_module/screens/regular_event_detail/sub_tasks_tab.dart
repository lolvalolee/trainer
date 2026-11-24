import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../resources/constants.dart';
import '../../../../widgets/app_core/actions_dialog.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/deciphered_text.dart';
import '../../../../domain/models/sub_task.dart';
import '../../cubits/sub_tasks/sub_tasks_cubit.dart';
import 'sub_task_form_dialog.dart';

/// Что можно сделать с одной подзадачей — из модального окна действий.
enum _SubTaskAction { edit, delete }

/// Таб «Подзадачи» регулярної події.
///
/// Список тягне [SubTasksCubit] з фільтром `?regular_event=<id>`. Кнопка над
/// списком створює подзадачу, шестерінка в рядку відкриває дії
/// («Редактировать» / «Удалить»).
///
/// Тексты здесь только локальные: подзадачи — сущность регулярной подїї, и
/// показываются они только на этом экране.
class SubTasksTab extends StatefulWidget {
  const SubTasksTab({
    super.key,
    required this.regularEventId,
    required this.passwordFor,
    this.cubit,
  });

  /// Id регулярної події — уходит в фильтр и в `create`.
  final int regularEventId;

  /// The tab's cubit. When not passed it is taken from the module injector
  /// (`Modular.get`). The project's screens build no `Provider` tree, so
  /// `context.read` does not work here: the cubit comes either from outside or
  /// straight from the injector.
  final SubTasksCubit? cubit;

  /// Пароль ключа за назвою — щоб розшифрувати заголовок і опис.
  final String? Function(String name) passwordFor;

  @override
  State<SubTasksTab> createState() => _SubTasksTabState();
}

class _SubTasksTabState extends State<SubTasksTab> {
  /// Кубіт живе в модулі регулярних подій; таб лише читає його стан.
  late final SubTasksCubit _cubit = widget.cubit ?? Modular.get<SubTasksCubit>();

  @override
  void initState() {
    super.initState();
    // `load` не сбрасывает готовый список в `Loading`, тож повторное
    // открытие таба показывает старое, пока не придёт свежее.
    _cubit.load(widget.regularEventId);
  }

  @override
  void didUpdateWidget(SubTasksTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Переехали на другую регулярную подію — другой список.
    if (oldWidget.regularEventId != widget.regularEventId) {
      _cubit.load(widget.regularEventId);
    }
  }

  /// Создаёт подзадачу: открывает форму, затем отдаёт введённое кубиту.
  Future<void> _create() async {
    final draft = await SubTaskFormDialog.show(context);
    if (draft == null || !mounted) return;
    final ok = await _cubit.create(
      title: draft.title,
      description: draft.description,
      status: draft.status,
    );
    if (!mounted) return;
    _report(ok, 'regularEvents.subTasks.created', 'regularEvents.subTasks.createError');
  }

  /// Изменяет существующую подзадачу.
  Future<void> _edit(SubTask item) async {
    final draft = await SubTaskFormDialog.show(context, initial: item);
    if (draft == null || !mounted) return;
    final ok = await _cubit.update(
      item.id,
      title: draft.title,
      description: draft.description,
      status: draft.status,
    );
    if (!mounted) return;
    _report(ok, 'regularEvents.subTasks.updated', 'regularEvents.subTasks.updateError');
  }

  /// Удаляет подзадачу.
  Future<void> _delete(SubTask item) async {
    final ok = await _cubit.delete(item.id);
    if (!mounted) return;
    _report(ok, 'regularEvents.subTasks.deleted', 'regularEvents.subTasks.deleteError');
  }

  /// Модальное окно действий над подзадачей.
  Future<void> _openActions(SubTask item) async {
    final action = await showActionsDialog<_SubTaskAction>(
      context,
      actions: [
        DialogAction(
          label: 'common.edit'.tr(),
          icon: Icons.edit_outlined,
          value: _SubTaskAction.edit,
        ),
        DialogAction(
          label: 'common.delete'.tr(),
          icon: Icons.delete_outline,
          destructive: true,
          value: _SubTaskAction.delete,
        ),
      ],
    );
    if (action == null || !mounted) return;

    switch (action) {
      case _SubTaskAction.edit:
        await _edit(item);
      case _SubTaskAction.delete:
        await _delete(item);
    }
  }

  /// Показывает итог действия: успех — коротким уведомлением, ошибку —
  /// текстом сервера, а не своей фразой.
  void _report(bool ok, String successKey, String errorKey) {
    if (ok) {
      AppNotice.success(successKey.tr());
      return;
    }
    final error = _cubit.takeError();
    AppNotice.error(error == null || error.isEmpty ? errorKey.tr() : error);
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<SubTasksCubit, SubTasksState>(
        bloc: _cubit,
        builder: (context, state) => Column(
          children: [
            // Кнопка создания — над списком, доступна в любом состоянии.
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _create,
                  icon: const Icon(Icons.add),
                  label: Text('common.add'.tr()),
                ),
              ),
            ),
            Expanded(child: _body(state)),
          ],
        ),
      );

  Widget _body(SubTasksState state) => switch (state) {
        SubTasksLoading() => const Center(child: CircularProgressIndicator()),
        SubTasksFailed(:final message) => AppMessage(
            icon: Icons.error_outline,
            title: 'common.unknownError'.tr(),
            subtitle: message.isEmpty ? null : message,
            actionLabel: 'common.retry'.tr(),
            onAction: () => _cubit.load(widget.regularEventId),
          ),
        SubTasksReady(:final items) => items.isEmpty
            ? AppMessage(
                icon: Icons.checklist_outlined,
                title: 'regularEvents.subTasks.empty'.tr(),
              )
            : ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 16),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final subTask = items[index];
                  return _SubTaskCard(
                    subTask: subTask,
                    passwordFor: widget.passwordFor,
                    onSettings: () => _openActions(subTask),
                  );
                },
              ),
      };
}

/// Картка одной подзадачи: заголовок, статус, опис и шестерёнка действий.
class _SubTaskCard extends StatelessWidget {
  const _SubTaskCard({
    required this.subTask,
    required this.passwordFor,
    required this.onSettings,
  });

  final SubTask subTask;
  final String? Function(String name) passwordFor;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final model = subTask;

    return Container(
      key: ValueKey(model.id),
      padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(cardRadius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DecipheredText(
                    value: model.title,
                    style: theme.textTheme.bodyMedium,
                    emptyText: 'common.noName'.tr(),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'regularEvents.subTasks.status_${model.status}'.tr(),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                  if (model.description != null) ...[
                    const SizedBox(height: 4),
                    // Заглушка замість опису не показується: якщо пароля немає,
                    // `emptyText` дає порожній рядок і блок лишається пустим.
                    DecipheredText(
                      value: model.description!,
                      style: theme.textTheme.bodySmall,
                      emptyText: '',
                    ),
                  ],
                ],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'common.edit'.tr(),
            onPressed: onSettings,
          ),
        ],
      ),
    );
  }
}
