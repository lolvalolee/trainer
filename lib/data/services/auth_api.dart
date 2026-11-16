import 'package:dio/dio.dart';

import '../../domain/models/auth_session.dart';
import '../../domain/models/user.dart';
import 'api_error.dart';
import 'base_api.dart';

/// Тонка обгортка над HTTP-клієнтом для авторизації.
///
/// Єдине місце, яке знає про URL, формат запиту й формат відповіді бекенду.
/// Усе інше — репозиторій, кубіти, екрани — працює з [AuthSession] і не
/// залежить від того, як саме влаштований сервер.
class AuthApi extends BaseApi {
  AuthApi({super.dio, super.baseUrl});

  static const String _signInPath = '/api/auth-token/signin/';
  static const String _profilePath = '/api/profile/';

  /// Обмінює email і пароль на пару токенів.
  ///
  /// Бекенд (SimpleJWT) очікує `{ "email": ..., "password": ... }` і повертає
  /// `{ "access": ..., "refresh": ... }`. Кидає [AuthApiException] на будь-яку
  /// невдачу, щоб шар вище мав одну причину для показу помилки.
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
        throw const AuthApiException('У відповіді немає токена доступу');
      }

      return AuthSession(access: access, refresh: refresh);
    } on DioException catch (e) {
      throw apiException(e, what: 'Не вдалося увійти. Перевірте пошту та пароль');
    }
  }

  /// Завантажує профіль користувача за `access`-токеном.
  ///
  /// Бекенд очікує заголовок `Authorization: Bearer <access>` і повертає
  /// обʼєкт профілю. Кидає [AuthApiException] при будь-якій невдачі.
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
        throw const AuthApiException('Порожня відповідь профілю');
      }

      return User.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'Не вдалося увійти. Перевірте пошту та пароль');
    }
  }

  /// Оновлює профіль користувача (`PATCH /api/profile/`).
  ///
  /// Полів, що не передані, не чіпаємо. `null` у [timezone]/[language]
  /// означає «скинути в порожнє». `image` — шлях або байти файлу; якщо
  /// передано [imageBytes], відправляємо multipart, інакше — JSON.
  Future<User> updateProfile({
    required String accessToken,
    String? firstName,
    String? lastName,
    String? telegramNickname,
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
                'timezone': timezone,
                'language': language,
              }
            : FormData.fromMap({
                'first_name': firstName,
                'last_name': lastName,
                'telegram_nickname': telegramNickname,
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
        throw const AuthApiException('Порожня відповідь профілю');
      }
      return User.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'Не вдалося увійти. Перевірте пошту та пароль');
    }
  }

  /// Дістає з помилки `dio` максимально інформативне повідомлення.
  ///
  /// DRF зазвичай кладе текст у `detail` (або в довільне поле), тож спершу
  /// шукаємо його, і лише потім віддаємо загальний текст.
}

/// Помилка рівня авторизації з готовим для показу текстом.
class AuthApiException implements Exception {
  const AuthApiException(this.message, {this.statusCode});

  final String message;

  /// HTTP-статус ответа сервера. `null` — ответа не было (нет сети, таймаут)
  /// или исключение создано не из `DioException`.
  final int? statusCode;

  /// Проблема именно с **доступом**: токен прострочений, чужий або відсутній.
  ///
  /// 401 — токен не принят, 403 — принят, но прав нет. Только в этом случае
  /// экран предлагает войти заново; при 400/500 вход не поможет.
  bool get isAuthProblem => statusCode == 401 || statusCode == 403;

  @override
  String toString() => 'AuthApiException: $message';
}

