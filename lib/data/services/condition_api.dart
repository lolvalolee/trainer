import 'package:dio/dio.dart';

import '../../domain/models/condition.dart';
import '../../utils/json.dart';
import 'auth_api.dart';

/// Обгортка над `GET /api/condition/`.
///
/// Ендпоінт захищений — потрібен `access`-токен у заголовку `Authorization`.
/// Сервер віддає пагінований список, беремо `results`.
class ConditionApi {
  ConditionApi({Dio? dio, String? baseUrl})
      : _dio = dio ?? Dio(),
        _baseUrl = baseUrl ?? AuthApi.defaultBaseUrl;

  static const String _path = '/api/condition/';

  final Dio _dio;
  final String _baseUrl;

  /// Завантажує умови, привʼязані до обʼєкта [objectId] типу [contentType].
  ///
  /// Фільтри `object_id` + `content_type` — саме те, що очікує сервер, щоб
  /// віддати умови одного обʼєкта (напр. конкретної привычки).
  ///
  /// Кидає [AuthApiException] при будь-якій невдачі.
  Future<List<Condition>> fetchConditions({
    required String accessToken,
    required int objectId,
    required int contentType,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl$_path',
        queryParameters: {
          'object_id': objectId,
          'content_type': contentType,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results'])
          .map(Condition.fromJson)
          .toList();
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
    }
  }

  /// Завантажує всі умови без фільтрів (`GET /api/condition/`).
  ///
  /// Кидає [AuthApiException] при будь-якій невдачі.
  Future<List<Condition>> fetchAllConditions({
    required String accessToken,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl$_path',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results'])
          .map(Condition.fromJson)
          .toList();
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
    }
  }

  /// Створює умову (`POST /api/condition/`).
  ///
  /// Надсилає лише те, що потрібно правилу привычки: секцію, обʼєкт
  /// (`object_id` + `content_type`), подію (`case`) і дію (`action`).
  /// [extraData] — необовʼязкові параметри правила (напр. `not_reported_till`);
  /// якщо не передано — надсилаємо порожній обʼєкт.
  ///
  /// Кидає [AuthApiException] при будь-якій невдачі.
  Future<void> createCondition({
    required String accessToken,
    required String section,
    required int objectId,
    required int contentType,
    required String caseValue,
    required String action,
    Map<String, dynamic>? extraData,
  }) async {
    try {
      await _dio.post<void>(
        '$_baseUrl$_path',
        data: {
          'section': section,
          'object_id': objectId,
          'content_type': contentType,
          'case': caseValue,
          'action': action,
          'extra_data': extraData ?? <String, dynamic>{},
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
    }
  }

  /// Видаляє умову (`DELETE /api/condition/<id>/`).
  Future<void> deleteCondition({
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
        return 'Не вдалося завантажити умови';
    }
  }
}
