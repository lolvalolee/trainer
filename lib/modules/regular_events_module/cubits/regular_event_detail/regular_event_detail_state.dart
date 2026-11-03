part of 'regular_event_detail_cubit.dart';

/// Стан умов регулярної події (окремо від подій — невдача тут не ховає таби).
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

/// Стан екрана деталей регулярної події.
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

  /// Події, привʼязані до регулярної події (`/api/event/?regular_event=`).
  final List<Event> events;

  /// Помилка завантаження подій (`null`, якщо все гаразд).
  final String? eventsError;

  /// Стан умов — для другого таба.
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
