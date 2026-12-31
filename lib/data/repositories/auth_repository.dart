import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/auth_session.dart';
import '../../domain/models/user.dart';
import '../services/auth_api.dart';
import '../services/auth_guard.dart';

/// The single place that knows how signing in works and where tokens live.
///
/// Cubits touch neither `SharedPreferences` nor [AuthApi] directly — they talk
/// to the repository only. That makes screen logic testable by passing a fake
/// repository.
class AuthRepository {
  AuthRepository({required AuthApi api}) : _api = api {
    // The server rejected the token ([AuthGuard.isExpired], currently a 401
    // from any api): the tokens are no good any more, so they are wiped and the
    // session is dropped.
    //
    // Where to send the user is **not** decided here — the repository only
    // publishes the new session through [changes]. Navigation belongs to `App`,
    // and `SessionExpiredScreen` is the screen for this case.
    //
    // The flag stays set until the session is restored — `App` reads it to tell
    // a token rejection from a normal sign-out.
    AuthGuard.expiredChanges.listen((_) {
      _sessionExpired = true;
      signOut();
    });
  }

  /// `true` when the session was dropped because the server rejected the token
  /// rather than by a manual sign-out. Reset on the next successful sign-in.
  bool get sessionExpired => _sessionExpired;
  bool _sessionExpired = false;

  static const _kAccess = 'auth.access';
  static const _kRefresh = 'auth.refresh';

  final AuthApi _api;

  SharedPreferences? _prefs;
  AuthSession _current = const AuthSession.loggedOut();

  final _controller = StreamController<AuthSession>.broadcast();

  /// The last known session state. Safe to read even before [load].
  AuthSession get current => _current;

  Stream<AuthSession> get changes => _controller.stream;

  /// The server base address — so a full media URL can be built outside.
  String get baseUrl => _api.baseUrl;

  /// The `access` token for requests; throws [StateError] when nobody is
  /// signed in.
  ///
  /// One copy for every repository: this getter used to live in each of the 17.
  /// Cubits catch [StateError] alongside `AuthApiException` — same behaviour.
  String get tokenOrThrow {
    final token = _current.access;
    if (token == null || token.isEmpty) {
      throw StateError('No access token — sign in first');
    }
    return token;
  }

  /// Reads the stored tokens from disk. Called at start-up.
  Future<void> load() async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    _publish(
      AuthSession(
        access: prefs.getString(_kAccess),
        refresh: prefs.getString(_kRefresh),
      ),
    );
  }

  /// Signs in and stores the tokens. Throws [AuthApiException] on failure — the
  /// state does not change, so the user stays on the login screen.
  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    final session = await _api.signIn(email: email, password: password);

    // Signed in — the previous token rejection no longer applies.
    _sessionExpired = false;

    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setString(_kAccess, session.access ?? '');
    await prefs.setString(_kRefresh, session.refresh ?? '');

    _publish(session);
  }

  /// Loads the current user's profile with the stored `access`.
  ///
  /// Throws [StateError] when nobody is signed in (no token) and
  /// [AuthApiException] when the server refuses — the cubit tells these cases
  /// apart.
  Future<User> loadProfile() async {
    return _api.fetchProfile(accessToken: tokenOrThrow);
  }

  /// Updates the current user's profile with the stored `access`.
  ///
  /// Throws [StateError] when nobody is signed in and [AuthApiException] when
  /// the server refuses.
  Future<User> updateProfile({
    String? firstName,
    String? lastName,
    String? telegramNickname,
    String? nickname,
    String? timezone,
    String? language,
    List<int>? imageBytes,
    String? imageFilename,
  }) {
    return _api.updateProfile(
      accessToken: tokenOrThrow,
      firstName: firstName,
      lastName: lastName,
      telegramNickname: telegramNickname,
      nickname: nickname,
      timezone: timezone,
      language: language,
      imageBytes: imageBytes,
      imageFilename: imageFilename,
    );
  }

  /// Signs out and wipes the tokens from disk.
  Future<void> signOut() async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.remove(_kAccess);
    await prefs.remove(_kRefresh);
    _publish(const AuthSession.loggedOut());
  }

  void _publish(AuthSession next) {
    _current = next;
    if (!_controller.isClosed) _controller.add(next);
  }

  Future<void> dispose() => _controller.close();
}


