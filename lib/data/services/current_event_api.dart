import 'package:dio/dio.dart';

import '../../domain/models/event.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// Обгортка над `/api/event/`: поточні події (`current/`), події конкретної
/// регулярної події (`?regular_event=`), завершення й видалення.
///
/// Ендпоінт захищений — потрібен `access`-токен у заголовку `Authorization`.
/// Сервер віддає пагінований список, беремо `results` першої сторінки.
class CurrentEventApi extends BaseApi {
  CurrentEventApi({super.dio, super.baseUrl});

  static const String _path = '/api/event/current/';
  static const String _eventPath = '/api/event/';

  /// Завантажує список поточних (активних) событий.
  Future<List<Event>> fetchEvents({required String accessToken}) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        url(_path),
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results']).map(Event.fromJson).toList();
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося завантажити поточні событія'));
    }
  }

  /// Завантажує події, привʼязані до регулярної події [regularEventId]
  /// (`GET /api/event/?regular_event=<id>`).
  ///
  /// Бере `results` першої сторінки. Кидає [AuthApiException] при невдачі.
  Future<List<Event>> fetchEventsByRegularEvent({
    required String accessToken,
    required int regularEventId,
  }) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        '$baseUrl$_eventPath',
        queryParameters: {'regular_event': regularEventId},
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results']).map(Event.fromJson).toList();
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося завантажити поточні событія'));
    }
  }

  /// Завантажує всі події, що починаються в діапазоні [from]…[to]
  /// (`GET /api/event/?ordering=start&start__gte=…&start__lt=…`).
  ///
  /// Діапазон — половина відкрита: `start__gte` для [from], `start__lt` для
  /// наступного дня після [to], щоб день [to] теж потрапив. Сервер фільтрує
  /// сам, тож календар не тягне всю історію.
  Future<List<Event>> fetchEventsBetween({
    required String accessToken,
    required String startFrom,
    required String startBefore,
  }) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        '$baseUrl$_eventPath',
        queryParameters: {
          'ordering': 'start',
          'start__gte': startFrom,
          'start__lt': startBefore,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results']).map(Event.fromJson).toList();
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося завантажити поточні событія'));
    }
  }

  /// Створює событие (`POST /api/event/`).
  ///
  /// `title` — повний обʼєкт `{value, keys}` (може бути зашифрованим),
  /// `start`/`end` — ISO-рядки з офсетом зони профілю (або `null`).
  /// `regularEvent` — id батьківської регулярної події (або `null`).
  /// `extraData` — довільний словник, сервер кладе його як є.
  ///
  /// Кидає [AuthApiException] при будь-якій невдачі.
  Future<Event> createEvent({
    required String accessToken,
    /// `null` — назву очищено, сервер отримає `"title": null` і сам вирішить.
    required Map<String, dynamic>? title,
    String? start,
    String? end,
    int? regularEvent,
    Map<String, dynamic>? extraData,
  }) async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        '$baseUrl$_eventPath',
        data: _eventBody(
          title: title,
          clearTitle: title == null,
          start: start,
          end: end,
          regularEvent: regularEvent,
          extraData: extraData,
        ),
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
      final data = response.data;
      if (data == null) {
        throw const AuthApiException('Порожня відповідь сервера');
      }
      return Event.fromJson(data);
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося завантажити поточні событія'));
    }
  }

  /// Оновлює событие (`PATCH /api/event/<id>/`).
  ///
  /// Надсилаємо лише передані поля — решта на сервері лишається як була.
  /// Кидає [AuthApiException] при будь-якій невдачі.
  Future<Event> updateEvent({
    required String accessToken,
    required int id,
    Map<String, dynamic>? title,
    /// Назву свідомо очищено: у тіло піде `"title": null`.
    bool clearTitle = false,
    String? start,
    String? end,
    int? regularEvent,
    Map<String, dynamic>? extraData,
  }) async {
    try {
      final response = await dio.patch<Map<String, dynamic>>(
        '$baseUrl$_eventPath$id/',
        data: _eventBody(
          title: title,
          start: start,
          end: end,
          regularEvent: regularEvent,
          extraData: extraData,
        ),
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
      final data = response.data;
      if (data == null) {
        throw const AuthApiException('Порожня відповідь сервера');
      }
      return Event.fromJson(data);
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося завантажити поточні событія'));
    }
  }

  /// Завантажує одне событие (`GET /api/event/<id>/`).
  Future<Event> fetchEvent({
    required String accessToken,
    required int id,
  }) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        '$baseUrl$_eventPath$id/',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
      final data = response.data;
      if (data == null) {
        throw const AuthApiException('Порожня відповідь сервера');
      }
      return Event.fromJson(data);
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося завантажити поточні событія'));
    }
  }

  /// Тіло запиту на створення/оновлення: лише те, що реально передали.
  ///
  /// Поле не передали (`null`) — у тіло воно **не входить** (для `PATCH` це
  /// і є диф: не чіпали → серверне значення лишається).
  ///
  /// `title: null` — окремий випадок: так передають **свідоме очищення**
  /// (`"title": null`), тому він входить у тіло завжди, коли явно вказаний
  /// через [clearTitle]. `extra_data` теж іде цілком (порожній словник =
  /// очистити), бо інакше не було б способу прибрати поле.
  Map<String, dynamic> _eventBody({
    Map<String, dynamic>? title,
    bool clearTitle = false,
    String? start,
    String? end,
    int? regularEvent,
    Map<String, dynamic>? extraData,
  }) =>
      {
        if (clearTitle) 'title': null else if (title != null) 'title': title,
        if (start != null) 'start': start,
        if (end != null) 'end': end,
        if (regularEvent != null) 'regular_event': regularEvent,
        if (extraData != null) 'extra_data': extraData,
      };

  /// Завершує событие (`POST /api/event/<id>/end/`).
  Future<void> endEvent({
    required String accessToken,
    required int id,
    required String end,
  }) async {
    try {
      await dio.post<void>(
        '$baseUrl$_eventPath$id/end/',
        data: {'end': end},
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося завантажити поточні событія'));
    }
  }

  /// Удаляет событие (`DELETE /api/event/<id>/`).
  Future<void> deleteEvent({
    required String accessToken,
    required int id,
  }) async {
    try {
      await dio.delete<void>(
        '$baseUrl$_eventPath$id/',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося завантажити поточні событія'));
    }
  }

}
