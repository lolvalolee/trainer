part of 'user_status_cubit.dart';

/// `sealed` — компілятор простежить, щоб `switch` обробив усі стани.
sealed class UserStatusState extends Equatable {
  const UserStatusState();

  @override
  List<Object?> get props => const [];
}

class UserStatusLoading extends UserStatusState {
  const UserStatusLoading();
}

class UserStatusReady extends UserStatusState {
  const UserStatusReady(this.statuses, {this.error});

  final List<UserStatus> statuses;

  /// Текст останньої невдалої дії (перемикання, видалення, створення).
  /// Екран показує його один раз через [UserStatusCubit.takeError].
  /// `null` — помилок немає.
  final String? error;

  UserStatusReady withError(String? error) =>
      UserStatusReady(statuses, error: error);

  @override
  List<Object?> get props => [statuses, error];
}

class UserStatusFailed extends UserStatusState {
  const UserStatusFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
