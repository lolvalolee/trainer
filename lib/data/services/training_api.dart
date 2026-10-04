import 'package:dio/dio.dart';

import '../../domain/models/training.dart';
import '../../utils/json.dart';
import 'auth_api.dart';

/// Обгортка над `GET /api/user-training/`.
///
/// Ендпоінт захищений — потрібен `access`-токен у заголовку `Authorization`.
/// Токен приходить готовим аргументом, щоб api-шар не знав про сховище.
class TrainingApi {
  TrainingApi({Dio? dio, String? baseUrl})
      : _dio = dio ?? Dio(),
        _baseUrl = baseUrl ?? AuthApi.defaultBaseUrl;

  static const String _path = '/api/user-training/';
  static const String _exercisePath = '/api/user-training-exercise/';

  final Dio _dio;
  final String _baseUrl;

  /// Завантажує першу сторінку списку тренувань.
  ///
  /// Пагінацію поки не проходимо: беремо лише `results` першої сторінки.
  /// Кидає [AuthApiException] при будь-якій невдачі.
  Future<List<Training>> fetchTrainings({required String accessToken}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl$_path',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results'])
          .map(Training.fromJson)
          .toList();
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
    }
  }

  /// Завантажує одне тренування за id (`GET /api/user-training/{id}/`).
  ///
  /// Детальний ендпоінт повертає сам обʼєкт (без пагінації). Слеш у кінці
  /// обовʼязковий — без нього сервер відповідає редиректом.
  Future<Training> fetchTraining({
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
        throw const AuthApiException('Порожня відповідь тренування');
      }
      return Training.fromJson(data);
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
    }
  }

  /// Створює тренування (`POST /api/user-training/`).
  ///
  /// `exercises` — список призначень `{ user_exercise, count, position }`.
  /// `event` — обʼєкт події (`{ title: {value, keys}, start, end }`) або `null`.
  /// `mainPageDisplay` — межі показу на головній
  /// (`{ display_from, display_to }`) або `null`, якщо час не задано.
  /// Слеш у кінці обовʼязковий. Кидає [AuthApiException] при невдачі.
  Future<Training> createTraining({
    required String accessToken,
    required List<Map<String, dynamic>> exercises,
    required Map<String, dynamic>? event,
    required Map<String, dynamic>? mainPageDisplay,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '$_baseUrl$_path',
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
        throw const AuthApiException('Порожня відповідь сервера');
      }
      return Training.fromJson(data);
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
    }
  }

  /// Позначає призначення вправи виконаним.
  ///
  /// `PATCH /api/user-training-exercise/{id}/` з `done: true` і
  /// `count_done`, рівним плану `count`. Слеш у кінці обовʼязковий.
  /// Відповідь не розбираємо: UI все одно перезавантажить тренування.
  Future<void> markExerciseDone({
    required String accessToken,
    required int exerciseId,
    required int count,
  }) async {
    try {
      await _dio.patch<Map<String, dynamic>>(
        '$_baseUrl$_exercisePath$exerciseId/',
        data: {'done': true, 'count_done': count},
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
    }
  }

  /// Позначає призначення вправи пропущеним.
  ///
  /// `PATCH /api/user-training-exercise/{id}/` з `extra_data`, де до наявних
  /// ключів додано `skipped: 'on'`. Наявні дані не затираються — інакше кожен
  /// пропуск стирав би все, що сервер зберіг раніше.
  Future<void> markExerciseSkipped({
    required String accessToken,
    required int exerciseId,
    required Map<String, dynamic> extraData,
  }) async {
    try {
      await _dio.patch<Map<String, dynamic>>(
        '$_baseUrl$_exercisePath$exerciseId/',
        data: {'extra_data': extraData},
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
        return 'Не вдалося завантажити тренування';
    }
  }
}

