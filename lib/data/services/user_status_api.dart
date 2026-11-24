import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../domain/models/localized_value.dart';
import '../../domain/models/user_status.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// A wrapper over `/api/user-status/`.
///
/// The endpoint is protected — an `access` token in the `Authorization` header
/// is required. The server returns a paginated list; `results` is taken.
class UserStatusApi extends BaseApi {
  UserStatusApi({super.dio, super.baseUrl});

  static const String _path = '/api/user-status/';

  /// Loads the first page of statuses.
  ///
  /// Throws [AuthApiException] on any failure.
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
      throw apiException(e, what: 'apiError.statusesLoadFailed'.tr());
    }
  }

  /// Creates a status (`POST /api/user-status/`).
  ///
  /// [name] is a ready `{value, keys}` (encrypted when keys were chosen).
  /// [on] is not sent — the server takes its own default.
  /// Throws [AuthApiException] on failure.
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
        throw AuthApiException('apiError.statusesLoadFailed'.tr());
      }
      return UserStatus.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.statusesLoadFailed'.tr());
    }
  }

  /// Switches the status `on`/`off` (`POST /api/user-status/<pk>/switch/`).
  ///
  /// Returns the updated status. Throws [AuthApiException] on failure.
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
        throw AuthApiException('apiError.statusesLoadFailed'.tr());
      }
      return UserStatus.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.statusesLoadFailed'.tr());
    }
  }

  /// Deletes a status (`DELETE /api/user-status/<pk>/`).
  ///
  /// Throws [AuthApiException] on failure.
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
      throw apiException(e, what: 'apiError.statusesLoadFailed'.tr());
    }
  }
}
