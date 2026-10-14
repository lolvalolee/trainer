import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/content_type_repository.dart';
import '../../../../data/repositories/habit_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/condition.dart';
import '../../../../domain/models/habit.dart';

part 'habit_detail_state.dart';

/// Стан екрана деталей привычки.
///
/// Кубіт самодостатній: отримує id і тягне саму привычку окремим запитом, а
/// також її умови (`/api/condition/` з фільтром за `object_id` +
/// `content_type`). `content_type` привычки беремо зі спільного довідника за
/// [Habit.verboseName]. Екран не знає, звідки беруться дані, — лише малює стан.
class HabitDetailCubit extends Cubit<HabitDetailState> {
  HabitDetailCubit({
    required HabitRepository repository,
    required ContentTypeRepository contentTypes,
  })  : _repository = repository,
        _contentTypes = contentTypes,
        super(const HabitDetailLoading());

  final HabitRepository _repository;
  final ContentTypeRepository _contentTypes;

  Future<void> load(int id) async {
    emit(const HabitDetailLoading());
    try {
      final habit = await _repository.fetchHabit(id);
      if (isClosed) return;
      emit(HabitDetailReady(habit));
    } on AuthApiException catch (e) {
      if (!isClosed) emit(HabitDetailFailed(e.message));
      return;
    } on StateError catch (e) {
      if (!isClosed) emit(HabitDetailFailed(e.message));
      return;
    }
    await loadConditions(id);
  }

  /// Тягне умови для привычки [id]. Стан умов — окремо від самої привычки:
  /// невдача тут не має ховати вже завантажений екран.
  Future<void> loadConditions(int id) async {
    final current = state;
    if (current is! HabitDetailReady) return;
    emit(current.copyWith(conditions: const HabitConditionsLoading()));

    final contentType = _contentTypes.idByName(Habit.verboseName);
    if (contentType == null) {
      // Довідник не завантажено або типу немає — умов не показати.
      if (!isClosed) _emitConditions(const HabitConditionsFailed(''));
      return;
    }

    try {
      final conditions = await _repository.fetchConditions(
        objectId: id,
        contentType: contentType,
      );
      if (isClosed) return;
      _emitConditions(HabitConditionsReady(conditions));
    } on AuthApiException catch (e) {
      if (!isClosed) _emitConditions(HabitConditionsFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed) _emitConditions(HabitConditionsFailed(e.message));
    }
  }

  /// Кладе стан умов у поточний `HabitDetailReady`, якщо екран ще на місці.
  void _emitConditions(HabitConditionsState conditions) {
    final current = state;
    if (current is HabitDetailReady) {
      emit(current.copyWith(conditions: conditions));
    }
  }

  /// Створює умову для привычки [objectId] і перечитує список умов.
  ///
  /// Секція — завжди `SECTION_HABIT`, `content_type` беремо зі спільного
  /// довідника. Повертає `true` при успіху.
  Future<bool> createCondition({
    required int objectId,
    required String caseValue,
    required String action,
    Map<String, dynamic>? extraData,
  }) async {
    final contentType = _contentTypes.idByName(Habit.verboseName);
    if (contentType == null) {
      if (!isClosed) _emitConditions(const HabitConditionsFailed(''));
      return false;
    }
    try {
      await _repository.createCondition(
        section: ConditionSection.habit,
        objectId: objectId,
        contentType: contentType,
        caseValue: caseValue,
        action: action,
        extraData: extraData,
      );
    } on AuthApiException catch (e) {
      if (!isClosed) _emitConditions(HabitConditionsFailed(e.message));
      return false;
    } on StateError catch (e) {
      if (!isClosed) _emitConditions(HabitConditionsFailed(e.message));
      return false;
    }
    await loadConditions(objectId);
    return true;
  }
}

