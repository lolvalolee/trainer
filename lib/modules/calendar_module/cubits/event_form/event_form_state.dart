part of 'event_form_cubit.dart';

/// `sealed` — the compiler checks that a `switch` handles every state.
sealed class EventFormState extends Equatable {
  const EventFormState();

  @override
  List<Object?> get props => const [];
}

/// Creating: there is nothing to load.
class EventFormIdle extends EventFormState {
  const EventFormIdle();
}

class EventFormLoading extends EventFormState {
  const EventFormLoading();
}

/// The event is loaded (the edit mode) or has just been saved.
class EventFormReady extends EventFormState {
  const EventFormReady(this.event);

  final Event event;

  @override
  List<Object?> get props => [event];
}

class EventFormFailed extends EventFormState {
  const EventFormFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
