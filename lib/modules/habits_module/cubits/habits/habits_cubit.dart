import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/habit_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/habit.dart';
import '../../../../utils/timezone_iso.dart';

part 'habits_state.dart';

/// The state of the habit list.
///
/// It only pulls the list from the repository and turns the result into state.
class HabitsCubit extends Cubit<HabitsState> {
  HabitsCubit({required HabitRepository repository})
      : _repository = repository,
        super(const HabitsLoading());

  final HabitRepository _repository;

  Future<void> load() async {
    emit(const HabitsLoading());
    await _fetch(showLoading: true);
  }

  /// Reloads the list silently: no [HabitsLoading], no [HabitsFailed].
  ///
  /// Needed when the screen is opened again: the cubit is a singleton, so the
  /// state already holds the previous copy. It is shown at once and swapped for
  /// the fresh one when the response arrives. The error is not shown: keeping
  /// the old data is better than hiding it behind an error screen.
  Future<void> refresh() => _fetch(showLoading: false);

  /// The shared request for [load] and [refresh].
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

  /// Creates a habit and reloads the list. Returns `true` on success.
  ///
  /// [value] is the name (already encrypted when needed), [keys] are the chosen
  /// key names (an empty list when no key is chosen). [countPerDay] is how many
  /// times a day; `null` when it is not set.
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

  /// Sends a report on the habit [id] with the status [status].
  ///
  /// [timezone] is the profile timezone name (e.g. `Europe/Kyiv`): it builds the
  /// date with the offset the server expects. Returns `true` on success; the
  /// list is not reloaded, because a report does not change the habits
  /// themselves.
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
