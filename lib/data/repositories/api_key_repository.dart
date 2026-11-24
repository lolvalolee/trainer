import '../../domain/models/api_key.dart';
import '../services/api_key_api.dart';
import 'auth_repository.dart';

/// The source of the API keys (`/api/key/`).
///
/// It does not store the token itself — it takes it from [AuthRepository]
/// before every request, so the token is always current.
class ApiKeyRepository {
  ApiKeyRepository({required ApiKeyApi api, required AuthRepository auth})
      : _api = api,
        _auth = auth;

  final ApiKeyApi _api;
  final AuthRepository _auth;

  /// All of the user's API keys.
  Future<List<ApiKey>> fetchAll() =>
      _api.fetchKeys(accessToken: _auth.tokenOrThrow);

  /// Creates a key from [name] and [key].
  Future<ApiKey> create({required String name, required String key}) =>
      _api.createKey(accessToken: _auth.tokenOrThrow, name: name, key: key);

  /// Deletes the key [id].
  Future<void> delete(int id) =>
      _api.deleteKey(accessToken: _auth.tokenOrThrow, id: id);
}
