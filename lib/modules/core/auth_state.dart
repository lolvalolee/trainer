part of 'auth_cubit.dart';

/// Стан-обгортка навколо сесії плюс поля, що стосуються екрана входу й профілю.
///
/// `session` — токени, `user` — завантажений профіль, `busy`/`error` — про сам
/// процес. Можна було б віддавати `Cubit<AuthSession>` напряму, але окремий
/// клас лишає місце для цих тимчасових полів.
class AuthState extends Equatable {
  const AuthState(
    this.session, {
    this.user,
    this.busy = false,
    this.error,
  });

  final AuthSession session;
  final User? user;
  final bool busy;
  final String? error;

  bool get isLoggedIn => session.isLoggedIn;

  AuthState copyWith({
    AuthSession? session,
    User? user,
    bool? busy,
    String? error,
    bool clearError = false,
  }) =>
      AuthState(
        session ?? this.session,
        user: user ?? this.user,
        busy: busy ?? this.busy,
        error: clearError ? null : (error ?? this.error),
      );

  @override
  List<Object?> get props => [session, user, busy, error];
}

