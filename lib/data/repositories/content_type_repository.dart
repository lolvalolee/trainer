import '../../domain/models/content_type.dart';
import '../services/content_type_api.dart';
import 'auth_repository.dart';

/// The source of the content type directory (`GET /api/content-type/`).
///
/// The directory is shared by the whole app and hardly ever changes, so it is
/// kept in memory: pulled from the server once ([load]) and after that served
/// by name ([idByName]). That removes repeated requests from the screens that
/// link something to an object (a comment to a training, say).
///
/// It does not store the token itself — it takes it from [AuthRepository].
class ContentTypeRepository {
  ContentTypeRepository({
    required ContentTypeApi api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final ContentTypeApi _api;
  final AuthRepository _auth;

  /// The loaded directory. Empty until [load] has run.
  List<ContentType> _types = const [];

  /// The last loaded directory (read-only).
  List<ContentType> get all => List.unmodifiable(_types);

  /// Pulls the directory from the server and keeps it in memory. Called on
  /// start-up.
  ///
  /// Throws [AuthApiException] on failure or [StateError] without a token.
  Future<void> load() async {
    _types = await _api.fetchContentTypes(accessToken: _requireToken());
  }

  /// The `content_type_id` by the type's technical name (e.g. `UserTraining`).
  ///
  /// `null` when the directory is not loaded yet or there is no such type.
  int? idByName(String name) {
    for (final type in _types) {
      if (type.name == name) return type.id;
    }
    return null;
  }

  String _requireToken() {
    final token = _auth.tokenOrThrow;
    return token;
  }
}
