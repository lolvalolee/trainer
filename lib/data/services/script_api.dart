import 'package:dio/dio.dart';

import '../../domain/models/script.dart';
import '../../utils/json.dart';
import 'auth_api.dart';

/// Обгортка над `GET/DELETE /api/handler/` і `POST /api/handler/<id>/execute/`.
///
/// Ендпоінт захищений — потрібен `access`-токен у заголовку `Authorization`.
/// Сервер віддає пагінований список, беремо `results`.
class ScriptApi {
  ScriptApi({Dio? dio, String? baseUrl})
      : _dio = dio ?? Dio(),
        _baseUrl = baseUrl ?? AuthApi.defaultBaseUrl;

  static const String _path = '/api/handler/';

  final Dio _dio;
  final String _baseUrl;

  /// Завантажує першу сторінку списку скриптів.
  ///
  /// Кидає [AuthApiException] при будь-якій невдачі.
  Future<List<Script>> fetchScripts({required String accessToken}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl$_path',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results']).map(Script.fromJson).toList();
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
    }
  }

  /// Запускає скрипт (`POST /api/handler/<id>/execute/`).
  ///
  /// Кидає [AuthApiException] при будь-якій невдачі.
  Future<void> executeScript({
    required String accessToken,
    required int id,
  }) async {
    try {
      await _dio.post<void>(
        '$_baseUrl$_path$id/execute/',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
    }
  }

  /// Видаляє скрипт (`DELETE /api/handler/<id>/`).
  Future<void> deleteScript({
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
        return 'Не вдалося завантажити скрипти';
    }
  }
}

