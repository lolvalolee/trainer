import '../../domain/models/condition.dart';
import '../services/condition_api.dart';
import 'auth_repository.dart';

/// Джерело умов (`/api/condition/`).
///
/// Токен бере з [AuthRepository] перед кожним запитом — тож він завжди
/// актуальний, як і в інших репозиторіях.
class ConditionRepository {
  ConditionRepository({
    required ConditionApi api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final ConditionApi _api;
  final AuthRepository _auth;

  String get _token {
    final token = _auth.current.access;
    if (token == null || token.isEmpty) {
      throw StateError('Немає токена доступу — спершу потрібен вхід');
    }
    return token;
  }

  /// Усі умови без фільтрів.
  Future<List<Condition>> fetchAll() =>
      _api.fetchAllConditions(accessToken: _token);

  /// Видаляє умову за [id].
  Future<void> delete(int id) =>
      _api.deleteCondition(accessToken: _token, id: id);
}
