import 'package:dio/dio.dart';

import '../../domain/models/localized_value.dart';
import '../../domain/models/user_status.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// Обгортка над `/api/user-status/`.
///
/// Ендпоінт захищений — потрібен `access`-токен у заголовку `Authorization`.
/// Сервер віддає пагінований список, беремо `results`.
class UserStatusApi extends BaseApi {
  UserStatusApi({super.dio, super.baseUrl});

  static const String _path = '/api/user-status/';

  /// Завантажує першу сторінку статусів.
  ///
  /// Кидає [AuthApiException] при будь-якій невдачі.
  Future<List<UserStatus>> fetchStatuses({required String accessToken}) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        url(_path),
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return [
        for (final item in asMapList(response.data?['results']))
          UserStatus.fromJson(item),
      ];
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося завантажити статуси'));
    }
  }

  /// Створює статус (`POST /api/user-status/`).
  ///
  /// [name] — готовий `{value, keys}` (зашифрований, якщо вибрані ключі).
  /// [on] не надсилаємо — сервер візьме власне значення за замовчуванням.
  /// Кидає [AuthApiException] при невдачі.
  Future<UserStatus> createStatus({
    required String accessToken,
    required LocalizedValue name,
  }) async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        url(_path),
        data: {'name': name.toJson()},
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      final data = response.data;
      if (data == null) {
        throw const AuthApiException('Сервер не повернув статус');
      }
      return UserStatus.fromJson(data);
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося завантажити статуси'));
    }
  }

  /// Перемикає статус `on`/`off` (`POST /api/user-status/<pk>/switch/`).
  ///
  /// Повертає оновлений статус. Кидає [AuthApiException] при невдачі.
  Future<UserStatus> switchStatus({
    required String accessToken,
    required int pk,
  }) async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        '${url(_path)}$pk/switch/',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      final data = response.data;
      if (data == null) {
        throw const AuthApiException('Сервер не повернув статус');
      }
      return UserStatus.fromJson(data);
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося завантажити статуси'));
    }
  }

  /// Видаляє статус (`DELETE /api/user-status/<pk>/`).
  ///
  /// Кидає [AuthApiException] при невдачі.
  Future<void> deleteStatus({
    required String accessToken,
    required int pk,
  }) async {
    try {
      await dio.delete<void>(
        '${url(_path)}$pk/',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося завантажити статуси'));
    }
  }

}
