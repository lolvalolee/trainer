import 'package:dio/dio.dart';

import '../../domain/models/note.dart';
import '../../domain/models/tag.dart';
import '../../utils/json.dart';
import 'auth_api.dart';

/// Обгортка над `GET /api/comment/`.
///
/// Ендпоінт захищений — потрібен `access`-токен у заголовку `Authorization`.
/// Токен приходить готовим аргументом: api-шар не знає, звідки він береться.
class NoteApi {
  NoteApi({Dio? dio, String? baseUrl})
      : _dio = dio ?? Dio(),
        _baseUrl = baseUrl ?? AuthApi.defaultBaseUrl;

  static const String _path = '/api/comment/';
  static const String _tagPath = '/api/tag/';

  final Dio _dio;
  final String _baseUrl;

  /// Завантажує першу сторінку списку записок (беремо лише `results`).
  ///
  /// Кидає [AuthApiException] при будь-якій невдачі.
  Future<List<Note>> fetchNotes({required String accessToken}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl$_path',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results']).map(Note.fromJson).toList();
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
    }
  }

  /// Завантажує список тегів (`GET /api/tag/`).
  ///
  /// Теги не шифруються — це звичайні назви. Кидає [AuthApiException].
  Future<List<Tag>> fetchTags({required String accessToken}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl$_tagPath',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results']).map(Tag.fromJson).toList();
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
    }
  }

  /// Створює записку (`POST /api/comment/`).
  ///
  /// `value` — текст (уже зашифрований вибраними ключами), `keys` — назви цих
  /// ключів у порядку шифрування, `tags` — назви тегів (сервер сам створює
  /// відсутні).
  ///
  /// `objectId` + `contentTypeId` — необовʼязкова привʼязка коментаря до
  /// обʼєкта (напр. тренування). Якщо не задані — коментар ні до чого не
  /// привʼязаний. Кидає [AuthApiException].
  Future<Note> createNote({
    required String accessToken,
    required String value,
    required List<String> keys,
    required List<String> tags,
    int? objectId,
    int? contentTypeId,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '$_baseUrl$_path',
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
        throw const AuthApiException('Порожня відповідь сервера');
      }
      return Note.fromJson(data);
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
        return 'Не вдалося завантажити записки';
    }
  }
}
