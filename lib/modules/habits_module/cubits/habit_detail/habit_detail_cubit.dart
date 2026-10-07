import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/habit_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/habit.dart';

part 'habit_detail_state.dart';

/// Стан екрана деталей привычки.
///
/// Кубіт самодостатній: отримує id і тягне саму привычку окремим запитом.
/// Екран не знає, звідки беруться дані, — лише малює стан.
class HabitDetailCubit extends Cubit<HabitDetailState> {
  HabitDetailCubit({required HabitRepository repository})
      : _repository = repository,
        super(const HabitDetailLoading());

  final HabitRepository _repository;

  Future<void> load(int id) async {
    emit(const HabitDetailLoading());
    try {
      final habit = await _repository.fetchHabit(id);
      if (isClosed) return;
      emit(HabitDetailReady(habit));
    } on AuthApiException catch (e) {
      if (!isClosed) emit(HabitDetailFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed) emit(HabitDetailFailed(e.message));
    }
  }
}

