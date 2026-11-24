import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../domain/models/habit.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// A wrapper over `GET/POST /api/user-habit/`.
///
/// The endpoint is protected — an `access` token in the `Authorization` header
/// is required.
class HabitApi extends BaseApi {
  HabitApi({super.dio, super.baseUrl});

  static const String _path = '/api/user-habit/';

  /// Loads the first page of the habit list (only `results` are taken).
  ///
  /// Throws [AuthApiException] on any failure.
  Future<List<Habit>> fetchHabits({required String accessToken}) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        url(_path),
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results']).map(Habit.fromJson).toList();
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.habitsLoadFailed'.tr());
    }
  }

  /// Loads one habit by id (`GET /api/user-habit/<id>/`).
  ///
  /// Throws [AuthApiException] on any failure.
  Future<Habit> fetchHabit({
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
        throw AuthApiException('apiError.emptyResponse'.tr());
      }
      return Habit.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.habitsLoadFailed'.tr());
    }
  }

  /// Creates a habit (`POST /api/user-habit/`).
  ///
  /// `value` is the name (already encrypted with the chosen keys, or open when
  /// no key was chosen), `keys` the names of those keys in encryption order (an
  /// empty list — no encryption). [countPerDay] is the number per day; when it
  /// is `null` the field is not sent at all.
  ///
  /// Throws [AuthApiException] on any failure.
  Future<Habit> createHabit({
    required String accessToken,
    required String value,
    required List<String> keys,
    int? countPerDay,
  }) async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        url(_path),
        data: {
          'name': {'value': value, 'keys': keys},
          if (countPerDay != null) 'count_daily': countPerDay,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
      final data = response.data;
      if (data == null) {
        throw AuthApiException('apiError.emptyResponse'.tr());
      }
      return Habit.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.habitsLoadFailed'.tr());
    }
  }

  /// Sends a habit completion report (`POST /api/user-habit/<id>/report/`).
  ///
  /// `date` is a ready ISO string with the user's zone offset, `status` one of
  /// `completed` / `skipped` / `failed`.
  ///
  /// Throws [AuthApiException] on any failure.
  Future<void> report({
    required String accessToken,
    required int id,
    required String date,
    required String status,
  }) async {
    try {
      await dio.post<void>(
        '${url(_path)}$id/report/',
        data: {'date': date, 'status': status},
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.habitsLoadFailed'.tr());
    }
  }
}
