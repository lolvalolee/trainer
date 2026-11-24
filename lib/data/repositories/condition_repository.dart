import '../../domain/models/condition.dart';
import '../services/condition_api.dart';
import 'auth_repository.dart';

/// The source of conditions (`/api/condition/`).
///
/// It does not store the token itself — it takes it from [AuthRepository]
/// before every request, so the token is always current.
class ConditionRepository {
  ConditionRepository({
    required ConditionApi api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final ConditionApi _api;
  final AuthRepository _auth;

  /// Every condition without filters.
  Future<List<Condition>> fetchAll() =>
      _api.fetchAllConditions(accessToken: _auth.tokenOrThrow);

  /// Deletes the condition [id].
  Future<void> delete(int id) =>
      _api.deleteCondition(accessToken: _auth.tokenOrThrow, id: id);
}
