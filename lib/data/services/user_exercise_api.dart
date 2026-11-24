import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../domain/models/user_exercise.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// A wrapper over `GET /api/user-exercise/`.
///
/// The endpoint is protected — an `access` token in the `Authorization` header
/// is required. The token arrives as a ready argument: the api layer does not
/// know where it comes from and does not reach into storage. That makes it
/// testable with any token.
class UserExerciseApi extends BaseApi {
  UserExerciseApi({super.dio, super.baseUrl});

  static const String _path = '/api/user-exercise/';

  /// Loads the first page of the exercise list.
  ///
  /// Pagination is not walked yet: only the first page's `results` are taken.
  /// Throws [AuthApiException] on any failure, so the cubit has a single error
  /// type to show.
  Future<List<UserExercise>> fetchExercises({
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
          .map(UserExercise.fromJson)
          .toList();
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.exercisesLoadFailed'.tr());
    }
  }

  /// Creates an exercise (`POST /api/user-exercise/`).
  ///
  /// `name` is a `{ "value": ..., "keys": [...] }` object, as in GET: `value`
  /// is the name text (already encrypted when needed), `keys` the encryption
  /// key names. `extra_data` is an arbitrary map `{ name: value }`.
  Future<UserExercise> createExercise({
    required String accessToken,
    required String value,
    required List<String> keys,
    required Map<String, dynamic> extraData,
  }) async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        url(_path),
        data: {
          'name': {'value': value, 'keys': keys},
          'extra_data': extraData,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
      final data = response.data;
      if (data == null) {
        throw AuthApiException('apiError.emptyResponse'.tr());
      }
      return UserExercise.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.exercisesLoadFailed'.tr());
    }
  }

  /// Updates an exercise (`PUT /api/user-exercise/{id}/`).
  ///
  /// The same `name` format as on creation. `extra_data` is sent empty.
  /// `PUT` is a full replacement, so `name` always goes:
  /// - [clearName] — `"name": null`;
  /// - [value] is given — a new `{value, keys}`;
  /// - neither is — the current name **unchanged** (passed by [keepName]).
  ///
  /// Sending "not touched" as "do not send the field" is not allowed here:
  /// `PUT` without `name` wipes it. `keepName` is the `{value, keys}` exactly
  /// as it came from the server, and it cannot be rebuilt on the client
  /// (encryption would lose the keys).
  Future<void> updateExercise({
    required String accessToken,
    required int id,
    String? value,
    List<String>? keys,
    bool clearName = false,
    Map<String, dynamic>? keepName,
    required Map<String, dynamic> extraData,
  }) async {
    try {
      await dio.put<Map<String, dynamic>>(
        '${url(_path)}$id/',
        data: {
          if (clearName)
            'name': null
          else if (value != null)
            'name': {'value': value, 'keys': keys ?? const <String>[]}
          else
            'name': keepName,
          'extra_data': extraData,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.exercisesLoadFailed'.tr());
    }
  }

  /// Deletes an exercise (`DELETE /api/user-exercise/{id}/`).
  Future<void> deleteExercise({
    required String accessToken,
    required int id,
  }) async {
    try {
      await dio.delete<Map<String, dynamic>>(
        '${url(_path)}$id/',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.exercisesLoadFailed'.tr());
    }
  }
}
