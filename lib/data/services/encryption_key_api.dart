import 'package:dio/dio.dart';

import '../../domain/models/encryption_key.dart';
import '../../utils/json.dart';
import 'auth_api.dart';

/// Обгортка над `GET/POST/DELETE /api/encryption-key/`.
///
/// Ендпоінт захищений — потрібен `access`-токен у заголовку `Authorization`.
/// Токен приходить готовим аргументом: api-шар не знає про сховище.
///
/// Редагування (PUT/PATCH) навмисно не реалізовано — ключ або створюють,
/// або видаляють.
class EncryptionKeyApi {
  EncryptionKeyApi({Dio? dio, String? baseUrl})
      : _dio = dio ?? Dio(),
        _baseUrl = baseUrl ?? AuthApi.defaultBaseUrl;

  static const String _path = '/api/encryption-key/';

  final Dio _dio;
  final String _baseUrl;

  /// Завантажує першу сторінку списку ключів.
  ///
  /// Пагінацію поки не проходимо: беремо лише `results` першої сторінки.
  Future<List<EncryptionKey>> fetchKeys({required String accessToken}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl$_path',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results'])
          .map(EncryptionKey.fromJson)
          .toList();
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
    }
  }

  /// Створює ключ. Повертає створений обʼєкт (з `id` від сервера).
  Future<EncryptionKey> createKey({
    required String accessToken,
    required String name,
    String? checkPhrase,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '$_baseUrl$_path',
        data: {
          'name': name,
          if (checkPhrase != null && checkPhrase.isNotEmpty)
            'check_phrase': checkPhrase,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      final data = asMap(response.data);
      if (data == null) {
        throw const AuthApiException('Порожня відповідь сервера');
      }
      return EncryptionKey.fromJson(data);
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
    }
  }

  /// Видаляє ключ за id (`DELETE /api/encryption-key/{id}/`).
  Future<void> deleteKey({
    required String accessToken,
    required int id,
  }) async {
    try {
      await _dio.delete<void>(
        '$_baseUrl$_path$id/',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
    }
  }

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
        return 'Не вдалося виконати запит';
    }
  }
}
