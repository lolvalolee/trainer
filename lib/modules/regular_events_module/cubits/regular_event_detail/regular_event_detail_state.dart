part of 'regular_event_detail_cubit.dart';

/// The state of a regular event's conditions (separate from the events, so a
/// failure here does not hide the tabs).
sealed class RegularEventConditionsState extends Equatable {
  const RegularEventConditionsState();

  @override
  List<Object?> get props => const [];
}

class RegularEventConditionsLoading extends RegularEventConditionsState {
  const RegularEventConditionsLoading();
}

class RegularEventConditionsReady extends RegularEventConditionsState {
  const RegularEventConditionsReady(this.conditions);

  final List<Condition> conditions;

  @override
  List<Object?> get props => [conditions];
}

class RegularEventConditionsFailed extends RegularEventConditionsState {
  const RegularEventConditionsFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

/// The state of the regular event details screen.
sealed class RegularEventDetailState extends Equatable {
  const RegularEventDetailState();

  @override
  List<Object?> get props => const [];
}

class RegularEventDetailLoading extends RegularEventDetailState {
  const RegularEventDetailLoading();
}

class RegularEventDetailReady extends RegularEventDetailState {
  const RegularEventDetailReady({
    this.events = const [],
    this.eventsError,
    this.conditions = const RegularEventConditionsLoading(),
  });

  /// The events attached to the regular event
  /// (`/api/event/?regular_event=`).
  final List<Event> events;

  /// The events loading error (`null` when everything is fine).
  final String? eventsError;

  /// The conditions state — for the second tab.
  final RegularEventConditionsState conditions;

  RegularEventDetailReady copyWith({
    List<Event>? events,
    String? eventsError,
    RegularEventConditionsState? conditions,
  }) =>
      RegularEventDetailReady(
        events: events ?? this.events,
        eventsError: eventsError,
        conditions: conditions ?? this.conditions,
      );

  @override
  List<Object?> get props => [events, eventsError, conditions];
}

class RegularEventDetailFailed extends RegularEventDetailState {
  const RegularEventDetailFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
