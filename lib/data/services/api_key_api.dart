import 'package:dio/dio.dart';

import '../../domain/models/api_key.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// Обгортка над `/api/key/` — лише читання й видалення.
///
/// Ендпоінт захищений — потрібен `access`-токен у заголовку `Authorization`.
/// Сервер віддає пагінований список, беремо `results`.
class ApiKeyApi extends BaseApi {
  ApiKeyApi({super.dio, super.baseUrl});

  static const String _path = '/api/key/';

  /// Завантажує всі API-ключі користувача.
  Future<List<ApiKey>> fetchKeys({required String accessToken}) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        url(_path),
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results']).map(ApiKey.fromJson).toList();
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося завантажити API-ключі'));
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
      final response = await dio.post<Map<String, dynamic>>(
        url(_path),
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
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося завантажити API-ключі'));
    }
  }

  /// Видаляє ключ (`DELETE /api/key/<id>/`).
  Future<void> deleteKey({
    required String accessToken,
    required int id,
  }) async {
    try {
      await dio.delete<void>(
        '${url(_path)}$id/',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося завантажити API-ключі'));
    }
  }

}
