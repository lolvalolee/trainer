import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/point_record_repository.dart';
import '../../../../data/repositories/reward_point_price_repository.dart';
import '../../../../domain/models/localized_value.dart';
import '../../../../domain/models/reward.dart';
import '../../../../domain/models/reward_point_price.dart';
import '../../../../widgets/app_core/actions_dialog.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/deciphered_text.dart';
import '../../cubits/reward_cubit.dart';
import '../../../point_type_module/cubits/point_type_cubit.dart';
import '../../cubits/reward_point_price_cubit.dart';
import '../../reward_routes_config.dart';
import 'reward_price_form_screen.dart';

/// The reward details screen (`GET /api/reward/`).
///
/// The decrypted name is on top, tabs below it. There is one tab so far —
/// prices: the reward's price list (`?reward=<id>`), with an action icon on
/// every row for editing and deleting, and a "add" button on the tab.
class RewardViewScreen extends StatefulWidget {
  const RewardViewScreen({super.key, required this.rewardId});

  final int rewardId;

  @override
  State<RewardViewScreen> createState() => _RewardViewScreenState();
}

class _RewardViewScreenState extends State<RewardViewScreen> {
  final RewardCubit _cubit = Modular.get<RewardCubit>();
  final PointTypeCubit _pointTypes = Modular.get<PointTypeCubit>();

  /// The price cubit — its own per screen and per reward.
  late final RewardPointPriceCubit _pricesCubit = RewardPointPriceCubit(
    repository: Modular.get<RewardPointPriceRepository>(),
    records: Modular.get<PointRecordRepository>(),
    rewardId: widget.rewardId,
  );

  @override
  void initState() {
    super.initState();
    // A direct navigation (a reload, for example) may open the screen before
    // the list is loaded — then it is pulled here.
    if (_cubit.state is! RewardReady) _cubit.load();
    // The type list is needed to show a type name next to every price.
    if (_pointTypes.state is! PointTypeReady) _pointTypes.load();
    _pricesCubit.load();
  }

  @override
  void dispose() {
    _pricesCubit.close();
    super.dispose();
  }

  /// Opens the price form: without [price] it creates, with it it edits.
  Future<void> _openPriceForm([RewardPointPrice? price]) async {
    await Modular.to.pushNamed(
      RewardPriceFormRoute(rewardId: widget.rewardId, price: price).path(),
      arguments: RewardPriceFormArgs(pricesCubit: _pricesCubit, price: price),
    );
    if (!mounted) return;
    await _pricesCubit.load();
  }

  /// Opens the claim form (one amount field, prefilled from the price).
  Future<void> _openClaim(RewardPointPrice price) async {
    await Modular.to.pushNamed(
      RewardClaimRoute(rewardId: widget.rewardId, price: price).path(),
      arguments: RewardPriceFormArgs(pricesCubit: _pricesCubit, price: price),
    );
    if (!mounted) return;
    // A claim may have changed the prices on the server — reload the list.
    await _pricesCubit.load();
  }

  /// The action dialog for a price.
  Future<void> _openPriceActions(RewardPointPrice price) async {
    final action = await showActionsDialog<_PriceAction>(
      context,
      actions: [
        DialogAction(
          label: 'rewards.claim'.tr(),
          icon: Icons.shopping_cart_outlined,
          value: _PriceAction.claim,
        ),
        DialogAction(
          label: 'common.edit'.tr(),
          icon: Icons.edit_outlined,
          value: _PriceAction.edit,
        ),
        DialogAction(
          label: 'common.delete'.tr(),
          icon: Icons.delete_outline,
          destructive: true,
          value: _PriceAction.delete,
        ),
      ],
    );
    if (action == null || !mounted) return;

    switch (action) {
      case _PriceAction.claim:
        await _openClaim(price);
      case _PriceAction.edit:
        await _openPriceForm(price);
      case _PriceAction.delete:
        final ok = await _pricesCubit.delete(price.id);
        if (!mounted) return;
        if (ok) {
          AppNotice.success('rewards.priceDeleted'.tr());
        } else {
          final error = _pricesCubit.takeError();
          if (error != null) AppNotice.error(error);
        }
    }
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 1,
        child: AppPage(
          title: 'rewards.title'.tr(),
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
              RewardReady() => _body(_cubit.findById(widget.rewardId)),
            },
          ),
        ),
      );

  /// The screen body. `null` means there is no reward with that id (it was
  /// deleted, for instance).
  Widget _body(Reward? reward) {
    if (reward == null) {
      return AppMessage(
        icon: Icons.search_off,
        title: 'rewards.notFound'.tr(),
      );
    }

    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The name is on top, above the tabs.
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: DecipheredText(
            value: reward.name,
            style: theme.textTheme.headlineSmall,
            emptyText: 'Reward #${reward.id}',
          ),
        ),
        // The tabs sit under the name. One so far: prices.
        TabBar(
          tabs: [Tab(text: 'rewards.pricesTab'.tr())],
        ),
        Expanded(
          child: TabBarView(
            children: [
              _PricesTab(
                cubit: _pricesCubit,
                pointTypes: _pointTypes,
                onAdd: _openPriceForm,
                onActions: _openPriceActions,
              ),
            ],
          ),
        ),
      ],
    );
  }

}

/// What was chosen in the price action dialog.
enum _PriceAction { claim, edit, delete }

/// The prices tab: an "add" button and the reward's price list.
class _PricesTab extends StatelessWidget {
  const _PricesTab({
    required this.cubit,
    required this.pointTypes,
    required this.onAdd,
    required this.onActions,
  });

  final RewardPointPriceCubit cubit;

  /// The point type list — the type name for a price row comes from it.
  final PointTypeCubit pointTypes;
  final VoidCallback onAdd;
  final ValueChanged<RewardPointPrice> onActions;

  @override
  Widget build(BuildContext context) => BlocBuilder<RewardPointPriceCubit,
      RewardPointPriceState>(
    bloc: cubit,
    builder: (context, state) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: Text('common.add'.tr()),
            ),
          ),
        ),
        Expanded(
          child: switch (state) {
            RewardPointPriceLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
            RewardPointPriceFailed(:final message) => AppMessage(
              icon: Icons.error_outline,
              title: 'common.unknownError'.tr(),
              subtitle: message,
              actionLabel: 'common.retry'.tr(),
              onAction: cubit.load,
            ),
            RewardPointPriceReady(:final prices) => prices.isEmpty
                ? AppMessage(
                    icon: Icons.price_change_outlined,
                    title: 'rewards.pricesEmpty'.tr(),
                  )
                : RefreshIndicator(
                    onRefresh: cubit.load,
                    child: ListView.separated(
                      padding: const EdgeInsets.only(bottom: 16),
                      itemCount: prices.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) => _PriceCard(
                        price: prices[index],
                        pointTypes: pointTypes,
                        onActions: () => onActions(prices[index]),
                      ),
                    ),
                  ),
          },
        ),
      ],
    ),
  );
}

/// A price row: the point type, the amount and the action icon.
class _PriceCard extends StatelessWidget {
  const _PriceCard({
    required this.price,
    required this.pointTypes,
    required this.onActions,
  });

  final RewardPointPrice price;
  final PointTypeCubit pointTypes;
  final VoidCallback onActions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
        child: Row(
          children: [
            Icon(Icons.price_change_outlined, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // The type name comes from the point type list, not from the
                  // price: the price carries only `id` (even when the server
                  // expands the object).
                  BlocBuilder<PointTypeCubit, PointTypeState>(
                    bloc: pointTypes,
                    builder: (context, state) => _TypeLabel(
                      label: _typeLabel(state),
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  Text(
                    'Price: ${price.price ?? '—'}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                ],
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


  /// The point type name: from the point type list, when loaded.
  /// A `LocalizedValue` (the type name) or a ready placeholder string.
  Object _typeLabel(PointTypeState state) {
    final id = price.pointTypeId;
    if (id == null) return 'Type not specified';
    if (state is! PointTypeReady) return 'Type #$id';

    for (final type in state.pointTypes) {
      if (type.id == id) return type.name;
    }
    return 'Type #$id';
  }
}

/// The point type name: encrypted ([LocalizedValue]) or an already-built string.
///
/// The type may be not loaded or deleted — then `type #id` is shown, and that is
/// a plain string rather than a model value.
class _TypeLabel extends StatelessWidget {
  const _TypeLabel({required this.label, this.style});

  final Object label;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final value = label;
    if (value is LocalizedValue) {
      return DecipheredText(value: value, style: style);
    }
    return Text('$value', style: style);
  }
}
