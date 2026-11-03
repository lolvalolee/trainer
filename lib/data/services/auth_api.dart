import 'package:dio/dio.dart';

import '../../domain/models/auth_session.dart';
import '../../domain/models/user.dart';

/// Тонка обгортка над HTTP-клієнтом для авторизації.
///
/// Єдине місце, яке знає про URL, формат запиту й формат відповіді бекенду.
/// Усе інше — репозиторій, кубіти, екрани — працює з [AuthSession] і не
/// залежить від того, як саме влаштований сервер.
class AuthApi {
  AuthApi({Dio? dio, String? baseUrl})
      : _dio = dio ?? Dio(),
        _baseUrl = baseUrl ?? defaultBaseUrl;

  /// Базова адреса бекенду.
  ///
  /// Задається при збірці `--dart-define=API_BASE_URL=...`. Порожній рядок
  /// (типово) — це **відносні** запити до того ж хоста, з якого відкрито
  /// застосунок: так працює і за ngrok/проксі, і в проді, коли фронт і API на
  /// одному домені. Абсолютну адресу вказуй лише коли API справді окремо.
  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static const String _signInPath = '/api/auth-token/signin/';
  static const String _profilePath = '/api/profile/';

  final Dio _dio;
  final String _baseUrl;

  /// Базова адреса сервера. Потрібна назовні, щоб збирати повні URL медіа
  /// (сервер віддає `image` відносним шляхом).
  String get baseUrl => _baseUrl;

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
      final response = await _dio.post<Map<String, dynamic>>(
        '$_baseUrl$_signInPath',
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
      throw AuthApiException(_messageFor(e));
    }
  }

  /// Завантажує профіль користувача за `access`-токеном.
  ///
  /// Бекенд очікує заголовок `Authorization: Bearer <access>` і повертає
  /// обʼєкт профілю. Кидає [AuthApiException] при будь-якій невдачі.
  Future<User> fetchProfile({required String accessToken}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl$_profilePath',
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
      throw AuthApiException(_messageFor(e));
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
      final response = await _dio.patch<Map<String, dynamic>>(
        '$_baseUrl$_profilePath',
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
      throw AuthApiException(_messageFor(e));
    }
  }

  /// Дістає з помилки `dio` максимально інформативне повідомлення.
  ///
  /// DRF зазвичай кладе текст у `detail` (або в довільне поле), тож спершу
  /// шукаємо його, і лише потім віддаємо загальний текст.
  String _messageFor(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['detail'] is String) {
      return data['detail'] as String;
    }

    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return 'Сервер не відповідає. Перевірте зʼєднання';
      case DioExceptionType.connectionError:
        return 'Не вдалося зʼєднатися з сервером';
      default:
        return 'Не вдалося увійти. Перевірте пошту та пароль';
    }
  }
}

/// Помилка рівня авторизації з готовим для показу текстом.
class AuthApiException implements Exception {
  const AuthApiException(this.message);

  final String message;

  @override
  String toString() => 'AuthApiException: $message';
}

