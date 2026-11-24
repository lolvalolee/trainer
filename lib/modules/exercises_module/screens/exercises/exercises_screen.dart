import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/user_exercise.dart';
import '../../../../resources/constants.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/deciphered_text.dart';
import '../../cubits/exercises/exercises_cubit.dart';
import '../../exercises_routes_config.dart';

/// The user's exercise list with full CRUD.
///
/// The screen only renders the state and opens the form. Creating and editing
/// live on a separate screen (`ExerciseFormScreen`); the list and deleting
/// stay here.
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

  /// Opens the form screen. Without [exercise] it creates, with it it edits.
  ///
  /// After coming back the list is re-read: the form may have added or changed
  /// a record.
  Future<void> _openForm([UserExercise? exercise]) async {
    await Modular.to.pushNamed(
      ExerciseFormRoute(exerciseId: exercise?.id).path(),
    );
    if (!mounted) return;
    await _cubit.load();
  }

  Future<void> _confirmDelete(UserExercise exercise) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('exercises.deleteTitle'.tr()),
        content:
            Text('exercises.deleteQuestion'.tr(args: [exercise.name.text])),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('common.cancel'.tr()),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('common.delete'.tr()),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final ok = await _cubit.remove(exercise.id);
    if (!ok) _showError();
  }

  void _showError() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('common.unknownError'.tr())),
    );
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'exercises.title'.tr(),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _openForm,
          icon: const Icon(Icons.add),
          label: Text('common.add'.tr()),
        ),
        child: BlocBuilder<ExercisesCubit, ExercisesState>(
          bloc: _cubit,
          builder: (context, state) => switch (state) {
            ExercisesLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
            ExercisesFailed(:final message) => Center(child: Text(message)),
            ExercisesReady(:final exercises) => _ExercisesList(
                exercises: exercises,
                onEdit: _openForm,
                onDelete: _confirmDelete,
              ),
          },
        ),
      );
}

/// The exercise list: a row with the name and the edit and delete buttons.
class _ExercisesList extends StatelessWidget {
  const _ExercisesList({
    required this.exercises,
    required this.onEdit,
    required this.onDelete,
  });

  final List<UserExercise> exercises;

  final ValueChanged<UserExercise> onEdit;
  final ValueChanged<UserExercise> onDelete;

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
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(cardRadius),
          ),
          child: Row(
            children: [
              Expanded(
                child: DecipheredText(
                  value: exercise.name,
                  style: theme.textTheme.bodyMedium,
                  emptyText: 'common.noName'.tr(),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                tooltip: 'common.edit'.tr(),
                onPressed: () => onEdit(exercise),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: 'common.delete'.tr(),
                color: theme.colorScheme.error,
                onPressed: () => onDelete(exercise),
              ),
            ],
          ),
        );
      },
    );
  }
}
