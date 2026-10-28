import 'package:dio/dio.dart';

import '../../domain/models/event.dart';
import '../../utils/json.dart';
import 'auth_api.dart';

/// Обгортка над `GET /api/event/current/`.
///
/// Ендпоінт захищений — потрібен `access`-токен у заголовку `Authorization`.
/// Сервер віддає пагінований список, беремо `results` першої сторінки.
class CurrentEventApi {
  CurrentEventApi({Dio? dio, String? baseUrl})
      : _dio = dio ?? Dio(),
        _baseUrl = baseUrl ?? AuthApi.defaultBaseUrl;

  static const String _path = '/api/event/current/';
  static const String _eventPath = '/api/event/';

  final Dio _dio;
  final String _baseUrl;

  /// Завантажує список поточних (активних) событий.
  Future<List<Event>> fetchEvents({required String accessToken}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl$_path',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results']).map(Event.fromJson).toList();
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
    }
  }

  /// Завершує событие (`POST /api/event/<id>/end/`).
  ///
  /// `end` — час завершення в форматі з офсетом зони профілю.
  Future<void> endEvent({
    required String accessToken,
    required int id,
    required String end,
  }) async {
    try {
      await _dio.post<void>(
        '$_baseUrl$_eventPath$id/end/',
        data: {'end': end},
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
    }
  }

  /// Удаляет событие (`DELETE /api/event/<id>/`).
  Future<void> deleteEvent({
    required String accessToken,
    required int id,
  }) async {
    try {
      await _dio.delete<void>(
        '$_baseUrl$_eventPath$id/',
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
        return 'Не вдалося зʼєднатися із сервером';
      default:
        return 'Не вдалося завантажити поточні событія';
    }
  }
}
