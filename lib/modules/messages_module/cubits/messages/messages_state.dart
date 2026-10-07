part of 'messages_cubit.dart';

/// `sealed` — компілятор простежить, щоб `switch` обробив усі стани.
sealed class MessagesState extends Equatable {
  const MessagesState();

  @override
  List<Object?> get props => const [];
}

class MessagesLoading extends MessagesState {
  const MessagesLoading();
}

class MessagesReady extends MessagesState {
  const MessagesReady(this.messages, {required this.count});

  final List<Message> messages;

  /// Загальна кількість непрочитаних — для бейджа в панелі.
  final int count;

  @override
  List<Object?> get props => [messages, count];
}

class MessagesFailed extends MessagesState {
  const MessagesFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
