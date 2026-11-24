import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/current_event_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/event.dart';
import '../../../../utils/timezone_iso.dart';

part 'calendar_state.dart';

/// The state of the calendar screen.
///
/// Holds the events of the loaded range (day / week / month) and knows nothing
/// about drawing them: the widget puts them into the `calendar_view` package's
/// `EventController`. Exactly the visible range is loaded, not the whole
/// history.
class CalendarCubit extends Cubit<CalendarState> {
  CalendarCubit({
    required CurrentEventRepository repository,
  })  : _repository = repository,
        super(const CalendarLoading());

  final CurrentEventRepository _repository;

  /// The range loaded now (the start is inclusive, the end is not).
  DateTimeRange _loadedRange = _todayRange();

  /// A guard against concurrent requests (quick swipes between weeks and
  /// months).
  bool _loading = false;

  /// Loads the events of the [from]…[until] range.
  ///
  /// [timezone] is the profile timezone: the range bounds go out with its offset,
  /// otherwise events on a day or week boundary shift by hours.
  Future<void> loadRange(
    DateTime from,
    DateTime until, {
    String? timezone,
  }) async {
    if (_loading) return;
    _loading = true;
    _loadedRange = DateTimeRange(start: from, end: until);
    emit(const CalendarLoading());

    try {
      final events = await _repository.fetchEventsBetween(
        startFrom: toIsoWithTimezone(from, timezone),
        startBefore: toIsoWithTimezone(until, timezone),
      );
      if (isClosed) return;
      emit(CalendarReady(events));
    } on AuthApiException catch (e) {
      if (!isClosed) emit(CalendarFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed) emit(CalendarFailed(e.message));
    } finally {
      _loading = false;
    }
  }

  /// Reloads the same range as last time.
  Future<void> reload({String? timezone}) {
    final range = _loadedRange;
    return loadRange(range.start, range.end, timezone: timezone);
  }

  /// The range "today 00:00" … "tomorrow 00:00".
  static DateTimeRange _todayRange() {
    final now = DateTime.now();
    return DateTimeRange(
      start: DateTime(now.year, now.month, now.day),
      end: DateTime(now.year, now.month, now.day + 1),
    );
  }
}
