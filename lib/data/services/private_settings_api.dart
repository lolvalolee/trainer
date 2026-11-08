import 'package:dio/dio.dart';

import '../../domain/models/private_settings.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// Обгортка над `GET/POST /api/private-settings/`.
///
/// На користувача існує лише один запис, тому тут немає `id` і немає
/// створення/видалення — лише читання й редагування.
class PrivateSettingsApi extends BaseApi {
  PrivateSettingsApi({super.dio, super.baseUrl});

  static const String _path = '/api/private-settings/';

  /// Завантажує приватні налаштування поточного користувача.
  Future<PrivateSettings> fetchSettings({required String accessToken}) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        url(_path),
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
      final data = response.data;
      if (data == null) {
        throw const AuthApiException('Порожня відповідь сервера');
      }
      return PrivateSettings.fromJson(data);
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося виконати запит до приватних налаштувань'));
    }
  }

  /// Зберігає зміни (POST). Повертає оновлений запис від сервера.
  Future<PrivateSettings> updateSettings({
    required String accessToken,
    required String handlerRepo,
  }) async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        url(_path),
        data: {'handler_repo': handlerRepo},
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
      final data = response.data;
      if (data == null) {
        throw const AuthApiException('Порожня відповідь сервера');
      }
      return PrivateSettings.fromJson(data);
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося виконати запит до приватних налаштувань'));
    }
  }

}
