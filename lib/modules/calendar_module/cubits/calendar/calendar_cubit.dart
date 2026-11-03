import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/current_event_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/event.dart';
import '../../../../utils/timezone_iso.dart';

part 'calendar_state.dart';

/// Стан екрана «Календар».
///
/// Тримає події завантаженого діапазону (день / тиждень / місяць) і не знає,
/// як їх малювати: віджет сам кладе їх у `EventController` пакета
/// `calendar_view`. Вантажиться рівно видимий діапазон, не вся історія.
class CalendarCubit extends Cubit<CalendarState> {
  CalendarCubit({
    required CurrentEventRepository repository,
  })  : _repository = repository,
        super(const CalendarLoading());

  final CurrentEventRepository _repository;

  /// Діапазон, який завантажений зараз (початок включно, кінець — ні).
  DateTimeRange _loadedRange = _todayRange();

  /// Захист від паралельних запитів (швидкі свайпи між тижнями/місяцями).
  bool _loading = false;

  /// Завантажує події діапазону [from]…[until].
  ///
  /// [timezone] — зона профілю: межі діапазону йдуть саме з її офсетом,
  /// інакше події на межі дня/тижня поїдуть на години.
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

  /// Перезавантажує той самий діапазон, що й минулого разу.
  Future<void> reload({String? timezone}) {
    final range = _loadedRange;
    return loadRange(range.start, range.end, timezone: timezone);
  }

  /// Діапазон «сьогодні о 00:00» — «завтра о 00:00».
  static DateTimeRange _todayRange() {
    final now = DateTime.now();
    return DateTimeRange(
      start: DateTime(now.year, now.month, now.day),
      end: DateTime(now.year, now.month, now.day + 1),
    );
  }
}
