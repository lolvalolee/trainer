import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/training.dart';
import '../../../../resources/constants.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../cubits/training/training_detail_cubit.dart';

/// Деталі тренування: список вправ.
///
/// Екран знає лише id і делегує завантаження [TrainingDetailCubit] — той
/// робить окремий запит і віддає готове тренування.
class TrainingDetailScreen extends StatefulWidget {
  const TrainingDetailScreen({super.key, required this.trainingId});

  final int trainingId;

  @override
  State<TrainingDetailScreen> createState() => _TrainingDetailScreenState();
}

class _TrainingDetailScreenState extends State<TrainingDetailScreen> {
  final TrainingDetailCubit _cubit = Modular.get<TrainingDetailCubit>();

  @override
  void initState() {
    super.initState();
    _cubit.load(widget.trainingId);
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Тренування',
        child: BlocBuilder<TrainingDetailCubit, TrainingDetailState>(
          bloc: _cubit,
          builder: (context, state) => switch (state) {
            TrainingDetailLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
            TrainingDetailFailed(:final message) =>
              Center(child: Text(message)),
            TrainingDetailReady(:final training) => _ExercisesList(training),
          },
        ),
      );
}

class _ExercisesList extends StatelessWidget {
  const _ExercisesList(this.training);

  final Training training;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (training.exercises.isEmpty) {
      return const Center(child: Text('У цьому тренуванні немає вправ'));
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 16),
      itemCount: training.exercises.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = training.exercises[index];
        return Container(
          key: ValueKey(item.id),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(cardRadius),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  item.exercise.name.text.isEmpty
                      ? 'Без назви'
                      : item.exercise.name.text,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              Text(
                '${item.countDone}/${item.count}',
                style: theme.textTheme.labelSmall,
              ),
              if (item.done) ...[
                const SizedBox(width: 8),
                Icon(Icons.check, size: 18, color: theme.colorScheme.primary),
              ],
            ],
          ),
        );
      },
    );
  }
}
