import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/reward.dart';
import '../../../../widgets/app_core/actions_dialog.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/deciphered_text.dart';
import '../../cubits/reward_cubit.dart';
import '../../reward_routes_config.dart';

/// The reward list (`GET /api/reward/`).
///
/// Every row has a name (an encrypted field) and an action icon. A tap on the
/// name opens the reward details screen; the icon opens an action dialog with
/// edit and delete.
class RewardScreen extends StatefulWidget {
  const RewardScreen({super.key});

  @override
  State<RewardScreen> createState() => _RewardScreenState();
}

class _RewardScreenState extends State<RewardScreen> {
  final RewardCubit _cubit = Modular.get<RewardCubit>();

  @override
  void initState() {
    super.initState();
    _cubit.load();
  }

  /// Opens the create or edit form ([reward] empty means create).
  Future<void> _openForm([Reward? reward]) async {
    await Modular.to.pushNamed(
      RewardFormRoute(rewardId: reward?.id).path(),
    );
  }

  /// Opens the reward details screen.
  Future<void> _openView(Reward reward) async {
    await Modular.to.pushNamed(
      RewardViewRoute(rewardId: reward.id).path(),
    );
  }

  /// The action dialog for a reward.
  Future<void> _openActions(Reward reward) async {
    final action = await showActionsDialog<_RewardAction>(
      context,
      actions: [
        DialogAction(
          label: 'common.edit'.tr(),
          icon: Icons.edit_outlined,
          value: _RewardAction.edit,
        ),
        DialogAction(
          label: 'common.delete'.tr(),
          icon: Icons.delete_outline,
          destructive: true,
          value: _RewardAction.delete,
        ),
      ],
    );
    if (action == null || !mounted) return;

    switch (action) {
      case _RewardAction.edit:
        await _openForm(reward);
      case _RewardAction.delete:
        final ok = await _cubit.delete(reward.id);
        if (!mounted) return;
        if (ok) {
          AppNotice.success('rewards.deleted'.tr());
        } else {
          _showError();
        }
    }
  }

  /// Shows the last error text — the one the server returned (`detail`).
  void _showError() {
    final error = _cubit.takeError();
    if (error != null) AppNotice.error(error);
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'rewards.titlePlural'.tr(),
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
                title: 'common.unknownError'.tr(),
                subtitle: message,
                actionLabel: 'common.retry'.tr(),
                onAction: _cubit.load,
              ),
            RewardReady(:final rewards) => rewards.isEmpty
                ? AppMessage(
                    icon: Icons.card_giftcard,
                    title: 'rewards.empty'.tr(),
                  )
                : RefreshIndicator(
                    onRefresh: _cubit.load,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      itemCount: rewards.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) => _RewardCard(
                        reward: rewards[index],
                        onOpen: () => _openView(rewards[index]),
                        onActions: () => _openActions(rewards[index]),
                      ),
                    ),
                  ),
          },
        ),
      );
}

/// What was chosen in the action dialog.
enum _RewardAction { edit, delete }

/// A single reward card: the name (a tap opens details) and the action
/// icon.
class _RewardCard extends StatelessWidget {
  const _RewardCard({
    required this.reward,
    required this.onOpen,
    required this.onActions,
  });

  final Reward reward;

  /// A tap on the name opens the details screen.
  final VoidCallback onOpen;

  /// The icon opens the action dialog.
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
            Icon(Icons.card_giftcard, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              // The whole name area is the target that opens details.
              child: InkWell(
                onTap: onOpen,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  // Rebuilds itself when a key password is entered.
                  child: DecipheredText(
                    value: reward.name,
                    style: theme.textTheme.titleSmall,
                    emptyText: 'rewards.byId'.tr(args: ['${reward.id}']),
                  ),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              tooltip: 'common.edit'.tr(),
              onPressed: onActions,
            ),
          ],
        ),
      ),
    );
  }
}
