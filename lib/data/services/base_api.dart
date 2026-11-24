import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;

import 'auth_guard.dart';

/// The shared base of every `*_api.dart`: `Dio` plus the base address from one
/// place.
///
/// Each of the 18 apis used to carry the same constructor, the `_dio`/`_baseUrl`
/// fields and the address constant. Now an api extends [BaseApi] and declares
/// only its own part:
///
/// ```dart
/// class UserStatusApi extends BaseApi {
///   UserStatusApi({super.dio, super.baseUrl});
///
///   static const String _path = '/api/user-status/';
///   ...
/// }
/// ```
///
/// The fields are reached through [dio], [baseUrl] and [url]. `baseUrl` is
/// public on purpose: some apis expose it (to build full media URLs), and the
/// single address constant for the whole app lives here.
abstract class BaseApi {
  BaseApi({Dio? dio, String? baseUrl})
      : dio = _withAuthGuard(dio ?? Dio(), baseUrl ?? resolvedBaseUrl),
        baseUrl = baseUrl ?? resolvedBaseUrl;

  /// The same, but **without** the token interceptor.
  ///
  /// Needed by an api whose endpoint requires no auth: a 401 from it does not
  /// mean an expired access token (see `VersionApi`). Otherwise "I cannot read
  /// the server version" would throw the user to the expired-session screen.
  BaseApi.withNoAuthGuard({Dio? dio, String? baseUrl})
      : dio = dio ?? Dio(),
        baseUrl = baseUrl ?? resolvedBaseUrl;

  /// Attaches the interceptor to [dio]: a response that
  /// [AuthGuard.isExpired] counts as a lost access (currently **401** only)
  /// means the access token was rejected. Such a response concerns every api
  /// at once, so the signal lives here rather than in each repository and
  /// cubit.
  ///
  /// The check is present in **both** handlers, and that is not duplication:
  /// - `onError` is the normal path. The default `validateStatus` accepts 2xx
  ///   only, so Dio turns a 401 into `DioException.badResponse` and runs the
  ///   error chain, while `onResponse` is called for 2xx only;
  /// - `onResponse` is a safety net for a [dio] configured with a
  ///   `validateStatus` that accepts 4xx: the response then arrives as a
  ///   success.
  ///
  /// Without the `onError` branch a token rejection was **not caught at all** —
  /// the expired-session screen never opened.
  static Dio _withAuthGuard(Dio dio, String baseUrl) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onResponse: (response, handler) {
          if (AuthGuard.isExpired(response.statusCode)) {
            AuthGuard.expired(baseUrl);
          }
          handler.next(response);
        },
        onError: (error, handler) {
          if (AuthGuard.isExpired(error.response?.statusCode)) {
            AuthGuard.expired(baseUrl);
          }
          handler.next(error);
        },
      ),
    );
    return dio;
  }

  /// The backend base address.
  ///
  /// Set at build time with `--dart-define=API_BASE_URL=...`. An empty string
  /// (the usual case) means **relative** requests to the same host the app was
  /// opened from: that works behind ngrok/proxies and in production, where the
  /// frontend and the API share a domain. Give an absolute address only when
  /// the API really lives separately.
  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  /// The address actually used: the explicit [defaultBaseUrl], otherwise the
  /// local backend for web in debug, otherwise relative requests.
  ///
  /// Web in debug calls `http://127.0.0.1:8000` by default, so
  /// `flutter run -d chrome` works on any port. Another port needs no code
  /// change: `--dart-define=API_BASE_URL=http://127.0.0.1:8080`.
  static String get resolvedBaseUrl {
    if (defaultBaseUrl.isNotEmpty) return defaultBaseUrl;
    if (kIsWeb && kDebugMode) return 'http://127.0.0.1:8000';
    return '';
  }

  final Dio dio;

  /// The server base address. Public: some apis expose it to build a full media
  /// URL (the server sends `image` as a relative path).
  final String baseUrl;

  /// A full URL: `baseUrl` plus a path like `/api/...`.
  String url(String path) => '$baseUrl$path';
}
