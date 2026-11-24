import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../domain/models/note.dart';
import '../../domain/models/tag.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// A wrapper over `GET /api/comment/`.
///
/// The endpoint is protected — an `access` token in the `Authorization` header
/// is required. The token arrives as a ready argument: the api layer does not
/// know where it comes from.
class NoteApi extends BaseApi {
  NoteApi({super.dio, super.baseUrl});

  static const String _path = '/api/comment/';
  static const String _tagPath = '/api/tag/';

  /// Loads the first page of the note list (only `results` are taken).
  ///
  /// Throws [AuthApiException] on any failure.
  Future<List<Note>> fetchNotes({required String accessToken}) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        url(_path),
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results']).map(Note.fromJson).toList();
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.notesLoadFailed'.tr());
    }
  }

  /// Loads the tag list (`GET /api/tag/`).
  ///
  /// Tags are not encrypted — they are plain names. Throws [AuthApiException].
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
      throw apiException(e, what: 'apiError.notesLoadFailed'.tr());
    }
  }

  /// Creates a note (`POST /api/comment/`).
  ///
  /// `value` is the text (already encrypted with the chosen keys), `keys` the
  /// names of those keys in encryption order, `tags` the tag names (the server
  /// creates the missing ones itself).
  ///
  /// `objectId` + `contentTypeId` optionally link the comment to an object (a
  /// training, say). When they are not set the comment is linked to nothing.
  /// Throws [AuthApiException].
  Future<Note> createNote({
    required String accessToken,
    required String value,
    required List<String> keys,
    required List<String> tags,
    int? objectId,
    int? contentTypeId,
  }) async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        url(_path),
        data: {
          'text': {'value': value, 'keys': keys},
          'tags': tags,
          if (objectId != null) 'object_id': objectId,
          if (contentTypeId != null) 'content_type_id': contentTypeId,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
      final data = response.data;
      if (data == null) {
        throw AuthApiException('apiError.emptyResponse'.tr());
      }
      return Note.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.notesLoadFailed'.tr());
    }
  }
}
