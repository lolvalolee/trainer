import '../../domain/models/localized_value.dart';
import '../../domain/models/user_status.dart';
import '../services/user_status_api.dart';
import 'auth_repository.dart';

/// Джерело статусів користувача (`/api/user-status/`).
///
/// Токен бере з [AuthRepository] перед кожним запитом — тож він завжди
/// актуальний, як і в інших репозиторіях.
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

  /// Створює статус з назвою [name] (вже зашифрованою, якщо треба).
  Future<UserStatus> create(LocalizedValue name) =>
      _api.createStatus(accessToken: _auth.tokenOrThrow, name: name);

  Future<UserStatus> switchStatus(int pk) =>
      _api.switchStatus(accessToken: _auth.tokenOrThrow, pk: pk);

  Future<void> delete(int pk) =>
      _api.deleteStatus(accessToken: _auth.tokenOrThrow, pk: pk);
}
