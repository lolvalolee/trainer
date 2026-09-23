import 'package:dio/dio.dart';

import '../../domain/models/user_exercise.dart';
import '../../utils/json.dart';
import 'auth_api.dart';

/// Обгортка над `GET /api/user-exercise/`.
///
/// Ендпоінт захищений — потрібен `access`-токен у заголовку `Authorization`.
/// Токен приходить готовим аргументом: api-шар не знає, звідки він береться,
/// і не лізе у сховище. Це дозволяє тестувати його з будь-яким токеном.
class UserExerciseApi {
  UserExerciseApi({Dio? dio, String? baseUrl})
      : _dio = dio ?? Dio(),
        _baseUrl = baseUrl ?? AuthApi.defaultBaseUrl;

  static const String _path = '/api/user-exercise/';

  final Dio _dio;
  final String _baseUrl;

  /// Завантажує першу сторінку списку вправ.
  ///
  /// Пагінацію поки не проходимо: беремо лише `results` першої сторінки.
  /// Кидає [AuthApiException] при будь-якій невдачі, щоб кубіт мав один тип
  /// помилки для показу.
  Future<List<UserExercise>> fetchExercises({
    required String accessToken,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl$_path',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results'])
          .map(UserExercise.fromJson)
          .toList();
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
    }
  }

  /// Створює вправу (`POST /api/user-exercise/`).
  ///
  /// `name` — обʼєкт `{ "value": ..., "keys": [...] }`, як і віддає в GET:
  /// `value` — текст назви (за потреби вже зашифрований), `keys` — назви
  /// ключів шифрування. `extra_data` — довільний словник `{ name: value }`.
  Future<UserExercise> createExercise({
    required String accessToken,
    required String value,
    required List<String> keys,
    required Map<String, dynamic> extraData,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '$_baseUrl$_path',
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
        throw const AuthApiException('Порожня відповідь сервера');
      }
      return UserExercise.fromJson(data);
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
    }
  }

  /// Оновлює вправу (`PUT /api/user-exercise/{id}/`).
  ///
  /// Той самий формат `name`, що й при створенні. `extra_data` шлемо порожнім.
  Future<void> updateExercise({
    required String accessToken,
    required int id,
    required String value,
    required List<String> keys,
    required Map<String, dynamic> extraData,
  }) async {
    try {
      await _dio.put<Map<String, dynamic>>(
        '$_baseUrl$_path$id/',
        data: {
          'name': {'value': value, 'keys': keys},
          'extra_data': extraData,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
    }
  }

  /// Видаляє вправу (`DELETE /api/user-exercise/{id}/`).
  Future<void> deleteExercise({
    required String accessToken,
    required int id,
  }) async {
    try {
      await _dio.delete<Map<String, dynamic>>(
        '$_baseUrl$_path$id/',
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
        return 'Не вдалося завантажити вправи';
    }
  }
}
