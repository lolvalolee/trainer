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

  /// Усі API-ключі користувача.
  Future<List<ApiKey>> fetchAll() => _api.fetchKeys(accessToken: _auth.tokenOrThrow);

  /// Створює ключ із [name] та [key].
  Future<ApiKey> create({required String name, required String key}) =>
      _api.createKey(accessToken: _auth.tokenOrThrow, name: name, key: key);

  /// Видаляє ключ за [id].
  Future<void> delete(int id) => _api.deleteKey(accessToken: _auth.tokenOrThrow, id: id);
}
