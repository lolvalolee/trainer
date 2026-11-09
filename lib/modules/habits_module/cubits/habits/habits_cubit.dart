import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/habit_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/habit.dart';
import '../../../../utils/timezone_iso.dart';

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
    await _fetch(showLoading: true);
  }

  /// Тихо перечитує список: без [HabitsLoading] і без [HabitsFailed].
  ///
  /// Потрібен при повторному відкритті екрана: кубіт — singleton, тож у стані
  /// уже лежить попередня копія. Показуємо її одразу, а свіжу підміняємо, коли
  /// прийде відповідь. Помилку не показуємо: краще лишити старі дані, ніж
  /// сховати їх за екраном помилки.
  Future<void> refresh() => _fetch(showLoading: false);

  /// Спільний запит для [load] і [refresh].
  Future<void> _fetch({required bool showLoading}) async {
    if (showLoading) emit(const HabitsLoading());
    try {
      final habits = await _repository.fetchHabits();
      if (isClosed) return;
      emit(HabitsReady(habits));
    } on AuthApiException catch (e) {
      if (!isClosed && showLoading) emit(HabitsFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed && showLoading) emit(HabitsFailed(e.message));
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

  /// Надсилає звіт про виконання привычки [id] зі статусом [status].
  ///
  /// [timezone] — назва зони профілю (напр. `Europe/Kyiv`): нею формуємо дату
  /// з офсетом, який чекає сервер. Повертає `true` при успіху; список не
  /// перечитуємо, бо звіт не змінює самі привычки.
  Future<bool> report({
    required int id,
    required HabitReportStatus status,
    String? timezone,
  }) async {
    try {
      await _repository.report(
        id: id,
        date: toIsoWithTimezone(DateTime.now(), timezone),
        status: status.wireValue,
      );
      return true;
    } on AuthApiException catch (e) {
      if (!isClosed) emit(HabitsFailed(e.message));
      return false;
    } on StateError catch (e) {
      if (!isClosed) emit(HabitsFailed(e.message));
      return false;
    }
  }
}
