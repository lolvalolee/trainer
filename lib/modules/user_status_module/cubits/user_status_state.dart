part of 'user_status_cubit.dart';

/// `sealed` — the compiler checks that a `switch` handles every state.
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

  /// The text of the last failed action (a toggle, a delete, a creation). The
  /// screen shows it once through [UserStatusCubit.takeError]. `null` means no
  /// errors.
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
