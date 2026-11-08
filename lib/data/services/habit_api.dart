import 'package:dio/dio.dart';

import '../../domain/models/habit.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// Обгортка над `GET/POST /api/user-habit/`.
///
/// Ендпоінт захищений — потрібен `access`-токен у заголовку `Authorization`.
class HabitApi extends BaseApi {
  HabitApi({super.dio, super.baseUrl});

  static const String _path = '/api/user-habit/';

  /// Завантажує першу сторінку списку привычок (беремо лише `results`).
  ///
  /// Кидає [AuthApiException] при будь-якій невдачі.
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
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося виконати запит до привычок'));
    }
  }

  /// Завантажує одну привычку за id (`GET /api/user-habit/<id>/`).
  ///
  /// Кидає [AuthApiException] при будь-якій невдачі.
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
        throw const AuthApiException('Порожня відповідь сервера');
      }
      return Habit.fromJson(data);
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося виконати запит до привычок'));
    }
  }

  /// Створює привычку (`POST /api/user-habit/`).
  ///
  /// `value` — назва (уже зашифрована вибраними ключами, або відкрита, якщо
  /// ключів не вибрано), `keys` — назви цих ключів у порядку шифрування
  /// (порожній список — без шифрування). [countPerDay] — кількість на день;
  /// якщо `null`, поле взагалі не надсилаємо.
  ///
  /// Кидає [AuthApiException] при будь-якій невдачі.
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
        throw const AuthApiException('Порожня відповідь сервера');
      }
      return Habit.fromJson(data);
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося виконати запит до привычок'));
    }
  }

  /// Надсилає звіт про виконання привычки
  /// (`POST /api/user-habit/<id>/report/`).
  ///
  /// `date` — уже готовий ISO-рядок з офсетом зони користувача, `status` —
  /// один зі `completed` / `skipped` / `failed`.
  ///
  /// Кидає [AuthApiException] при будь-якій невдачі.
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
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося виконати запит до привычок'));
    }
  }

}

