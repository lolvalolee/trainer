part of 'messages_cubit.dart';

/// `sealed` — the compiler checks that a `switch` handles every state.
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

  /// The total number of unread messages — for the badge in the app bar.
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
