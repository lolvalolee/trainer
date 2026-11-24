import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/main_page_display_repository.dart';
import '../../../../domain/models/point_type.dart';
import '../../../../widgets/app_core/actions_dialog.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/deciphered_text.dart';
import '../../cubits/point_type_cubit.dart';
import '../../point_type_routes_config.dart';

/// The point type list (`GET /api/point-type/`).
///
/// Every row has a name (an encrypted field), `total_amount` and an action icon.
/// The icon opens an action dialog with three items: edit, add to the home page
/// and delete. `total_amount` is computed by the server — the form has no such
/// field.
class PointTypeScreen extends StatefulWidget {
  const PointTypeScreen({super.key});

  @override
  State<PointTypeScreen> createState() => _PointTypeScreenState();
}

class _PointTypeScreenState extends State<PointTypeScreen> {
  final PointTypeCubit _cubit = Modular.get<PointTypeCubit>();
  final MainPageDisplayRepository _mainPageDisplay =
      Modular.get<MainPageDisplayRepository>();

  @override
  void initState() {
    super.initState();
    _cubit.load();
  }

  /// Opens the create or edit form ([pointType] empty means create). The list is
  /// reloaded by the cubit after saving.
  Future<void> _openForm([PointType? pointType]) async {
    await Modular.to.pushNamed(
      PointTypeFormRoute(pointTypeId: pointType?.id).path(),
    );
  }

  /// Adds the point type [pointType] to the home page
  /// (`POST /api/dashboard/assign/`).
  Future<void> _assign(PointType pointType) async {
    try {
      await _mainPageDisplay.assignByName(
        contentTypeName: PointType.verboseName,
        objectId: pointType.id,
      );
      if (!mounted) return;
      AppNotice.success('dashboard.addedToHome'.tr());
    } catch (e) {
      if (!mounted) return;
      // The reason text (the server, or the type missing from the reference).
      AppNotice.error('$e'.replaceFirst('Bad state: ', ''));
    }
  }

  /// The action dialog for a point type.
  Future<void> _openActions(PointType pointType) async {
    final action = await showActionsDialog<_PointTypeAction>(
      context,
      actions: [
        DialogAction(
          label: 'common.edit'.tr(),
          icon: Icons.edit_outlined,
          value: _PointTypeAction.edit,
        ),
        DialogAction(
          label: 'dashboard.addToHome'.tr(),
          icon: Icons.dashboard_customize_outlined,
          value: _PointTypeAction.assign,
        ),
        DialogAction(
          label: 'common.delete'.tr(),
          icon: Icons.delete_outline,
          destructive: true,
          value: _PointTypeAction.delete,
        ),
      ],
    );
    if (action == null || !mounted) return;

    switch (action) {
      case _PointTypeAction.edit:
        await _openForm(pointType);
      case _PointTypeAction.assign:
        await _assign(pointType);
      case _PointTypeAction.delete:
        final ok = await _cubit.delete(pointType.id);
        if (!mounted) return;
        if (ok) {
          AppNotice.success('rewards.pointTypeDeleted'.tr());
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
        title: 'rewards.pointTypeTitle'.tr(),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _openForm,
          icon: const Icon(Icons.add),
          label: Text('common.add'.tr()),
        ),
        child: BlocBuilder<PointTypeCubit, PointTypeState>(
          bloc: _cubit,
          builder: (context, state) => switch (state) {
            PointTypeLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
            PointTypeFailed(:final message) => AppMessage(
                icon: Icons.error_outline,
                title: 'common.unknownError'.tr(),
                subtitle: message,
                actionLabel: 'common.retry'.tr(),
                onAction: _cubit.load,
              ),
            PointTypeReady(:final pointTypes) => pointTypes.isEmpty
                ? AppMessage(
                    icon: Icons.card_giftcard,
                    title: 'rewards.pointTypesEmpty'.tr(),
                  )
                : RefreshIndicator(
                    onRefresh: _cubit.load,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      itemCount: pointTypes.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) => _PointTypeCard(
                        pointType: pointTypes[index],
                        onActions: () => _openActions(pointTypes[index]),
                      ),
                    ),
                  ),
          },
        ),
      );
}

/// What was chosen in the action dialog.
enum _PointTypeAction { edit, assign, delete }

/// A single point type card: the name, the points left and the action icon.
class _PointTypeCard extends StatelessWidget {
  const _PointTypeCard({
    required this.pointType,
    required this.onActions,
  });

  final PointType pointType;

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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  DecipheredText(
                    value: pointType.name,
                    style: theme.textTheme.titleSmall,
                    emptyText:
                        'rewards.pointTypeById'.tr(args: ['${pointType.id}']),
                  ),
                  // `total_amount` is computed by the server; a dash until it
                  // has been computed.
                  Text(
                    'rewards.pointsLeft'
                    .tr(args: ['${pointType.totalAmount ?? '—'}']),
                    style: theme.textTheme.bodySmall,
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
}
