import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/training_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/training.dart';

part 'training_detail_state.dart';

/// The state of the training details screen.
///
/// The cubit is self-contained: it takes an id and pulls exactly that training
/// with a request of its own. The screen does not know where the data comes
/// from — it only draws the state.
class TrainingDetailCubit extends Cubit<TrainingDetailState> {
  TrainingDetailCubit({required TrainingRepository repository})
      : _repository = repository,
        super(const TrainingDetailLoading());

  final TrainingRepository _repository;

  Future<void> load(int id) async {
    emit(const TrainingDetailLoading());
    await _reload(id);
  }

  /// Marks an exercise as done on the server and reloads the training.
  ///
  /// After `done` the list changes (the exercise becomes done), so fresh data
  /// is taken instead of updating the fields by hand — the server stays the
  /// source of truth. Returns `false` when the `PATCH` failed: the state is not
  /// touched, so the screen can show a message and leave the user on the same
  /// exercise.
  Future<bool> markDone(int trainingId, TrainingExercise exercise) async {
    try {
      await _repository.markExerciseDone(exercise);
      if (isClosed) return true;
      await _reload(trainingId);
      return true;
    } on AuthApiException {
      return false;
    } on StateError {
      return false;
    }
  }

  /// Skips an exercise: writes `skipped = 'on'` into `extra_data` and reloads
  /// the training. `done` is left as it was.
  Future<bool> markSkipped(int trainingId, TrainingExercise exercise) async {
    try {
      await _repository.markExerciseSkipped(exercise);
      if (isClosed) return true;
      await _reload(trainingId);
      return true;
    } on AuthApiException {
      return false;
    } on StateError {
      return false;
    }
  }

  Future<void> _reload(int id) async {
    try {
      final training = await _repository.fetchTraining(id);
      if (isClosed) return;
      emit(TrainingDetailReady(training));
    } on AuthApiException catch (e) {
      if (!isClosed) emit(TrainingDetailFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed) emit(TrainingDetailFailed(e.message));
    }
  }
}
