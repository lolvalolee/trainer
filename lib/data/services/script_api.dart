import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../domain/models/script.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// A wrapper over `GET/DELETE /api/handler/` and
/// `POST /api/handler/<id>/execute/`.
///
/// The endpoint is protected — an `access` token in the `Authorization` header
/// is required. The server returns a paginated list; `results` is taken.
class ScriptApi extends BaseApi {
  ScriptApi({super.dio, super.baseUrl});

  static const String _path = '/api/handler/';

  /// Loads the first page of the script list.
  ///
  /// Throws [AuthApiException] on any failure.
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
      throw apiException(e, what: 'apiError.scriptsLoadFailed'.tr());
    }
  }

  /// Creates a handler script (`POST /api/handler/`).
  ///
  /// `max_outgoing_requests` is sent as it is (it may be `null` — then the
  /// server takes its own default).
  ///
  /// Throws [AuthApiException] on any failure.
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
      throw apiException(e, what: 'apiError.scriptsLoadFailed'.tr());
    }
  }

  /// Runs a script (`POST /api/handler/<id>/execute/`).
  ///
  /// Throws [AuthApiException] on any failure.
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
      throw apiException(e, what: 'apiError.scriptsLoadFailed'.tr());
    }
  }

  /// Deletes a script (`DELETE /api/handler/<id>/`).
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
      throw apiException(e, what: 'apiError.scriptsLoadFailed'.tr());
    }
  }
}
