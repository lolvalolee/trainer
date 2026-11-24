part of 'current_events_cubit.dart';

/// `sealed` — the compiler checks that a `switch` handles every state.
sealed class CurrentEventsState extends Equatable {
  const CurrentEventsState();

  @override
  List<Object?> get props => const [];
}

class CurrentEventsLoading extends CurrentEventsState {
  const CurrentEventsLoading();
}

class CurrentEventsReady extends CurrentEventsState {
  const CurrentEventsReady(this.events);

  final List<Event> events;

  @override
  List<Object?> get props => [events];
}

class CurrentEventsFailed extends CurrentEventsState {
  const CurrentEventsFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
