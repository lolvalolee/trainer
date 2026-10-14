part of 'regular_events_cubit.dart';

/// `sealed` — компілятор простежить, щоб `switch` обробив усі стани.
sealed class RegularEventsState extends Equatable {
  const RegularEventsState();

  @override
  List<Object?> get props => const [];
}

class RegularEventsLoading extends RegularEventsState {
  const RegularEventsLoading();
}

class RegularEventsReady extends RegularEventsState {
  const RegularEventsReady(this.events);

  final List<RegularEvent> events;

  @override
  List<Object?> get props => [events];
}

class RegularEventsFailed extends RegularEventsState {
  const RegularEventsFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
