import '../../domain/models/script.dart';
import '../services/script_api.dart';
import 'auth_repository.dart';

/// Джерело скриптів-обробників користувача.
///
/// Сам не зберігає токен — бере його з [AuthRepository] перед кожним запитом.
class ScriptRepository {
  ScriptRepository({required ScriptApi api, required AuthRepository auth})
      : _api = api,
        _auth = auth;

  final ScriptApi _api;
  final AuthRepository _auth;

  Future<List<Script>> fetchScripts() {
    return _api.fetchScripts(accessToken: _requireToken());
  }

  /// Створює скрипт-обробник (`POST /api/handler/`).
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

  /// Запускає скрипт [id] (`POST /api/handler/<id>/execute/`).
  Future<void> executeScript(int id) {
    return _api.executeScript(accessToken: _requireToken(), id: id);
  }

  /// Видаляє скрипт [id] (`DELETE /api/handler/<id>/`).
  Future<void> deleteScript(int id) {
    return _api.deleteScript(accessToken: _requireToken(), id: id);
  }

  String _requireToken() {
    final token = _auth.current.access;
    if (token == null || token.isEmpty) {
      throw StateError('Немає токена доступу — спершу потрібен вхід');
    }
    return token;
  }
}
