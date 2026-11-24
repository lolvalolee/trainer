import 'package:dio/dio.dart';

import '../../domain/models/localized_value.dart';
import '../../domain/models/sub_task.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// A wrapper over sub-tasks: `/api/subtask/` and the nested regular event path.
///
/// A sub-task is a standalone entity, while belonging to an event is an m2m
/// **link**, so the paths are split:
/// - **create and link** — `POST /api/regular-event/<pk>/sub-task/`
///   (the owner is in the path, not the body: it cannot be made inconsistent
///   with permissions);
/// - **read** — `GET /api/subtask/?regular_event=<id>`;
/// - **update** — `PUT /api/subtask/<pk>/`;
/// - **delete** — `DELETE /api/subtask/<pk>/`.
///
/// Endpoint quirks, verified against a live server:
/// - `POST` to the nested path answers **200** and returns the created object;
/// - **`PATCH` is not supported** (404) — editing goes through `PUT`, a full
///   replacement of the fields;
/// - `title` is required, `description` is optional; both are encrypted
///   (`{value, keys}`);
/// - `status` is one of `new`, `planned`, `in_progress`, `done`, `complete`.
class SubTaskApi extends BaseApi {
  SubTaskApi({super.dio, super.baseUrl});

  /// The sub-task collection — `GET` / `PUT` / `DELETE` by `id`.
  static const String _path = '/api/subtask/';

  /// The nested regular event path — creation with a link.
  static String _byRegularEventPath(int regularEventId) =>
      '/api/regular-event/$regularEventId/sub-task/';

  /// Loads the sub-tasks of the regular event [regularEventId].
  Future<List<SubTask>> fetchByRegularEvent({
    required String accessToken,
    required int regularEventId,
  }) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        url(_path),
        queryParameters: {'regular_event': regularEventId},
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results'])
          .map(SubTask.fromJson)
          .toList();
    } on DioException catch (e) {
      throw apiException(e, what: 'Could not load the sub-tasks');
    }
  }

  /// Creates a sub-task and links it to the regular event [regularEventId].
  ///
  /// The owner goes **into the path** (`POST /api/regular-event/<pk>/sub-task/`)
  /// rather than as a body field — so it cannot be made inconsistent with
  /// permissions.
  ///
  /// [title] and [description] are ready `{value, keys}` (encrypted when keys
  /// are chosen); `description == null` means the field is not sent.
  Future<SubTask> create({
    required String accessToken,
    required int regularEventId,
    required LocalizedValue title,
    LocalizedValue? description,
    required String status,
  }) async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        url(_byRegularEventPath(regularEventId)),
        data: {
          'title': title.toJson(),
          if (description != null) 'description': description.toJson(),
          'status': status,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      final data = response.data;
      if (data == null) {
        throw const AuthApiException('The server returned no sub-task');
      }
      return SubTask.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'Could not create the sub-task');
    }
  }

  /// Updates a sub-task fully (`PUT /api/subtask/<pk>/`).
  ///
  /// The server rejects `PATCH`, so every field is sent, exactly as on
  /// creation.
  Future<SubTask> update({
    required String accessToken,
    required int pk,
    required LocalizedValue title,
    LocalizedValue? description,
    required String status,
  }) async {
    try {
      final response = await dio.put<Map<String, dynamic>>(
        '${url(_path)}$pk/',
        data: {
          'title': title.toJson(),
          'description': description?.toJson(),
          'status': status,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      final data = response.data;
      if (data == null) {
        throw const AuthApiException('The server returned no sub-task');
      }
      return SubTask.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'Could not update the sub-task');
    }
  }

  /// Deletes a sub-task (`DELETE /api/subtask/<pk>/`).
  Future<void> delete({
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
      throw apiException(e, what: 'Could not delete the sub-task');
    }
  }
}
