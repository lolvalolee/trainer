import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/training.dart';
import '../../../../resources/constants.dart';
import '../../../../widgets/app_core/app_button.dart';
import '../../../../widgets/app_core/app_page.dart';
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
    // Список міг ще не завантажитись (його тягне цей екран) — оновлюємо.
    _trainings.load();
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

/// Картка одного тренування. Клік веде на екран деталей.
class _TrainingCard extends StatelessWidget {
  const _TrainingCard(this.training);

  final Training training;

  /// Текст заголовка. Локалізація живе тут, а не в моделі: модель не має
  /// доступу до `context`, тому повертає лише «сирі» дані, а переклад робить UI.
  String get _title {
    if (training.hasEventTitle) return training.event!.title.text;
    return 'dashboard.todoTrainingName'.tr();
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
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Text(_title, style: theme.textTheme.bodyMedium),
              ),
              Icon(Icons.chevron_right, color: theme.colorScheme.outline),
            ],
          ),
        ),
      ),
    );
  }
}
