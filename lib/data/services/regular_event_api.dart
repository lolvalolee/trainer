import 'package:dio/dio.dart';

import '../../domain/models/regular_event.dart';
import '../../domain/models/tag.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// A wrapper over `GET/POST/PATCH/DELETE /api/regular-event/` and
/// `GET /api/tag/`.
///
/// The endpoint is protected — an `access` token is required in the
/// `Authorization` header. The token arrives as a ready argument: the api layer
/// does not know where it comes from.
class RegularEventApi extends BaseApi {
  RegularEventApi({super.dio, super.baseUrl});

  static const String _path = '/api/regular-event/';
  static const String _tagPath = '/api/tag/';

  /// Loads the first page of the regular event list.
  ///
  /// Pagination is not walked yet: only the `results` of the first page are
  /// used. Throws [AuthApiException] on any failure.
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
      throw apiException(e,
          what: 'Could not complete the regular event request');
    }
  }

  /// Creates a regular event (`POST /api/regular-event/`).
  ///
  /// `value` is the name (already encrypted with the chosen keys, or plain),
  /// `keys` are the key names in encryption order, `tags` are tag names (the
  /// server creates the missing ones itself).
  ///
  /// Throws [AuthApiException] on any failure.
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
        throw const AuthApiException('Empty server response');
      }
      return RegularEvent.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e,
          what: 'Could not complete the regular event request');
    }
  }

  /// Updates a regular event (`PATCH /api/regular-event/<id>/`).
  ///
  /// `PATCH` is a diff: the name was not touched means [value]/[keys] are
  /// `null` and the field is absent from the body; it was cleared means
  /// [clearName] and `"name": null` goes into the body.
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
        throw const AuthApiException('Empty server response');
      }
      return RegularEvent.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e,
          what: 'Could not complete the regular event request');
    }
  }

  /// Deletes a regular event (`DELETE /api/regular-event/<id>/`).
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
      throw apiException(e,
          what: 'Could not complete the regular event request');
    }
  }

  /// Starts a regular event (`POST /api/regular-event/<id>/start/`).
  ///
  /// `title` is a full copy of the event name (`{value, keys}`, as it came from
  /// the server), `start` is the start time with the profile timezone offset.
  ///
  /// Throws [AuthApiException] on any failure.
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
      throw apiException(e,
          what: 'Could not complete the regular event request');
    }
  }

  /// Ends a regular event (`POST /api/regular-event/<id>/end/`).
  ///
  /// `end` is the end time with the profile timezone offset (the same format as
  /// every other datetime field). Throws [AuthApiException] on any failure.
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
      throw apiException(e,
          what: 'Could not complete the regular event request');
    }
  }

  /// Loads the tag list (`GET /api/tag/`).
  ///
  /// Tags are not encrypted — they are plain names. Throws
  /// [AuthApiException].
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
      throw apiException(e,
          what: 'Could not complete the regular event request');
    }
  }
}
