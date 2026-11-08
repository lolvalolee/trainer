import 'package:dio/dio.dart';

import '../../domain/models/script.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// Обгортка над `GET/DELETE /api/handler/` і `POST /api/handler/<id>/execute/`.
///
/// Ендпоінт захищений — потрібен `access`-токен у заголовку `Authorization`.
/// Сервер віддає пагінований список, беремо `results`.
class ScriptApi extends BaseApi {
  ScriptApi({super.dio, super.baseUrl});

  static const String _path = '/api/handler/';

  /// Завантажує першу сторінку списку скриптів.
  ///
  /// Кидає [AuthApiException] при будь-якій невдачі.
  Future<List<Script>> fetchScripts({required String accessToken}) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        url(_path),
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results']).map(Script.fromJson).toList();
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося завантажити скрипти'));
    }
  }

  /// Створює скрипт-обробник (`POST /api/handler/`).
  ///
  /// `max_outgoing_requests` надсилаємо як є (може бути `null` — тоді сервер
  /// бере власне значення за замовчуванням).
  ///
  /// Кидає [AuthApiException] при будь-якій невдачі.
  Future<Script> createScript({
    required String accessToken,
    required String path,
    required String name,
    required String description,
    int? maxOutgoingRequests,
    required bool disabled,
  }) async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        url(_path),
        data: {
          'path': path,
          'name': name,
          'description': description,
          'max_outgoing_requests': maxOutgoingRequests,
          'disabled': disabled,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return Script.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося завантажити скрипти'));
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
      await dio.post<void>(
        '${url(_path)}$id/execute/',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося завантажити скрипти'));
    }
  }

  /// Видаляє скрипт (`DELETE /api/handler/<id>/`).
  Future<void> deleteScript({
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
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося завантажити скрипти'));
    }
  }

}

