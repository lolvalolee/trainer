import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/user_exercise_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/user_exercise.dart';

part 'exercises_state.dart';

/// The state of the exercise list.
///
/// It keeps nothing extra: it pulls the list from the repository and turns the
/// result into a state. Other lists follow the same scheme.
class ExercisesCubit extends Cubit<ExercisesState> {
  ExercisesCubit({
    required UserExerciseRepository repository,
  })  : _repository = repository,
        super(const ExercisesLoading());

  final UserExerciseRepository _repository;

  Future<void> load() async {
    emit(const ExercisesLoading());
    await _fetch(showLoading: true);
  }

  /// Silently re-reads the list: without [ExercisesLoading] and without
  /// [ExercisesFailed].
  ///
  /// The cubit is a singleton, so when the screen is reopened the state
  /// already holds the list: it stays on screen and is swapped for the fresh
  /// one when the response arrives. No error is shown — keeping the old data
  /// is better.
  Future<void> refresh() => _fetch(showLoading: false);

  /// The shared request of [load] and [refresh].
  Future<void> _fetch({required bool showLoading}) async {
    if (showLoading) emit(const ExercisesLoading());
    try {
      final exercises = await _repository.fetchExercises();
      if (isClosed) return;
      emit(ExercisesReady(exercises));
    } on AuthApiException catch (e) {
      if (!isClosed && showLoading) emit(ExercisesFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed && showLoading) emit(ExercisesFailed(e.message));
    }
  }

  /// Creates an exercise and re-reads the list. Returns `true` on success.
  ///
  /// [value] is the name (already encrypted when needed), [keys] the names of
  /// the chosen keys (an empty list when no key was chosen).
  Future<bool> add({
    required String value,
    required List<String> keys,
    required Map<String, dynamic> extraData,
  }) {
    return _mutate(
      () => _repository.createExercise(
        value: value,
        keys: keys,
        extraData: extraData,
      ),
    );
  }

  /// Renames an exercise and re-reads the list.
  ///
  /// `PUT` is a full replacement, so the name is always sent: the new one
  /// ([value]), an emptied one ([clearName]) or the previous one ([keepName]).
  Future<bool> update({
    required int id,
    String? value,
    List<String>? keys,
    bool clearName = false,
    Map<String, dynamic>? keepName,
    required Map<String, dynamic> extraData,
  }) {
    return _mutate(
      () => _repository.updateExercise(
        id: id,
        value: value,
        keys: keys,
        clearName: clearName,
        keepName: keepName,
        extraData: extraData,
      ),
    );
  }

  /// Deletes an exercise and re-reads the list.
  Future<bool> remove(int id) {
    return _mutate(() => _repository.deleteExercise(id: id));
  }

  /// The shared wrapper of the mutating operations.
  ///
  /// It catches any error — a network one ([AuthApiException]) or a missing
  /// token ([StateError]) — so `false` always comes back instead of an
  /// unhandled exception escaping (otherwise the screen silently does
  /// nothing).
  Future<bool> _mutate(Future<void> Function() action) async {
    try {
      await action();
    } on AuthApiException catch (e) {
      if (!isClosed) emit(ExercisesFailed(e.message));
      return false;
    } on StateError catch (e) {
      if (!isClosed) emit(ExercisesFailed(e.message));
      return false;
    }
    await load();
    return true;
  }
}
