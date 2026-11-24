import '../../domain/models/reward_point_price.dart';
import '../services/reward_point_price_api.dart';
import 'auth_repository.dart';

/// The reward price source (`/api/reward-point-price/`).
///
/// The token is taken from [AuthRepository] before every request.
class RewardPointPriceRepository {
  RewardPointPriceRepository({
    required RewardPointPriceApi api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final RewardPointPriceApi _api;
  final AuthRepository _auth;

  /// The prices of the reward [rewardId] (the `?reward=` filter).
  Future<List<RewardPointPrice>> fetchForReward(int rewardId) =>
      _api.fetchPrices(
        accessToken: _auth.tokenOrThrow,
        rewardId: rewardId,
      );

  Future<RewardPointPrice> create({
    required int rewardId,
    required int pointTypeId,
    required double price,
    Map<String, dynamic> extraData = const {},
  }) =>
      _api.createPrice(
        accessToken: _auth.tokenOrThrow,
        rewardId: rewardId,
        pointTypeId: pointTypeId,
        price: price,
        extraData: extraData,
      );

  Future<RewardPointPrice> update(
    int pk, {
    required int rewardId,
    required int pointTypeId,
    required double price,
    Map<String, dynamic> extraData = const {},
  }) =>
      _api.updatePrice(
        accessToken: _auth.tokenOrThrow,
        pk: pk,
        rewardId: rewardId,
        pointTypeId: pointTypeId,
        price: price,
        extraData: extraData,
      );

  Future<void> delete(int pk) =>
      _api.deletePrice(accessToken: _auth.tokenOrThrow, pk: pk);
}
