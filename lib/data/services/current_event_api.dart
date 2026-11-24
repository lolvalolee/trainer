import 'package:dio/dio.dart';

import '../../domain/models/event.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// A wrapper over `/api/event/`: current events (`current/`), events of a
/// particular regular event (`?regular_event=`), ending and deleting.
///
/// The endpoint is protected — an `access` token is required in the
/// `Authorization` header. The server returns a paginated list; the `results`
/// of the first page are used.
class CurrentEventApi extends BaseApi {
  CurrentEventApi({super.dio, super.baseUrl});

  static const String _path = '/api/event/current/';
  static const String _eventPath = '/api/event/';

  /// Loads the list of current (active) events.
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
      throw apiException(e, what: 'Не вдалося завантажити поточні событія');
    }
  }

  /// Loads the events linked to the regular event [regularEventId]
  /// (`GET /api/event/?regular_event=<id>`).
  ///
  /// Uses the `results` of the first page. Throws [AuthApiException] on
  /// failure.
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
      throw apiException(e, what: 'Не вдалося завантажити поточні событія');
    }
  }

  /// Loads every event starting within the range [startFrom]…[startBefore]
  /// (`GET /api/event/?ordering=start&start__gte=…&start__lt=…`).
  ///
  /// The range is half-open: `start__gte` for [startFrom], `start__lt` for the
  /// day after the end, so the last day is included too. The server filters by
  /// itself, so the calendar does not pull the whole history.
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
      throw apiException(e, what: 'Не вдалося завантажити поточні событія');
    }
  }

  /// Creates an event (`POST /api/event/`).
  ///
  /// `title` is the full `{value, keys}` object (possibly encrypted),
  /// `start`/`end` are ISO strings with the profile timezone offset (or `null`),
  /// `regularEvent` is the parent regular event id (or `null`), and `extraData`
  /// is an arbitrary map the server stores as is.
  ///
  /// Throws [AuthApiException] on any failure.
  Future<Event> createEvent({
    required String accessToken,
    /// `null` clears the name: the server receives `"title": null` and decides.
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
      throw apiException(e, what: 'Не вдалося завантажити поточні событія');
    }
  }

  /// Updates an event (`PATCH /api/event/<id>/`).
  ///
  /// Only the given fields are sent — the rest keep their server values.
  /// Throws [AuthApiException] on any failure.
  Future<Event> updateEvent({
    required String accessToken,
    required int id,
    Map<String, dynamic>? title,
    /// The name was cleared on purpose: `"title": null` goes into the body.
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
      throw apiException(e, what: 'Не вдалося завантажити поточні событія');
    }
  }

  /// Loads a single event (`GET /api/event/<id>/`).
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
      throw apiException(e, what: 'Не вдалося завантажити поточні событія');
    }
  }

  /// The create/update request body: only what was actually passed.
  ///
  /// A field not passed (`null`) **does not enter** the body (for `PATCH` that
  /// is the diff: not touched means the server value stays).
  ///
  /// `title: null` is a special case: it carries a **deliberate clearing**
  /// (`"title": null`), so it enters the body whenever it is explicit via
  /// [clearTitle]. `extra_data` is always sent whole (an empty map means clear),
  /// since otherwise there would be no way to remove a field.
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

  /// Ends an event (`POST /api/event/<id>/end/`).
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
      throw apiException(e, what: 'Не вдалося завантажити поточні событія');
    }
  }

  /// Deletes an event (`DELETE /api/event/<id>/`).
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
      throw apiException(e, what: 'Не вдалося завантажити поточні событія');
    }
  }

}
