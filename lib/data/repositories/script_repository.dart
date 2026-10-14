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

  String _requireToken() {
    final token = _auth.current.access;
    if (token == null || token.isEmpty) {
      throw StateError('Немає токена доступу — спершу потрібен вхід');
    }
    return token;
  }
}
