import 'package:dio/dio.dart';

import '../../domain/models/auth_session.dart';
import '../../domain/models/user.dart';
import 'api_error.dart';
import 'base_api.dart';

/// A thin wrapper over the HTTP client for auth.
///
/// The only place that knows the URL, the request format and the response
/// format of the backend. Everything else — the repository, the cubits, the
/// screens — works with [AuthSession] and does not depend on how the server is
/// put together.
class AuthApi extends BaseApi {
  AuthApi({super.dio, super.baseUrl});

  static const String _signInPath = '/api/auth-token/signin/';
  static const String _profilePath = '/api/profile/';

  /// Exchanges the email and password for a pair of tokens.
  ///
  /// The backend (SimpleJWT) expects `{ "email": ..., "password": ... }` and
  /// returns `{ "access": ..., "refresh": ... }`. Throws [AuthApiException] on
  /// any failure, so the layer above has one reason to show an error.
  Future<AuthSession> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        url(_signInPath),
        data: {'email': email, 'password': password},
      );

      final data = response.data;
      final access = data?['access'] as String?;
      final refresh = data?['refresh'] as String?;

      if (access == null || access.isEmpty) {
        throw const AuthApiException('No access token in the response');
      }

      return AuthSession(access: access, refresh: refresh);
    } on DioException catch (e) {
      throw apiException(e,
          what: 'Could not sign in. Check the email and password');
    }
  }

  /// Loads the user profile with the `access` token.
  ///
  /// The backend expects the `Authorization: Bearer <access>` header and
  /// returns a profile object. Throws [AuthApiException] on any failure.
  Future<User> fetchProfile({required String accessToken}) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        url(_profilePath),
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
      final data = response.data;
      if (data == null) {
        throw const AuthApiException('Empty profile response');
      }

      return User.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e,
          what: 'Could not sign in. Check the email and password');
    }
  }

  /// Updates the user profile (`PATCH /api/profile/`).
  ///
  /// Fields not passed are left alone. `null` in `timezone`/`language` means
  /// "reset to empty". `image` is a path or file bytes; when [imageBytes] is
  /// given the body is multipart, otherwise JSON.
  Future<User> updateProfile({
    required String accessToken,
    String? firstName,
    String? lastName,
    String? telegramNickname,
    String? nickname,
    String? timezone,
    String? language,
    List<int>? imageBytes,
    String? imageFilename,
  }) async {
    try {
      final response = await dio.patch<Map<String, dynamic>>(
        url(_profilePath),
        data: imageBytes == null
            ? <String, dynamic>{
                'first_name': firstName,
                'last_name': lastName,
                'telegram_nickname': telegramNickname,
                'nickname': nickname,
                'timezone': timezone,
                'language': language,
              }
            : FormData.fromMap({
                'first_name': firstName,
                'last_name': lastName,
                'telegram_nickname': telegramNickname,
                'nickname': nickname,
                'timezone': timezone,
                'language': language,
                'image': MultipartFile.fromBytes(
                  imageBytes,
                  filename: imageFilename ?? 'image',
                ),
              }),
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
      final data = response.data;
      if (data == null) {
        throw const AuthApiException('Empty profile response');
      }
      return User.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e,
          what: 'Could not sign in. Check the email and password');
    }
  }

  /// Turns a `dio` error into the most informative message available.
  ///
  /// DRF usually puts the text in `detail` (or in an arbitrary field), so it is
  /// looked up first and the generic text is returned only afterwards.
}

/// An auth-level error carrying text ready to show.
class AuthApiException implements Exception {
  const AuthApiException(this.message, {this.statusCode});

  final String message;

  /// The server's HTTP status. `null` means there was no response (no network,
  /// a timeout) or the exception was not built from a `DioException`.
  final int? statusCode;

  /// An **access** problem: the token is expired, foreign or missing.
  ///
  /// 401 means the token was not accepted, 403 that it was accepted but grants
  /// nothing. Only then does the screen offer to sign in again; on 400/500
  /// signing in will not help.
  bool get isAuthProblem => statusCode == 401 || statusCode == 403;

  @override
  String toString() => 'AuthApiException: $message';
}

