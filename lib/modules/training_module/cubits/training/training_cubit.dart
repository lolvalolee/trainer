import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/training_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/training.dart';

part 'training_state.dart';

/// Стан списку тренувань.
///
/// Грузиться тим, хто його відкрив (зараз — dashboard). Сам нічого не вирішує
/// про UI: тягне дані й перекладає результат у стан.
class TrainingCubit extends Cubit<TrainingState> {
  TrainingCubit({required TrainingRepository repository})
      : _repository = repository,
        super(const TrainingLoading());

  final TrainingRepository _repository;

  Future<void> load() async {
    emit(const TrainingLoading());
    try {
      final trainings = await _repository.fetchTrainings();
      if (isClosed) return;
      emit(TrainingReady(trainings));
    } on AuthApiException catch (e) {
      if (!isClosed) emit(TrainingFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed) emit(TrainingFailed(e.message));
    }
  }

  /// Створює тренування і перечитує список. Повертає `true` при успіху.
  Future<bool> add({
    required List<Map<String, dynamic>> exercises,
    required Map<String, dynamic>? event,
    required Map<String, dynamic>? mainPageDisplay,
  }) async {
    try {
      await _repository.createTraining(
        exercises: exercises,
        event: event,
        mainPageDisplay: mainPageDisplay,
      );
    } on AuthApiException catch (e) {
      if (!isClosed) emit(TrainingFailed(e.message));
      return false;
    } on StateError catch (e) {
      if (!isClosed) emit(TrainingFailed(e.message));
      return false;
    }
    await load();
    return true;
  }
}
