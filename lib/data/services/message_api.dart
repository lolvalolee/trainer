import 'package:dio/dio.dart';

import '../../domain/models/message.dart';
import '../../domain/models/messages_page.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// Обгортка над `GET /api/message/`.
///
/// Цікавлять лише непрочитані повідомлення десктопного каналу — фільтр
/// `is_read=false` + `transport__name=desktop` зашито в запит.
class MessageApi extends BaseApi {
  MessageApi({super.dio, super.baseUrl});

  static const String _path = '/api/message/';

  /// Завантажує непрочитані десктопні повідомлення.
  ///
  /// Беремо і `results`, і `count` (для бейджа в панелі) — з одного відповіді.
  /// Кидає [AuthApiException] при будь-якій невдачі.
  Future<MessagesPage> fetchMessages({required String accessToken}) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        url(_path),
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
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося завантажити повідомлення'));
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
      await dio.post<void>(
        '${url(_path)}$id/read/',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося завантажити повідомлення'));
    }
  }

  /// Відповідає на питання з кнопками (`POST /api/message/answer/`).
  ///
  /// Тіло: `{'id': <id повідомлення>, 'answer': <title обраної кнопки>}`.
  /// Сервер сам виконує `action` питання з цим [answer].
  /// Кидає [AuthApiException] при невдачі.
  Future<void> answer({
    required String accessToken,
    required int id,
    required String answer,
  }) async {
    try {
      await dio.post<void>(
        '$baseUrl${_path}answer/',
        data: {'id': id, 'answer': answer},
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося завантажити повідомлення'));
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
      await dio.post<void>(
        '${url(_path)}$id/habit-accomplish/',
        data: {'date': date, 'status': status},
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося завантажити повідомлення'));
    }
  }

}
