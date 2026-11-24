import '../../domain/models/note.dart';
import '../../domain/models/tag.dart';
import '../services/note_api.dart';
import 'auth_repository.dart';
import 'content_type_repository.dart';

/// The source of the user's notes.
///
/// It does not store the token itself — it takes it from [AuthRepository]
/// before every request, so the token is always current.
class NoteRepository {
  NoteRepository({
    required NoteApi api,
    required ContentTypeRepository contentTypes,
    required AuthRepository auth,
  })  : _api = api,
        _contentTypes = contentTypes,
        _auth = auth;

  final NoteApi _api;
  final ContentTypeRepository _contentTypes;
  final AuthRepository _auth;

  Future<List<Note>> fetchNotes() {
    return _api.fetchNotes(accessToken: _requireToken());
  }

  /// All of the user's tags — for the multi-select in the note form.
  Future<List<Tag>> fetchTags() {
    return _api.fetchTags(accessToken: _requireToken());
  }

  /// The `content_type_id` by the type's technical name — from the shared
  /// directory.
  ///
  /// The directory is loaded at app start-up (see `SplashCubit`), so there are
  /// no requests here. `null` when there is no such type or the directory is
  /// not loaded yet.
  int? contentTypesIdByName(String name) => _contentTypes.idByName(name);

  /// Creates a note. `value` is the already encrypted text, `keys` the key
  /// names, `tags` the tag names (the server creates the missing ones itself).
  /// `objectId` + `contentTypeId` optionally link it to an object.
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
    final token = _auth.tokenOrThrow;
    return token;
  }
}
