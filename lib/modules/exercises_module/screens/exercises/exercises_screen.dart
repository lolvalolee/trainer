import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/user_exercise.dart';
import '../../../../resources/constants.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../cubits/exercises/exercises_cubit.dart';

/// Список вправ користувача.
///
/// Малює те, що каже стан, і більше нічого не вирішує: усе, що можна назвати
/// «логікою», лежить у [ExercisesCubit].
class ExercisesScreen extends StatefulWidget {
  const ExercisesScreen({super.key});

  @override
  State<ExercisesScreen> createState() => _ExercisesScreenState();
}

class _ExercisesScreenState extends State<ExercisesScreen> {
  final ExercisesCubit _cubit = Modular.get<ExercisesCubit>();

  @override
  void initState() {
    super.initState();
    _cubit.load();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'exercises.title'.tr(),
        child: BlocBuilder<ExercisesCubit, ExercisesState>(
          bloc: _cubit,
          builder: (context, state) => switch (state) {
            ExercisesLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
            ExercisesFailed(:final message) => Center(child: Text(message)),
            ExercisesReady(:final exercises) => _ExercisesList(exercises),
          },
        ),
      );
}

class _ExercisesList extends StatelessWidget {
  const _ExercisesList(this.exercises);

  final List<UserExercise> exercises;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (exercises.isEmpty) {
      return Center(child: Text('exercises.empty'.tr()));
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 16),
      itemCount: exercises.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final exercise = exercises[index];
        return Container(
          key: ValueKey(exercise.id),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(cardRadius),
          ),
          child: Text(
            exercise.name.text.isEmpty
                ? 'common.noName'.tr()
                : exercise.name.text,
            style: theme.textTheme.bodyMedium,
          ),
        );
      },
    );
  }
}

