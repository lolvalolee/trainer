import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/user_status.dart';
import '../../../../widgets/app_core/actions_dialog.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/deciphered_text.dart';
import '../../cubits/user_status_cubit.dart';
import '../../user_status_routes_config.dart';

/// The user status list (`GET /api/user-status/`).
///
/// Each row: the name (an encrypted field) and the action icon. The icon opens a
/// dialog with two actions — enable/disable (depending on `on`) and delete.
class UserStatusScreen extends StatefulWidget {
  const UserStatusScreen({super.key});

  @override
  State<UserStatusScreen> createState() => _UserStatusScreenState();
}

class _UserStatusScreenState extends State<UserStatusScreen> {
  final UserStatusCubit _cubit = Modular.get<UserStatusCubit>();

  @override
  void initState() {
    super.initState();
    _cubit.load();
  }

  /// Opens the status creation form. The cubit reloads the list itself.
  Future<void> _openCreate() async {
    await Modular.to.pushNamed(UserStatusFormRoute().path());
    // The cubit reloaded the list while the form covered the screen; nothing is
    // repeated here — the state is up to date.
  }

  /// The status action dialog: the switch and the delete.
  Future<void> _openActions(UserStatus status) async {
    // The label depends on the current state: `on` means it can be disabled.
    final action = await showActionsDialog<_StatusAction>(
      context,
      actions: [
        DialogAction(
          label: (status.on ? 'userStatus.disable' : 'userStatus.enable').tr(),
          icon: status.on
              ? Icons.toggle_on_outlined
              : Icons.toggle_off_outlined,
          value: _StatusAction.toggle,
        ),
        DialogAction(
          label: 'common.delete'.tr(),
          icon: Icons.delete_outline,
          destructive: true,
          value: _StatusAction.delete,
        ),
      ],
    );
    if (action == null || !mounted) return;

    switch (action) {
      case _StatusAction.toggle:
        final ok = await _cubit.toggle(status.id);
        if (!mounted) return;
        if (ok) {
          AppNotice.success(
            (status.on ? 'userStatus.disabledDone' : 'userStatus.enabledDone')
                .tr(),
          );
        } else {
          _showError();
        }
      case _StatusAction.delete:
        final ok = await _cubit.delete(status.id);
        if (!mounted) return;
        if (ok) {
          AppNotice.success('common.deleted'.tr());
        } else {
          _showError();
        }
    }
  }

  /// Shows the last error text — the server's own (`detail`). No wording of
  /// our own.
  void _showError() {
    final error = _cubit.takeError();
    if (error != null) AppNotice.error(error);
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'userStatus.title'.tr(),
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
                title: 'common.error'.tr(),
                subtitle: message,
                actionLabel: 'common.retry'.tr(),
                onAction: _cubit.load,
              ),
            UserStatusReady(:final statuses) => statuses.isEmpty
                ? AppMessage(
                    icon: Icons.toggle_off_outlined,
                    title: 'userStatus.empty'.tr(),
                  )
                : RefreshIndicator(
                    onRefresh: _cubit.load,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      itemCount: statuses.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) => _StatusCard(
                        status: statuses[index],
                        onActions: () => _openActions(statuses[index]),
                      ),
                    ),
                  ),
          },
        ),
      );
}

/// What was chosen in the action dialog.
enum _StatusAction { toggle, delete }

/// One status card: the name (an encrypted field) and the action icon.
class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.status,
    required this.onActions,
  });

  final UserStatus status;

  /// Opens the action dialog (the switch and the delete).
  final VoidCallback onActions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
              child: DecipheredText(
                value: status.name,
                style: theme.textTheme.titleSmall,
                emptyText:
                    'userStatus.fallback'.tr(args: ['${status.id}']),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              tooltip: 'common.settings'.tr(),
              onPressed: onActions,
            ),
          ],
        ),
      ),
    );
  }
}
