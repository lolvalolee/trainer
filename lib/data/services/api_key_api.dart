import 'package:dio/dio.dart';

import '../../domain/models/api_key.dart';
import '../../utils/json.dart';
import 'auth_api.dart';

/// Обгортка над `/api/key/` — лише читання й видалення.
///
/// Ендпоінт захищений — потрібен `access`-токен у заголовку `Authorization`.
/// Сервер віддає пагінований список, беремо `results`.
class ApiKeyApi {
  ApiKeyApi({Dio? dio, String? baseUrl})
      : _dio = dio ?? Dio(),
        _baseUrl = baseUrl ?? AuthApi.defaultBaseUrl;

  static const String _path = '/api/key/';

  final Dio _dio;
  final String _baseUrl;

  /// Завантажує всі API-ключі користувача.
  Future<List<ApiKey>> fetchKeys({required String accessToken}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl$_path',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results']).map(ApiKey.fromJson).toList();
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
    }
  }

  /// Створює ключ (`POST /api/key/`).
  ///
  /// Сервер очікує `{ name, key }`; `id` генерується сам і read-only.
  Future<ApiKey> createKey({
    required String accessToken,
    required String name,
    required String key,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '$_baseUrl$_path',
        data: {'name': name, 'key': key},
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
      final data = response.data;
      if (data == null) {
        throw const AuthApiException('Порожня відповідь сервера');
      }
      return ApiKey.fromJson(data);
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
    }
  }

  /// Видаляє ключ (`DELETE /api/key/<id>/`).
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
        return 'Не вдалося завантажити API-ключі';
    }
  }
}
