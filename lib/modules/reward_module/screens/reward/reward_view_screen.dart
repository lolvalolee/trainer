import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/key_vault_repository.dart';
import '../../../../data/repositories/point_record_repository.dart';
import '../../../../data/repositories/reward_point_price_repository.dart';
import '../../../../domain/models/reward.dart';
import '../../../../domain/models/reward_point_price.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/auth_problem_message.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../cubits/reward_cubit.dart';
import '../../../point_type_module/cubits/point_type_cubit.dart';
import '../../cubits/reward_point_price_cubit.dart';
import '../../reward_routes_config.dart';
import 'reward_price_form_screen.dart';

/// Екран перегляду нагороди (`GET /api/reward/`).
///
/// Зверху — назва (розшифрована), під нею таби. Поки таб один — «Цены»:
/// список цін нагороди (`?reward=<id>`), у кожного рядка шестерінка з
/// редагуванням і видаленням, у табі — кнопка «Додати».
class RewardViewScreen extends StatefulWidget {
  const RewardViewScreen({super.key, required this.rewardId});

  final int rewardId;

  @override
  State<RewardViewScreen> createState() => _RewardViewScreenState();
}

class _RewardViewScreenState extends State<RewardViewScreen> {
  final RewardCubit _cubit = Modular.get<RewardCubit>();
  final KeyVaultRepository _keyVault = Modular.get<KeyVaultRepository>();
  final PointTypeCubit _pointTypes = Modular.get<PointTypeCubit>();

  /// Кубіт цін — свій на кожен екран і на кожну нагороду.
  late final RewardPointPriceCubit _pricesCubit = RewardPointPriceCubit(
    repository: Modular.get<RewardPointPriceRepository>(),
    records: Modular.get<PointRecordRepository>(),
    rewardId: widget.rewardId,
  );

  @override
  void initState() {
    super.initState();
    // Прямий перехід за посиланням (напр. перезавантаження) може відкрити
    // екран, коли список ще не завантажено — тоді тягнемо його самі.
    if (_cubit.state is! RewardReady) _cubit.load();
    // Список типів потрібен, щоб показати назву типу біля кожної ціни.
    if (_pointTypes.state is! PointTypeReady) _pointTypes.load();
    _pricesCubit.load();
  }

  @override
  void dispose() {
    _pricesCubit.close();
    super.dispose();
  }

  /// Відкриває форму ціни: без [price] — створення, з ним — редагування.
  Future<void> _openPriceForm([RewardPointPrice? price]) async {
    await Modular.to.pushNamed(
      RewardPriceFormRoute(rewardId: widget.rewardId, price: price).path(),
      arguments: RewardPriceFormArgs(pricesCubit: _pricesCubit, price: price),
    );
    if (!mounted) return;
    await _pricesCubit.load();
  }

  /// Відкриває форму погашення (одне поле — сума, з передзаповненою ціною).
  Future<void> _openClaim(RewardPointPrice price) async {
    await Modular.to.pushNamed(
      RewardClaimRoute(rewardId: widget.rewardId, price: price).path(),
      arguments: RewardPriceFormArgs(pricesCubit: _pricesCubit, price: price),
    );
    if (!mounted) return;
    // Після погашення сервер міг змінити ціни — перечитуємо список.
    await _pricesCubit.load();
  }

  /// Модальне вікно дій над ціною.
  Future<void> _openPriceActions(RewardPointPrice price) async {
    final action = await showDialog<_PriceAction>(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        return AlertDialog(
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.shopping_cart_outlined),
                title: const Text('Получить награду'),
                onTap: () => Navigator.of(context).pop(_PriceAction.claim),
              ),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Редактировать'),
                onTap: () => Navigator.of(context).pop(_PriceAction.edit),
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
                onTap: () => Navigator.of(context).pop(_PriceAction.delete),
              ),
            ],
          ),
        );
      },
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
          AppNotice.success('Цена удалена');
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
          title: 'Нагорода',
          child: BlocBuilder<RewardCubit, RewardState>(
            bloc: _cubit,
            builder: (context, state) => switch (state) {
              RewardLoading() => const Center(
                  child: CircularProgressIndicator(),
                ),
              RewardFailed(:final message, :final isAuthProblem) =>
                  AuthProblemMessage(
                message: message,
                onRetry: _cubit.load,
                isAuthProblem: isAuthProblem,
              ),
              RewardReady() => _body(_cubit.findById(widget.rewardId)),
            },
          ),
        ),
      );

  /// Тіло екрана. `null` — нагороди за id немає (напр. її видалили).
  Widget _body(Reward? reward) {
    if (reward == null) {
      return const AppMessage(
        icon: Icons.search_off,
        title: 'Нагороду не знайдено',
      );
    }

    final theme = Theme.of(context);
    final title = reward.name.deciphered(_keyVault.passwordFor).trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Назва — зверху, над табами.
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Text(
            title.isEmpty ? 'Нагорода #${reward.id}' : title,
            style: theme.textTheme.headlineSmall,
          ),
        ),
        // Таби — під назвою. Поки один: «Цены».
        const TabBar(
          tabs: [Tab(text: 'Цены')],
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

/// Що вибрали в модальному вікні дій над ціною.
enum _PriceAction { claim, edit, delete }

/// Таб «Цены»: кнопка «Додати» і список цін нагороди.
class _PricesTab extends StatelessWidget {
  const _PricesTab({
    required this.cubit,
    required this.pointTypes,
    required this.onAdd,
    required this.onActions,
  });

  final RewardPointPriceCubit cubit;

  /// Список типів нагороди — звідти беремо назву для рядка ціни.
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
              label: const Text('Додати'),
            ),
          ),
        ),
        Expanded(
          child: switch (state) {
            RewardPointPriceLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
            RewardPointPriceFailed(:final message, :final isAuthProblem) =>
                AuthProblemMessage(
              message: message,
              onRetry: cubit.load,
              isAuthProblem: isAuthProblem,
            ),
            RewardPointPriceReady(:final prices) => prices.isEmpty
                ? const AppMessage(
                    icon: Icons.price_change_outlined,
                    title: 'Цін поки немає',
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

/// Рядок ціни: тип нагороди, сума і шестерінка.
class _PriceCard extends StatelessWidget {
  const _PriceCard({
    required this.price,
    required this.pointTypes,
    required this.onActions,
  });

  final RewardPointPrice price;
  final PointTypeCubit pointTypes;
  final VoidCallback onActions;

  KeyVaultRepository get _keyVault => Modular.get<KeyVaultRepository>();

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
                  // Назва типу — зі списку Point type, а не з ціни: у ціні
                  // приходить лише `id` (навіть коли сервер розгортає обʼєкт).
                  BlocBuilder<PointTypeCubit, PointTypeState>(
                    bloc: pointTypes,
                    builder: (context, state) => Text(
                      _typeLabel(state),
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  Text(
                    'Ціна: ${price.price ?? '—'}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                ],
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


  /// Назва типу нагороди: зі списку Point type, якщо він завантажений.
  String _typeLabel(PointTypeState state) {
    final id = price.pointTypeId;
    if (id == null) return 'Тип не вказано';
    if (state is! PointTypeReady) return 'Тип #$id';

    for (final type in state.pointTypes) {
      if (type.id != id) continue;
      final name = type.name.deciphered(_keyVault.passwordFor).trim();
      if (name.isEmpty || name == 'not decrypted') return 'Тип #$id';
      return name;
    }
    return 'Тип #$id';
  }
}
