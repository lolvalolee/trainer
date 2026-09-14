import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/training_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/training.dart';

part 'training_detail_state.dart';

/// Стан екрана деталей тренування.
///
/// Кубіт самодостатній: отримує id і тягне саме це тренування окремим
/// запитом. Екран не знає, звідки беруться дані, — лише малює стан.
class TrainingDetailCubit extends Cubit<TrainingDetailState> {
  TrainingDetailCubit({required TrainingRepository repository})
      : _repository = repository,
        super(const TrainingDetailLoading());

  final TrainingRepository _repository;

  Future<void> load(int id) async {
    emit(const TrainingDetailLoading());
    await _reload(id);
  }

  /// Позначає вправу виконаною на сервері й перечитує тренування.
  ///
  /// Після `done` список змінюється (вправа стає виконаною), тож беремо свіжі
  /// дані замість ручного оновлення полів — джерело правди лишається сервер.
  /// Повертає `false`, якщо PATCH не вдався: стан не чіпаємо, щоб екран міг
  /// показати повідомлення й лишити користувача на тій самій вправі.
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

  /// Пропускає вправу: пише `skipped = 'on'` у `extra_data` і перечитує
  /// тренування. `done` при цьому не змінюється.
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
