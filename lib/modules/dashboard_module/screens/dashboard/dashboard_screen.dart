import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/main_page_display_item.dart';
import '../../../../domain/models/training.dart';
import '../../../../resources/constants.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../core/auth_cubit.dart';
import '../../../encryption_keys_module/cubits/encryption_keys_cubit.dart';
import '../../../messages_module/cubits/messages/messages_cubit.dart';
import '../../../training_module/training_routes_config.dart';
import '../../cubits/main_page_display/main_page_display_cubit.dart';

/// Головний екран застосунку.
///
/// Показує закріплене «на головній» (`GET /api/main-page-display/`). Поки
/// підтримуємо лише тренування — інші типи пропускаємо (див. модель запису).
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final AuthCubit _auth = Modular.get<AuthCubit>();
  final EncryptionKeysCubit _keys = Modular.get<EncryptionKeysCubit>();
  final MessagesCubit _messages = Modular.get<MessagesCubit>();
  final MainPageDisplayCubit _mainPageDisplay =
      Modular.get<MainPageDisplayCubit>();

  @override
  void initState() {
    super.initState();
    // Профіль уже міг бути завантажений після входу — тоді не дублюємо запит.
    if (_auth.state.user == null) _auth.loadProfile();
    // Ключі потрібні іконці в панелі на всіх екранах — вантажимо одразу.
    _keys.load();
    // Непрочитані повідомлення — для бейджа в панелі на всіх екранах.
    _messages.load();
    // Закріплене на головній.
    _mainPageDisplay.load();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'dashboard.title'.tr(),
        child: BlocBuilder<MainPageDisplayCubit, MainPageDisplayState>(
          bloc: _mainPageDisplay,
          builder: (context, state) => switch (state) {
            MainPageDisplayLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
            MainPageDisplayFailed(:final message) => Center(
                child: Text(message),
              ),
            MainPageDisplayReady(:final items) => _itemsView(items),
          },
        ),
      );

  /// Список карток. Записи, які не вміємо показати (не тренування),
  /// відкидаємо — тож у списку лишаються готові тренування.
  Widget _itemsView(List<MainPageDisplayItem> items) {
    final trainings = [
      for (final item in items)
        if (item.toTraining() case final Training training?) training,
    ];

    if (trainings.isEmpty) {
      return Center(child: Text('dashboard.empty'.tr()));
    }

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      children: [
        for (final training in trainings)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _TrainingCard(title: training.title, id: training.id),
          ),
      ],
    );
  }
}

/// Картка одного тренування: лише заголовок, клік веде на екран деталей.
class _TrainingCard extends StatelessWidget {
  const _TrainingCard({required this.title, required this.id});

  final String title;
  final int id;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(cardRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(cardRadius),
        onTap: () => Modular.to.pushNamed(TrainingDetailRoute(id).path()),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Text(title, style: theme.textTheme.bodyMedium),
              ),
              Icon(Icons.chevron_right, color: theme.colorScheme.outline),
            ],
          ),
        ),
      ),
    );
  }
}
