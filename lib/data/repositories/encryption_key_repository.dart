import '../../domain/models/encryption_key.dart';
import '../services/encryption_key_api.dart';
import 'auth_repository.dart';

/// The source of the encryption keys.
///
/// It does not store the token itself — it takes it from [AuthRepository]
/// before every request, so the token is always current.
class EncryptionKeyRepository {
  EncryptionKeyRepository({
    required EncryptionKeyApi api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final EncryptionKeyApi _api;
  final AuthRepository _auth;

  Future<List<EncryptionKey>> fetchKeys() =>
      _api.fetchKeys(accessToken: _auth.tokenOrThrow);

  Future<EncryptionKey> createKey({
    required String name,
    String? checkPhrase,
  }) =>
      _api.createKey(
        accessToken: _auth.tokenOrThrow,
        name: name,
        checkPhrase: checkPhrase,
      );

  Future<void> deleteKey(int id) =>
      _api.deleteKey(accessToken: _auth.tokenOrThrow, id: id);
}
