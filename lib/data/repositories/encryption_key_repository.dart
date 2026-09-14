import '../../domain/models/encryption_key.dart';
import '../services/encryption_key_api.dart';
import 'auth_repository.dart';

/// Джерело ключів шифрування.
///
/// Не зберігає токен самостійно — бере його з [AuthRepository] перед запитом,
/// тож токен завжди актуальний.
class EncryptionKeyRepository {
  EncryptionKeyRepository({
    required EncryptionKeyApi api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final EncryptionKeyApi _api;
  final AuthRepository _auth;

  String get _token {
    final token = _auth.current.access;
    if (token == null || token.isEmpty) {
      throw StateError('Немає токена доступу — спершу потрібен вхід');
    }
    return token;
  }

  Future<List<EncryptionKey>> fetchKeys() =>
      _api.fetchKeys(accessToken: _token);

  Future<EncryptionKey> createKey({
    required String name,
    String? checkPhrase,
  }) =>
      _api.createKey(
        accessToken: _token,
        name: name,
        checkPhrase: checkPhrase,
      );

  Future<void> deleteKey(int id) =>
      _api.deleteKey(accessToken: _token, id: id);
}
