import 'package:dio/dio.dart';

import '../../domain/models/habit.dart';
import '../../utils/json.dart';
import 'auth_api.dart';

/// Обгортка над `GET/POST /api/user-habit/`.
///
/// Ендпоінт захищений — потрібен `access`-токен у заголовку `Authorization`.
class HabitApi {
  HabitApi({Dio? dio, String? baseUrl})
      : _dio = dio ?? Dio(),
        _baseUrl = baseUrl ?? AuthApi.defaultBaseUrl;

  static const String _path = '/api/user-habit/';

  final Dio _dio;
  final String _baseUrl;

  /// Завантажує першу сторінку списку привычок (беремо лише `results`).
  ///
  /// Кидає [AuthApiException] при будь-якій невдачі.
  Future<List<Habit>> fetchHabits({required String accessToken}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl$_path',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results']).map(Habit.fromJson).toList();
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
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
      final response = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl$_path$id/',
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
      throw AuthApiException(_messageFor(e));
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
      final response = await _dio.post<Map<String, dynamic>>(
        '$_baseUrl$_path',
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
      throw AuthApiException(_messageFor(e));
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
      await _dio.post<void>(
        '$_baseUrl$_path$id/report/',
        data: {'date': date, 'status': status},
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
    }
  }

  String _messageFor(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['detail'] is String) {
      return data['detail'] as String;
    }
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return 'Сервер не відповідає. Перевірте зʼєднання';
      case DioExceptionType.connectionError:
        return 'Не вдалося зʼєднатися з сервером';
      default:
        return 'Не вдалося виконати запит до привычок';
    }
  }
}

