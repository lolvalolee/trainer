import '../../domain/models/localized_value.dart';
import '../../domain/models/user_status.dart';
import '../services/user_status_api.dart';
import 'auth_repository.dart';

/// The source of the user's statuses (`/api/user-status/`).
///
/// It does not store the token itself — it takes it from [AuthRepository]
/// before every request, so the token is always current.
class UserStatusRepository {
  UserStatusRepository({
    required UserStatusApi api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final UserStatusApi _api;
  final AuthRepository _auth;

  Future<List<UserStatus>> fetchAll() =>
      _api.fetchStatuses(accessToken: _auth.tokenOrThrow);

  /// Creates a status named [name] (already encrypted when needed).
  Future<UserStatus> create(LocalizedValue name) =>
      _api.createStatus(accessToken: _auth.tokenOrThrow, name: name);

  Future<UserStatus> switchStatus(int pk) =>
      _api.switchStatus(accessToken: _auth.tokenOrThrow, pk: pk);

  Future<void> delete(int pk) =>
      _api.deleteStatus(accessToken: _auth.tokenOrThrow, pk: pk);
}
