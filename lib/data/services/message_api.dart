import 'package:dio/dio.dart';

import '../../domain/models/message.dart';
import '../../domain/models/messages_page.dart';
import '../../utils/json.dart';
import 'auth_api.dart';

/// Обгортка над `GET /api/message/`.
///
/// Цікавлять лише непрочитані повідомлення десктопного каналу — фільтр
/// `is_read=false` + `transport__name=desktop` зашито в запит.
class MessageApi {
  MessageApi({Dio? dio, String? baseUrl})
      : _dio = dio ?? Dio(),
        _baseUrl = baseUrl ?? AuthApi.defaultBaseUrl;

  static const String _path = '/api/message/';

  final Dio _dio;
  final String _baseUrl;

  /// Завантажує непрочитані десктопні повідомлення.
  ///
  /// Беремо і `results`, і `count` (для бейджа в панелі) — з одного відповіді.
  /// Кидає [AuthApiException] при будь-якій невдачі.
  Future<MessagesPage> fetchMessages({required String accessToken}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl$_path',
        queryParameters: const {
          'is_read': 'false',
          'transport__name': 'desktop',
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      final data = response.data;
      final items =
          asMapList(data?['results']).map(Message.fromJson).toList();
      return MessagesPage(
        count: (data?['count'] as num?)?.toInt() ?? items.length,
        items: items,
      );
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
    }
  }

  /// Позначає повідомлення прочитаним (`POST /api/message/{id}/read/`).
  ///
  /// Кидає [AuthApiException] при невдачі.
  Future<void> markRead({
    required String accessToken,
    required int id,
  }) async {
    try {
      await _dio.post<void>(
        '$_baseUrl$_path$id/read/',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
    }
  }

  /// Звітує про виконання привычки за повідомленням
  /// (`POST /api/message/{id}/habit-accomplish/`).
  ///
  /// `date` — ISO-рядок з офсетом зони, `status` — один зі статусів звіту.
  /// Кидає [AuthApiException] при невдачі.
  Future<void> habitAccomplish({
    required String accessToken,
    required int id,
    required String date,
    required String status,
  }) async {
    try {
      await _dio.post<void>(
        '$_baseUrl$_path$id/habit-accomplish/',
        data: {'date': date, 'status': status},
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
        return 'Не вдалося завантажити повідомлення';
    }
  }
}
