import '../../domain/models/localized_value.dart';
import '../../domain/models/reward.dart';
import '../services/reward_api.dart';
import 'auth_repository.dart';

/// Джерело нагород (`/api/reward/`).
///
/// Токен бере з [AuthRepository] перед кожним запитом — тож він завжди
/// актуальний, як і в інших репозиторіях.
class RewardRepository {
  RewardRepository({
    required RewardApi api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final RewardApi _api;
  final AuthRepository _auth;

  Future<List<Reward>> fetchAll() =>
      _api.fetchRewards(accessToken: _auth.tokenOrThrow);

  /// Створює нагороду з назвою [name] (вже зашифрованою, якщо треба).
  Future<Reward> create(LocalizedValue name) =>
      _api.createReward(accessToken: _auth.tokenOrThrow, name: name);

  /// Оновлює назву нагороди [pk].
  Future<Reward> update(int pk, LocalizedValue name) =>
      _api.updateReward(accessToken: _auth.tokenOrThrow, pk: pk, name: name);

  Future<void> delete(int pk) =>
      _api.deleteReward(accessToken: _auth.tokenOrThrow, pk: pk);
}
