part of 'auth_cubit.dart';

/// A wrapper state around the session plus the fields the login and profile
/// screens need.
///
/// `session` holds the tokens, `user` the loaded profile, `busy`/`error` the
/// process itself. `Cubit<AuthSession>` could be returned directly, but a
/// separate class leaves room for those transient fields.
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

