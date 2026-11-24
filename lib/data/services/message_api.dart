import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../domain/models/message.dart';
import '../../domain/models/messages_page.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// A wrapper over `GET /api/message/`.
///
/// Only the unread messages of the desktop channel matter — the
/// `is_read=false` + `transport__name=desktop` filter is hard-coded into the
/// request.
class MessageApi extends BaseApi {
  MessageApi({super.dio, super.baseUrl});

  static const String _path = '/api/message/';

  /// Loads the unread desktop messages.
  ///
  /// Both `results` and `count` (for the app bar badge) come from the same
  /// response and are taken together. Throws [AuthApiException] on any failure.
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
      final items = asMapList(data?['results']).map(Message.fromJson).toList();
      return MessagesPage(
        count: (data?['count'] as num?)?.toInt() ?? items.length,
        items: items,
      );
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.messagesLoadFailed'.tr());
    }
  }

  /// Marks a message as read (`POST /api/message/{id}/read/`).
  ///
  /// Throws [AuthApiException] on failure.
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
      throw apiException(e, what: 'apiError.messagesLoadFailed'.tr());
    }
  }

  /// Answers a question with buttons (`POST /api/message/answer/`).
  ///
  /// The body: `{'id': <message id>, 'answer': <title of the chosen button>}`.
  /// The server runs the question's `action` with this [answer].
  /// Throws [AuthApiException] on failure.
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
      throw apiException(e, what: 'apiError.messagesLoadFailed'.tr());
    }
  }

  /// Reports a habit completion from a message
  /// (`POST /api/message/{id}/habit-accomplish/`).
  ///
  /// `date` is an ISO string with the zone offset, `status` one of the report
  /// statuses. Throws [AuthApiException] on failure.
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
      throw apiException(e, what: 'apiError.messagesLoadFailed'.tr());
    }
  }
}
