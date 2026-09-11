import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/user_exercise_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/user_exercise.dart';

part 'exercises_state.dart';

/// Стан списку вправ.
///
/// Не зберігає нічого зайвого: лише тягне список із репозиторію й перекладає
/// результат у стан. Ту саму схему потім повторять інші списки.
class ExercisesCubit extends Cubit<ExercisesState> {
  ExercisesCubit({required UserExerciseRepository repository})
      : _repository = repository,
        super(const ExercisesLoading());

  final UserExerciseRepository _repository;

  Future<void> load() async {
    emit(const ExercisesLoading());
    try {
      final exercises = await _repository.fetchExercises();
      if (isClosed) return;
      emit(ExercisesReady(exercises));
    } on AuthApiException catch (e) {
      if (!isClosed) emit(ExercisesFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed) emit(ExercisesFailed(e.message));
    }
  }
}
