import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/key_vault_repository.dart';
import '../../../../data/repositories/main_page_display_repository.dart';
import '../../../../domain/models/point_type.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../cubits/point_type_cubit.dart';
import '../../point_type_routes_config.dart';

/// Список типів нагород (`GET /api/point-type/`).
///
/// Кожен рядок: назва (шифроване поле), `total_amount` і шестерінка.
/// Шестерінка відкриває модальне вікно з трьома діями — «Редактировать»,
/// «Добавить на главную» і «Удалить». `total_amount` обчислює сервер — у формі
/// цього поля немає.
class PointTypeScreen extends StatefulWidget {
  const PointTypeScreen({super.key});

  @override
  State<PointTypeScreen> createState() => _PointTypeScreenState();
}

class _PointTypeScreenState extends State<PointTypeScreen> {
  final PointTypeCubit _cubit = Modular.get<PointTypeCubit>();
  final KeyVaultRepository _keyVault = Modular.get<KeyVaultRepository>();
  final MainPageDisplayRepository _mainPageDisplay =
      Modular.get<MainPageDisplayRepository>();

  @override
  void initState() {
    super.initState();
    _cubit.load();
  }

  /// Відкриває форму створення або редагування ([pointType] порожній —
  /// створення). Список перечитує кубіт після збереження.
  Future<void> _openForm([PointType? pointType]) async {
    await Modular.to.pushNamed(
      PointTypeFormRoute(pointTypeId: pointType?.id).path(),
    );
  }

  /// Додає тип нагороди [pointType] на головну
  /// (`POST /api/dashboard/assign/`).
  Future<void> _assign(PointType pointType) async {
    try {
      final ok = await _mainPageDisplay.assignByName(
        contentTypeName: PointType.verboseName,
        objectId: pointType.id,
      );
      if (!mounted) return;
      if (ok) {
        AppNotice.success('Додано на головну');
      } else {
        AppNotice.error('Не вдалося визначити тип нагороди');
      }
    } catch (_) {
      if (!mounted) return;
      AppNotice.error('common.unknownError'.tr());
    }
  }

  /// Модальне вікно дій над типом нагороди.
  Future<void> _openActions(PointType pointType) async {
    final action = await showDialog<_PointTypeAction>(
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
                onTap: () =>
                    Navigator.of(context).pop(_PointTypeAction.edit),
              ),
              ListTile(
                leading: const Icon(Icons.dashboard_customize_outlined),
                title: const Text('Добавить на главную'),
                onTap: () =>
                    Navigator.of(context).pop(_PointTypeAction.assign),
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
                    Navigator.of(context).pop(_PointTypeAction.delete),
              ),
            ],
          ),
        );
      },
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
          AppNotice.success('Тип награди удалён');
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
        title: 'Point type',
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
                title: 'Помилка',
                subtitle: message,
                actionLabel: 'Повторити',
                onAction: _cubit.load,
              ),
            PointTypeReady(:final pointTypes) => pointTypes.isEmpty
                ? const AppMessage(
                    icon: Icons.card_giftcard,
                    title: 'Типів нагород поки немає',
                  )
                : RefreshIndicator(
                    onRefresh: _cubit.load,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      itemCount: pointTypes.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) => _PointTypeCard(
                        pointType: pointTypes[index],
                        passwordFor: _keyVault.passwordFor,
                        onActions: () => _openActions(pointTypes[index]),
                      ),
                    ),
                  ),
          },
        ),
      );
}

/// Що вибрали в модальному вікні дій.
enum _PointTypeAction { edit, assign, delete }

/// Картка одного типу нагороди: назва, залишок балів і шестерінка.
class _PointTypeCard extends StatelessWidget {
  const _PointTypeCard({
    required this.pointType,
    required this.passwordFor,
    required this.onActions,
  });

  final PointType pointType;

  /// Пароль ключа за назвою — для розшифровки [PointType.name].
  final String? Function(String name) passwordFor;

  final VoidCallback onActions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = pointType.name.deciphered(passwordFor).trim();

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
                  Text(
                    title.isEmpty ? 'Тип #${pointType.id}' : title,
                    style: theme.textTheme.titleSmall,
                  ),
                  // `total_amount` рахує сервер; поки не порахував — прочерк.
                  Text(
                    'Залишок: ${pointType.totalAmount ?? '—'}',
                    style: theme.textTheme.bodySmall,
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
}
