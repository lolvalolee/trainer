part of 'calendar_cubit.dart';

/// `sealed` — компілятор простежить, щоб `switch` обробив усі стани.
sealed class CalendarState extends Equatable {
  const CalendarState();

  @override
  List<Object?> get props => const [];
}

class CalendarLoading extends CalendarState {
  const CalendarLoading();
}

class CalendarReady extends CalendarState {
  const CalendarReady(this.events);

  /// Події завантаженого діапазону — як прийшли із сервера.
  final List<Event> events;

  @override
  List<Object?> get props => [events];
}

class CalendarFailed extends CalendarState {
  const CalendarFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
