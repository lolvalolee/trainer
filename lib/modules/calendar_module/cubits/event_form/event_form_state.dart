part of 'event_form_cubit.dart';

/// `sealed` — компілятор простежить, щоб `switch` обробив усі стани.
sealed class EventFormState extends Equatable {
  const EventFormState();

  @override
  List<Object?> get props => const [];
}

/// Створення: завантажувати нічого не треба.
class EventFormIdle extends EventFormState {
  const EventFormIdle();
}

class EventFormLoading extends EventFormState {
  const EventFormLoading();
}

/// Событие завантажене (режим редагування) або вже збережене.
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
