import 'package:dio/dio.dart';

import '../../domain/models/encryption_key.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// Обгортка над `GET/POST/DELETE /api/encryption-key/`.
///
/// Ендпоінт захищений — потрібен `access`-токен у заголовку `Authorization`.
/// Токен приходить готовим аргументом: api-шар не знає про сховище.
///
/// Редагування (PUT/PATCH) навмисно не реалізовано — ключ або створюють,
/// або видаляють.
class EncryptionKeyApi extends BaseApi {
  EncryptionKeyApi({super.dio, super.baseUrl});

  static const String _path = '/api/encryption-key/';

  /// Завантажує першу сторінку списку ключів.
  ///
  /// Пагінацію поки не проходимо: беремо лише `results` першої сторінки.
  Future<List<EncryptionKey>> fetchKeys({required String accessToken}) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        url(_path),
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results'])
          .map(EncryptionKey.fromJson)
          .toList();
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося виконати запит'));
    }
  }

  /// Створює ключ. Повертає створений обʼєкт (з `id` від сервера).
  Future<EncryptionKey> createKey({
    required String accessToken,
    required String name,
    String? checkPhrase,
  }) async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        url(_path),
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
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося виконати запит'));
    }
  }

  /// Видаляє ключ за id (`DELETE /api/encryption-key/{id}/`).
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
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося виконати запит'));
    }
  }

}
