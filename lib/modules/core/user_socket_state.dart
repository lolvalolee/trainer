part of 'user_socket_cubit.dart';

/// The user socket state: the connection status and the last message received.
class UserSocketState extends Equatable {
  const UserSocketState({
    required this.status,
    this.lastMessage,
  });

  const UserSocketState.initial()
      : status = UserSocketStatus.disconnected,
        lastMessage = null;

  final UserSocketStatus status;

  /// The last message from the server (usually a JSON string). `null` means
  /// nothing has arrived yet.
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
