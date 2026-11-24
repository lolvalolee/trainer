import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/current_event_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/event.dart';
import '../../../../utils/timezone_iso.dart';

part 'current_events_state.dart';

/// The state of the current events list on the dashboard.
///
/// It only pulls the list from the repository and turns the result into state.
class CurrentEventsCubit extends Cubit<CurrentEventsState> {
  CurrentEventsCubit({required CurrentEventRepository repository})
      : _repository = repository,
        super(const CurrentEventsLoading());

  final CurrentEventRepository _repository;

  Future<void> load() async {
    emit(const CurrentEventsLoading());
    try {
      final events = await _repository.fetchEvents();
      if (isClosed) return;
      emit(CurrentEventsReady(events));
    } on AuthApiException catch (e) {
      if (!isClosed) emit(CurrentEventsFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed) emit(CurrentEventsFailed(e.message));
    }
  }

  /// Finishes the event [id] at the current time. `true` on success.
  ///
  /// [timezone] is the profile timezone; it builds `end` with the offset.
  Future<bool> endNow({required int id, String? timezone}) =>
      endAt(
        id: id,
        end: DateTime.now(),
        timezone: timezone,
      );

  /// Finishes the event [id] at the chosen [end]. `true` on success.
  ///
  /// On success the event is removed from the list (it is no longer current).
  Future<bool> endAt({
    required int id,
    required DateTime end,
    String? timezone,
  }) async {
    try {
      await _repository.endEvent(
        id: id,
        end: toIsoWithTimezone(end, timezone),
      );
    } on AuthApiException {
      return false;
    } on StateError {
      return false;
    }
    _removeLocally(id);
    return true;
  }

  /// Deletes the event [id]. `true` on success.
  Future<bool> delete(int id) async {
    try {
      await _repository.deleteEvent(id);
    } on AuthApiException {
      return false;
    } on StateError {
      return false;
    }
    _removeLocally(id);
    return true;
  }

  /// Removes the event from the list when it is already shown.
  void _removeLocally(int id) {
    final state = this.state;
    if (state is! CurrentEventsReady || isClosed) return;
    emit(
      CurrentEventsReady([
        for (final event in state.events)
          if (event.id != id) event,
      ]),
    );
  }
}
