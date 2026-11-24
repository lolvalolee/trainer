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

/// What can be done with a single sub-task — from the action dialog.
enum _SubTaskAction { edit, delete }

/// The sub-tasks tab of a regular event.
///
/// The list is pulled by [SubTasksCubit] with the `?regular_event=<id>` filter.
/// The button above the list creates a sub-task; the icon in a row opens the
/// actions (edit / delete).
class SubTasksTab extends StatefulWidget {
  const SubTasksTab({
    super.key,
    required this.regularEventId,
    required this.passwordFor,
    this.cubit,
  });

  /// The regular event id — it goes into the filter and into `create`.
  final int regularEventId;

  /// The tab's cubit. When not passed it is taken from the module injector
  /// (`Modular.get`). The project's screens build no `Provider` tree, so
  /// `context.read` does not work here: the cubit comes either from outside or
  /// straight from the injector.
  final SubTasksCubit? cubit;

  /// The key password by name — to decrypt the title and the description.
  final String? Function(String name) passwordFor;

  @override
  State<SubTasksTab> createState() => _SubTasksTabState();
}

class _SubTasksTabState extends State<SubTasksTab> {
  /// The cubit lives in the regular events module; the tab only reads its
  /// state.
  late final SubTasksCubit _cubit = widget.cubit ?? Modular.get<SubTasksCubit>();

  @override
  void initState() {
    super.initState();
    // `load` does not reset a ready list to `Loading`, so reopening the tab
    // shows the old one until the fresh one arrives.
    _cubit.load(widget.regularEventId);
  }

  @override
  void didUpdateWidget(SubTasksTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Another regular event — another list.
    if (oldWidget.regularEventId != widget.regularEventId) {
      _cubit.load(widget.regularEventId);
    }
  }

  /// Creates a sub-task: opens the form, then hands what was entered to the
  /// cubit.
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

  /// Updates an existing sub-task.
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

  /// Deletes a sub-task.
  Future<void> _delete(SubTask item) async {
    final ok = await _cubit.delete(item.id);
    if (!mounted) return;
    _report(ok, 'regularEvents.subTasks.deleted', 'regularEvents.subTasks.deleteError');
  }

  /// The action dialog for a sub-task.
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

  /// Shows the result of an action: a success notice, or the server's text for
  /// an error rather than a wording of our own.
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
            // The create button is above the list and available in any state.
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

/// A single sub-task card: the title, the status, the description and the
/// action icon.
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
                    // No placeholder instead of the description: without the
                    // password `emptyText` gives an empty string and the block
                    // stays empty.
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
