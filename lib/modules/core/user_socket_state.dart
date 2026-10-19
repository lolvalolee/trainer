part of 'user_socket_cubit.dart';

/// Стан каналу користувача: статус зʼєднання й останнє отримане повідомлення.
class UserSocketState extends Equatable {
  const UserSocketState({
    required this.status,
    this.lastMessage,
  });

  const UserSocketState.initial()
      : status = UserSocketStatus.disconnected,
        lastMessage = null;

  final UserSocketStatus status;

  /// Останнє повідомлення від сервера (зазвичай JSON-рядок). `null` — ще
  /// нічого не приходило.
  final Object? lastMessage;

  bool get isConnected => status == UserSocketStatus.connected;

  UserSocketState copyWith({
    UserSocketStatus? status,
    Object? lastMessage,
  }) =>
      UserSocketState(
        status: status ?? this.status,
        lastMessage: lastMessage ?? this.lastMessage,
      );

  @override
  List<Object?> get props => [status, lastMessage];
}
