import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/habit_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/habit.dart';

part 'habits_state.dart';

/// Стан списку привычок.
///
/// Лише тягне список із репозиторію й перекладає результат у стан.
class HabitsCubit extends Cubit<HabitsState> {
  HabitsCubit({required HabitRepository repository})
      : _repository = repository,
        super(const HabitsLoading());

  final HabitRepository _repository;

  Future<void> load() async {
    emit(const HabitsLoading());
    try {
      final habits = await _repository.fetchHabits();
      if (isClosed) return;
      emit(HabitsReady(habits));
    } on AuthApiException catch (e) {
      if (!isClosed) emit(HabitsFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed) emit(HabitsFailed(e.message));
    }
  }

  /// Створює привычку і перечитує список. Повертає `true` при успіху.
  ///
  /// [value] — назва (за потреби вже зашифрована), [keys] — назви вибраних
  /// ключів (порожній список, якщо ключів не вибрано). [countPerDay] — скільки
  /// разів на день; `null`, якщо не задано.
  Future<bool> add({
    required String value,
    required List<String> keys,
    int? countPerDay,
  }) async {
    try {
      await _repository.createHabit(
        value: value,
        keys: keys,
        countPerDay: countPerDay,
      );
    } on AuthApiException catch (e) {
      if (!isClosed) emit(HabitsFailed(e.message));
      return false;
    } on StateError catch (e) {
      if (!isClosed) emit(HabitsFailed(e.message));
      return false;
    }
    await load();
    return true;
  }
}
