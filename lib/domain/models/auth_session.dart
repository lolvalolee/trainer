import 'package:equatable/equatable.dart';

/// The user's authorisation session.
///
/// Immutable, like every other model. It holds the `access` token (for requests)
/// and the `refresh` token (to renew the access later without signing in again).
/// The tokens are stored on the device, so signing in survives a restart.
class AuthSession extends Equatable {
  const AuthSession({this.access, this.refresh});

  const AuthSession.loggedOut() : access = null, refresh = null;

  final String? access;
  final String? refresh;

  /// A logical predicate the screens use, so they do not depend on how exactly
  /// the tokens are stored.
  bool get isLoggedIn => access != null && access!.isNotEmpty;

  AuthSession copyWith({String? access, String? refresh}) => AuthSession(
        access: access ?? this.access,
        refresh: refresh ?? this.refresh,
      );

  @override
  List<Object?> get props => [access, refresh];
}
