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
