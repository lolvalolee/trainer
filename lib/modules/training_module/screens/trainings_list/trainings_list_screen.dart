import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/related_object.dart';
import '../../../../domain/models/training.dart';
import '../../../../resources/constants.dart';
import '../../../../widgets/app_core/app_button.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../notes_module/notes_routes_config.dart';
import '../../cubits/training/training_cubit.dart';
import '../../training_routes_config.dart';

/// Екран списку тренувань.
///
/// Раніше цей список жив на dashboard — тепер винесений окремо, а вхід сюди
/// з бокового меню. Тягне стан із [TrainingCubit] і малює картки.
class TrainingsListScreen extends StatefulWidget {
  const TrainingsListScreen({super.key});

  @override
  State<TrainingsListScreen> createState() => _TrainingsListScreenState();
}

class _TrainingsListScreenState extends State<TrainingsListScreen> {
  final TrainingCubit _trainings = Modular.get<TrainingCubit>();

  @override
  void initState() {
    super.initState();
    // Вантажимо лише якщо даних ще немає. Після створення тренування
    // `TrainingCubit.add` уже перечитав список (стан `Ready`) — тоді повторний
    // запит зайвий і давав дубль при переході на цей екран.
    if (_trainings.state is! TrainingReady) _trainings.load();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'training.listTitle'.tr(),
        child: Column(
          children: [
            const SizedBox(height: 16),
            AppButton(
              label: 'dashboard.addTraining'.tr(),
              onPressed: () =>
                  Modular.to.pushNamed(TrainingCreateRoute().path()),
            ),
            const SizedBox(height: 16),
            const Expanded(child: _TrainingsList()),
          ],
        ),
      );
}

/// Список тренувань: тягне стан із [TrainingCubit] і малює картки.
class _TrainingsList extends StatelessWidget {
  const _TrainingsList();

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<TrainingCubit, TrainingState>(
        bloc: Modular.get<TrainingCubit>(),
        builder: (context, state) => switch (state) {
          TrainingLoading() => const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            ),
          TrainingFailed(:final message) => Text(message),
          TrainingReady(:final trainings) => trainings.isEmpty
              ? Text('dashboard.noTrainings'.tr())
              : ListView(
                  children: [
                    for (final training in trainings)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _TrainingCard(training),
                      ),
                  ],
                ),
        },
      );
}

/// Картка одного тренування. Клік веде на екран деталей, кнопка — на форму
/// створення коментаря з привʼязкою до цього тренування.
class _TrainingCard extends StatelessWidget {
  const _TrainingCard(this.training);

  final Training training;

  /// Текст заголовка. Локалізація живе тут, а не в моделі: модель не має
  /// доступу до `context`, тому повертає лише «сирі» дані, а переклад робить UI.
  String get _title {
    if (training.hasEventTitle) return training.event!.title.text;
    return 'dashboard.todoTrainingName'.tr();
  }

  /// Відкриває форму коментаря, привʼязаного до цього тренування.
  void _comment(BuildContext context) {
    Modular.to.pushNamed(
      NoteCreateRoute().path(),
      arguments: RelatedObject(
        title: _title,
        objectId: training.id,
        contentTypeName: Training.verboseName,
      ),
    );
  }

  /// Модальне вікно дій над тренуванням (шестерёнка). Поки там лише коментар.
  Future<void> _openActions(BuildContext context) async {
    final theme = Theme.of(context);
    final action = await showDialog<_TrainingAction>(
      context: context,
      builder: (context) => AlertDialog(
        contentPadding: const EdgeInsets.symmetric(vertical: 8),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                Icons.comment_outlined,
                color: theme.colorScheme.primary,
              ),
              title: Text('notes.comment'.tr()),
              onTap: () => Navigator.of(context).pop(_TrainingAction.comment),
            ),
          ],
        ),
      ),
    );
    if (action == null || !context.mounted) return;

    switch (action) {
      case _TrainingAction.comment:
        _comment(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(cardRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(cardRadius),
        onTap: () =>
            Modular.to.pushNamed(TrainingDetailRoute(training.id).path()),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(_title, style: theme.textTheme.bodyMedium),
              ),
              IconButton(
                icon: const Icon(Icons.settings_outlined),
                tooltip: 'Настройки',
                onPressed: () => _openActions(context),
              ),
              Icon(Icons.chevron_right, color: theme.colorScheme.outline),
            ],
          ),
        ),
      ),
    );
  }
}

/// Дії над тренуванням з модального вікна (шестерёнка).
enum _TrainingAction { comment }
