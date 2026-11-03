import '../../domain/models/api_key.dart';
import '../services/api_key_api.dart';
import 'auth_repository.dart';

/// Джерело API-ключів (`/api/key/`).
///
/// Токен бере з [AuthRepository] перед кожним запитом — тож він завжди
/// актуальний, як і в інших репозиторіях.
class ApiKeyRepository {
  ApiKeyRepository({required ApiKeyApi api, required AuthRepository auth})
      : _api = api,
        _auth = auth;

  final ApiKeyApi _api;
  final AuthRepository _auth;

  String get _token {
    final token = _auth.current.access;
    if (token == null || token.isEmpty) {
      throw StateError('Немає токена доступу — спершу потрібен вхід');
    }
    return token;
  }

  /// Усі API-ключі користувача.
  Future<List<ApiKey>> fetchAll() => _api.fetchKeys(accessToken: _token);

  /// Створює ключ із [name] та [key].
  Future<ApiKey> create({required String name, required String key}) =>
      _api.createKey(accessToken: _token, name: name, key: key);

  /// Видаляє ключ за [id].
  Future<void> delete(int id) => _api.deleteKey(accessToken: _token, id: id);
}
