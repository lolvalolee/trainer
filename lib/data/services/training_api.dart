import 'package:dio/dio.dart';

import '../../domain/models/training.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// A wrapper over `GET /api/user-training/`.
///
/// The endpoint is protected — an `access` token is required in the
/// `Authorization` header. The token arrives as a ready argument, so the api
/// layer knows nothing about the storage.
class TrainingApi extends BaseApi {
  TrainingApi({super.dio, super.baseUrl});

  static const String _path = '/api/user-training/';
  static const String _exercisePath = '/api/user-training-exercise/';

  /// Loads the first page of the training list.
  ///
  /// Pagination is not walked yet: only the `results` of the first page are
  /// used. Throws [AuthApiException] on any failure.
  Future<List<Training>> fetchTrainings({required String accessToken}) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        url(_path),
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results'])
          .map(Training.fromJson)
          .toList();
    } on DioException catch (e) {
      throw apiException(e, what: 'Could not load the training');
    }
  }

  /// Loads a single training by id (`GET /api/user-training/{id}/`).
  ///
  /// The detail endpoint returns the object itself (no pagination). The trailing
  /// slash is required — without it the server answers with a redirect.
  Future<Training> fetchTraining({
    required String accessToken,
    required int id,
  }) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        '${url(_path)}$id/',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
      final data = response.data;
      if (data == null) {
        throw const AuthApiException('Empty training response');
      }
      return Training.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'Could not load the training');
    }
  }

  /// Creates a training (`POST /api/user-training/`).
  ///
  /// `exercises` is a list of assignments `{ user_exercise, count, position }`.
  /// `event` is the event object (`{ title: {value, keys}, start, end }`) or
  /// `null`. `mainPageDisplay` is the home page visibility window
  /// (`{ display_from, display_to }`) or `null` when no time is set.
  /// The trailing slash is required. Throws [AuthApiException] on failure.
  Future<Training> createTraining({
    required String accessToken,
    required List<Map<String, dynamic>> exercises,
    required Map<String, dynamic>? event,
    required Map<String, dynamic>? mainPageDisplay,
  }) async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        url(_path),
        data: {
          'user_training_exercises': exercises,
          'event': event,
          'main_page_display': mainPageDisplay,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
      final data = response.data;
      if (data == null) {
        throw const AuthApiException('Empty server response');
      }
      return Training.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'Could not load the training');
    }
  }

  /// Marks an exercise assignment as done.
  ///
  /// `PATCH /api/user-training-exercise/{id}/` with `done: true` and
  /// `count_done` equal to the planned `count`. The trailing slash is required.
  /// The response is not parsed: the UI reloads the training anyway.
  Future<void> markExerciseDone({
    required String accessToken,
    required int exerciseId,
    required int count,
  }) async {
    try {
      await dio.patch<Map<String, dynamic>>(
        '$baseUrl$_exercisePath$exerciseId/',
        data: {'done': true, 'count_done': count},
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw apiException(e, what: 'Could not load the training');
    }
  }

  /// Marks an exercise assignment as skipped.
  ///
  /// `PATCH /api/user-training-exercise/{id}/` with `extra_data` where
  /// `skipped: 'on'` is added to the existing keys. Existing data is not
  /// overwritten — otherwise every skip would wipe everything the server kept
  /// before.
  Future<void> markExerciseSkipped({
    required String accessToken,
    required int exerciseId,
    required Map<String, dynamic> extraData,
  }) async {
    try {
      await dio.patch<Map<String, dynamic>>(
        '$baseUrl$_exercisePath$exerciseId/',
        data: {'extra_data': extraData},
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw apiException(e, what: 'Could not load the training');
    }
  }

}

