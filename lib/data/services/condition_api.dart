import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../domain/models/condition.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// A wrapper over `GET /api/condition/`.
///
/// The endpoint is protected — an `access` token in the `Authorization` header
/// is required. The server returns a paginated list; `results` is taken.
class ConditionApi extends BaseApi {
  ConditionApi({super.dio, super.baseUrl});

  static const String _path = '/api/condition/';

  /// Loads the conditions linked to the [objectId] of type [contentType].
  ///
  /// The `object_id` + `content_type` filters are exactly what the server
  /// expects for the conditions of a single object (a particular habit, say).
  ///
  /// Throws [AuthApiException] on any failure.
  Future<List<Condition>> fetchConditions({
    required String accessToken,
    required int objectId,
    required int contentType,
  }) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        url(_path),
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
      throw apiException(e, what: 'apiError.conditionsLoadFailed'.tr());
    }
  }

  /// Loads every condition without filters (`GET /api/condition/`).
  ///
  /// Throws [AuthApiException] on any failure.
  Future<List<Condition>> fetchAllConditions({
    required String accessToken,
  }) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        url(_path),
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results'])
          .map(Condition.fromJson)
          .toList();
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.conditionsLoadFailed'.tr());
    }
  }

  /// Creates a condition (`POST /api/condition/`).
  ///
  /// Only what a habit rule needs is sent: the section, the object
  /// (`object_id` + `content_type`), the event (`case`) and the action
  /// (`action`). [extraData] holds the optional rule parameters (e.g.
  /// `not_reported_till`); when it is not passed an empty object is sent.
  ///
  /// Throws [AuthApiException] on any failure.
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
      await dio.post<void>(
        url(_path),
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
      throw apiException(e, what: 'apiError.conditionsLoadFailed'.tr());
    }
  }

  /// Deletes a condition (`DELETE /api/condition/<id>/`).
  Future<void> deleteCondition({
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
      throw apiException(e, what: 'apiError.conditionsLoadFailed'.tr());
    }
  }
}
