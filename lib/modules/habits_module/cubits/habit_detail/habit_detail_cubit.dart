import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/content_type_repository.dart';
import '../../../../data/repositories/habit_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/condition.dart';
import '../../../../domain/models/habit.dart';

part 'habit_detail_state.dart';

/// The state of the habit details screen.
///
/// The cubit is self-contained: it takes an id and pulls the habit itself with a
/// request of its own, together with its conditions (`/api/condition/` filtered
/// by `object_id` and `content_type`). The habit's `content_type` comes from the
/// shared reference by [Habit.verboseName]. The screen does not know where the
/// data comes from — it only draws the state.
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

  /// Pulls the conditions of the habit [id]. Their state is separate from the
  /// habit itself: a failure here must not hide an already loaded screen.
  Future<void> loadConditions(int id) async {
    final current = state;
    if (current is! HabitDetailReady) return;
    emit(current.copyWith(conditions: const HabitConditionsLoading()));

    final contentType = _contentTypes.idByName(Habit.verboseName);
    if (contentType == null) {
      // The reference is not loaded or has no such type — no conditions to
      // show.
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

  /// Puts the conditions state into the current `HabitDetailReady` when the
  /// screen is still there.
  void _emitConditions(HabitConditionsState conditions) {
    final current = state;
    if (current is HabitDetailReady) {
      emit(current.copyWith(conditions: conditions));
    }
  }

  /// Creates a condition for the habit [objectId] and reloads the condition
  /// list.
  ///
  /// The section is always `SECTION_HABIT`; `content_type` comes from the shared
  /// reference. Returns `true` on success.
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

