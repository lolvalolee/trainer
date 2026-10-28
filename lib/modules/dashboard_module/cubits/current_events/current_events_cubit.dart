import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/current_event_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/event.dart';
import '../../../../utils/timezone_iso.dart';

part 'current_events_state.dart';

/// Стан списку поточних событий на головній.
///
/// Лише тягне список із репозиторію й перекладає результат у стан.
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

  /// Завершує событие [id] поточним часом. `true` при успіху.
  ///
  /// [timezone] — зона профілю, нею формуємо `end` з офсетом.
  Future<bool> endNow({required int id, String? timezone}) =>
      endAt(
        id: id,
        end: DateTime.now(),
        timezone: timezone,
      );

  /// Завершує событие [id] обраним часом [end]. `true` при успіху.
  ///
  /// Після успіху прибираємо событие зі списку (воно більше не поточне).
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

  /// Видаляє событие [id]. `true` при успіху.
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

  /// Прибирає событие зі списку, якщо він уже показаний.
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
