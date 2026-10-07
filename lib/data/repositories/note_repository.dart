import '../../domain/models/content_type.dart';
import '../../domain/models/note.dart';
import '../../domain/models/tag.dart';
import '../services/content_type_api.dart';
import '../services/note_api.dart';
import 'auth_repository.dart';

/// Джерело записок користувача.
///
/// Сам не зберігає токен — бере його з [AuthRepository] перед кожним запитом.
class NoteRepository {
  NoteRepository({
    required NoteApi api,
    required ContentTypeApi contentTypeApi,
    required AuthRepository auth,
  })  : _api = api,
        _contentTypeApi = contentTypeApi,
        _auth = auth;

  final NoteApi _api;
  final ContentTypeApi _contentTypeApi;
  final AuthRepository _auth;

  Future<List<Note>> fetchNotes() {
    return _api.fetchNotes(accessToken: _requireToken());
  }

  /// Усі теги користувача — для мультиселекта у формі записки.
  Future<List<Tag>> fetchTags() {
    return _api.fetchTags(accessToken: _requireToken());
  }

  /// Типи контенту — щоб знайти `content_type_id` за назвою для привʼязки.
  Future<List<ContentType>> fetchContentTypes() {
    return _contentTypeApi.fetchContentTypes(accessToken: _requireToken());
  }

  /// Створює записку. `value` — уже зашифрований текст, `keys` — назви ключів,
  /// `tags` — назви тегів (відсутні сервер створить сам). `objectId` +
  /// `contentTypeId` — необовʼязкова привʼязка до обʼєкта.
  Future<Note> createNote({
    required String value,
    required List<String> keys,
    required List<String> tags,
    int? objectId,
    int? contentTypeId,
  }) {
    return _api.createNote(
      accessToken: _requireToken(),
      value: value,
      keys: keys,
      tags: tags,
      objectId: objectId,
      contentTypeId: contentTypeId,
    );
  }

  String _requireToken() {
    final token = _auth.current.access;
    if (token == null || token.isEmpty) {
      throw StateError('Немає токена доступу — спершу потрібен вхід');
    }
    return token;
  }
}
