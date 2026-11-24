import '../../domain/models/script.dart';
import '../services/script_api.dart';
import 'auth_repository.dart';

/// The source of the user's handler scripts.
///
/// It does not store the token itself — it takes it from [AuthRepository]
/// before every request, so the token is always current.
class ScriptRepository {
  ScriptRepository({required ScriptApi api, required AuthRepository auth})
      : _api = api,
        _auth = auth;

  final ScriptApi _api;
  final AuthRepository _auth;

  Future<List<Script>> fetchScripts() {
    return _api.fetchScripts(accessToken: _requireToken());
  }

  /// Creates a handler script (`POST /api/handler/`).
  Future<Script> createScript({
    required String path,
    required String name,
    required String description,
    int? maxOutgoingRequests,
    required bool disabled,
  }) {
    return _api.createScript(
      accessToken: _requireToken(),
      path: path,
      name: name,
      description: description,
      maxOutgoingRequests: maxOutgoingRequests,
      disabled: disabled,
    );
  }

  /// Runs the script [id] (`POST /api/handler/<id>/execute/`).
  Future<void> executeScript(int id) {
    return _api.executeScript(accessToken: _requireToken(), id: id);
  }

  /// Deletes the script [id] (`DELETE /api/handler/<id>/`).
  Future<void> deleteScript(int id) {
    return _api.deleteScript(accessToken: _requireToken(), id: id);
  }

  String _requireToken() {
    final token = _auth.tokenOrThrow;
    return token;
  }
}
