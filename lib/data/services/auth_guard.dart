import 'dart:async';

/// The only "access token rejected" signal for the whole app.
///
/// It is raised by the interceptor in [BaseApi] on a response that [isExpired]
/// counts as a lost access (only **401** for now), from any api.
///
/// Only `AuthRepository` listens to it: it wipes the tokens and remembers that
/// the **server** dropped the session (`sessionExpired`). Down the chain
/// `AuthCubit` gets the state through `AuthRepository.changes`, and `App` does
/// the navigation — to `SessionExpiredScreen` or to the login form. The cubits
/// and screens **do not subscribe** to this stream.
class AuthGuard {
  AuthGuard._();

  /// The status code that leads to the "session expired" screen.
  ///
  /// **401** (`UNAUTHORIZED`) only: the server rejected the token. Adding
  /// another code here means "this code leads to the token error screen too":
  ///
  /// ```dart
  /// static const Set<int> expiredCodes = {401, 403};
  /// ```
  ///
  /// The extension point is **this constant only**. The interceptor and
  /// everything that listens to the signal know nothing else about codes.
  static const Set<int> expiredCodes = {401};

  /// Decides whether the server's response counts as a lost access.
  static bool isExpired(int? statusCode) =>
      statusCode != null && expiredCodes.contains(statusCode);

  static final StreamController<String> _expired =
      StreamController<String>.broadcast();

  /// The server address the request that got a 401 was sent to.
  static Stream<String> get expiredChanges => _expired.stream;

  /// Reports that the server rejected the token.
  static void expired(String baseUrl) {
    if (!_expired.isClosed) _expired.add(baseUrl);
  }
}
