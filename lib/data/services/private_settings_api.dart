import 'package:dio/dio.dart';

import '../../domain/models/private_settings.dart';
import 'auth_api.dart';

/// Обгортка над `GET/PATCH /api/private-settings/`.
///
/// На користувача існує лише один запис, тому тут немає `id` і немає
/// створення/видалення — лише читання й редагування.
class PrivateSettingsApi {
  PrivateSettingsApi({Dio? dio, String? baseUrl})
      : _dio = dio ?? Dio(),
        _baseUrl = baseUrl ?? AuthApi.defaultBaseUrl;

  static const String _path = '/api/private-settings/';

  final Dio _dio;
  final String _baseUrl;

  /// Завантажує приватні налаштування поточного користувача.
  Future<PrivateSettings> fetchSettings({required String accessToken}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl$_path',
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
      throw AuthApiException(_messageFor(e));
    }
  }

  /// Зберігає зміни (PATCH). Повертає оновлений запис від сервера.
  Future<PrivateSettings> updateSettings({
    required String accessToken,
    required String handlerRepo,
  }) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '$_baseUrl$_path',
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
        return 'Не вдалося виконати запит до приватних налаштувань';
    }
  }
}
