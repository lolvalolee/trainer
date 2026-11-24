part of 'calendar_cubit.dart';

/// `sealed` — the compiler checks that a `switch` handles every state.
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

  /// The events of the loaded range — as they came from the server.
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
