import '../../domain/models/localized_value.dart';
import '../../domain/models/reward.dart';
import '../services/reward_api.dart';
import 'auth_repository.dart';

/// The reward source (`/api/reward/`).
///
/// The token is taken from [AuthRepository] before every request, so it is
/// always current, as in the other repositories.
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

  /// Creates a reward with the name [name] (already encrypted when needed).
  Future<Reward> create(LocalizedValue name) =>
      _api.createReward(accessToken: _auth.tokenOrThrow, name: name);

  /// Updates the name of the reward [pk].
  Future<Reward> update(int pk, LocalizedValue name) =>
      _api.updateReward(accessToken: _auth.tokenOrThrow, pk: pk, name: name);

  Future<void> delete(int pk) =>
      _api.deleteReward(accessToken: _auth.tokenOrThrow, pk: pk);
}
