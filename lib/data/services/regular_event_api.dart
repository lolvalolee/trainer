import 'package:dio/dio.dart';

import '../../domain/models/regular_event.dart';
import '../../domain/models/tag.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// Обгортка над `GET/POST/PATCH/DELETE /api/regular-event/` і `GET /api/tag/`.
///
/// Ендпоінт захищений — потрібен `access`-токен у заголовку `Authorization`.
/// Токен приходить готовим аргументом: api-шар не знає, звідки він береться.
class RegularEventApi extends BaseApi {
  RegularEventApi({super.dio, super.baseUrl});

  static const String _path = '/api/regular-event/';
  static const String _tagPath = '/api/tag/';

  /// Завантажує першу сторінку списку регулярних подій.
  ///
  /// Пагінацію поки не проходимо: беремо лише `results` першої сторінки.
  /// Кидає [AuthApiException] при будь-якій невдачі.
  Future<List<RegularEvent>> fetchEvents({required String accessToken}) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        url(_path),
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results'])
          .map(RegularEvent.fromJson)
          .toList();
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося виконати запит до регулярних подій'));
    }
  }

  /// Створює регулярну подію (`POST /api/regular-event/`).
  ///
  /// `value` — назва (уже зашифрована вибраними ключами, або відкрита),
  /// `keys` — назви ключів у порядку шифрування. `tags` — назви тегів
  /// (сервер створює відсутні сам).
  ///
  /// Кидає [AuthApiException] при будь-якій невдачі.
  Future<RegularEvent> createEvent({
    required String accessToken,
    required String value,
    required List<String> keys,
    required List<String> tags,
    bool? public,
    int? maxDuration,
    bool? durationRequired,
  }) async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        url(_path),
        data: {
          'name': {'value': value, 'keys': keys},
          'tags': tags,
          if (public != null) 'public': public,
          if (maxDuration != null) 'max_duration': maxDuration,
          if (durationRequired != null) 'duration_required': durationRequired,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
      final data = response.data;
      if (data == null) {
        throw const AuthApiException('Порожня відповідь сервера');
      }
      return RegularEvent.fromJson(data);
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося виконати запит до регулярних подій'));
    }
  }

  /// Оновлює регулярну подію (`PATCH /api/regular-event/<id>/`).
  ///
  /// Передаємо лише змінені поля: `value` + `keys` (назва), `tags`, `public`.
  /// Кидає [AuthApiException] при будь-якій невдачі.
  /// Оновлює регулярну подію (`PATCH /api/regular-event/<id>/`).
  ///
  /// `PATCH` — диф: назву не чіпали → [value]/[keys] `null` і поля в тілі
  /// немає; очистили → [clearName] і в тіло йде `"name": null`.
  Future<RegularEvent> updateEvent({
    required String accessToken,
    required int id,
    String? value,
    List<String>? keys,
    bool clearName = false,
    required List<String> tags,
    bool? public,
  }) async {
    try {
      final response = await dio.patch<Map<String, dynamic>>(
        '${url(_path)}$id/',
        data: {
          if (clearName)
            'name': null
          else if (value != null)
            'name': {'value': value, 'keys': keys ?? const <String>[]},
          'tags': tags,
          if (public != null) 'public': public,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
      final data = response.data;
      if (data == null) {
        throw const AuthApiException('Порожня відповідь сервера');
      }
      return RegularEvent.fromJson(data);
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося виконати запит до регулярних подій'));
    }
  }

  /// Видаляє регулярну подію (`DELETE /api/regular-event/<id>/`).
  Future<void> deleteEvent({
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
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося виконати запит до регулярних подій'));
    }
  }

  /// Запускає регулярну подію (`POST /api/regular-event/<id>/start/`).
  ///
  /// `title` — повна копія назви події (`{value, keys}`, як вона прийшла з
  /// сервера), `start` — час старту у форматі з офсетом зони профілю.
  ///
  /// Кидає [AuthApiException] при будь-якій невдачі.
  Future<void> startEvent({
    required String accessToken,
    required int id,
    required String title,
    required List<String> titleKeys,
    required String start,
  }) async {
    try {
      await dio.post<void>(
        '${url(_path)}$id/start/',
        data: {
          'title': {'value': title, 'keys': titleKeys},
          'start': start,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося виконати запит до регулярних подій'));
    }
  }

  /// Завершує регулярну подію (`POST /api/regular-event/<id>/end/`).
  ///
  /// `end` — час завершення у форматі з офсетом зони профілю (той самий, що
  /// й в інших datetime-полях). Кидає [AuthApiException] при будь-якій невдачі.
  Future<void> endEvent({
    required String accessToken,
    required int id,
    required String end,
  }) async {
    try {
      await dio.post<void>(
        '${url(_path)}$id/end/',
        data: {'end': end},
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося виконати запит до регулярних подій'));
    }
  }

  /// Завантажує список тегів (`GET /api/tag/`).
  ///
  /// Теги не шифруються — це звичайні назви. Кидає [AuthApiException].
  Future<List<Tag>> fetchTags({required String accessToken}) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        '$baseUrl$_tagPath',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results']).map(Tag.fromJson).toList();
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося виконати запит до регулярних подій'));
    }
  }

}
