import 'package:dio/dio.dart';

import '../../domain/models/auth_session.dart';

/// Тонка обгортка над HTTP-клієнтом для авторизації.
///
/// Єдине місце, яке знає про URL, формат запиту й формат відповіді бекенду.
/// Усе інше — репозиторій, кубіти, екрани — працює з [AuthSession] і не
/// залежить від того, як саме влаштований сервер.
class AuthApi {
  AuthApi({Dio? dio, String? baseUrl})
      : _dio = dio ?? Dio(),
        _baseUrl = baseUrl ?? defaultBaseUrl;

  /// Базова адреса бекенду. Для Android-емулятора `127.0.0.1` — це сам
  /// емулятор, тому за потреби заміни на `http://10.0.2.2:8000`.
  static const String defaultBaseUrl = 'http://127.0.0.1:8000';

  static const String _signInPath = '/api/auth-token/signin/';

  final Dio _dio;
  final String _baseUrl;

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
