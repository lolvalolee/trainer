import '../../domain/models/reward_point_price.dart';
import '../services/reward_point_price_api.dart';
import 'auth_repository.dart';

/// Джерело цін нагород (`/api/reward-point-price/`).
///
/// Токен бере з [AuthRepository] перед кожним запитом.
class RewardPointPriceRepository {
  RewardPointPriceRepository({
    required RewardPointPriceApi api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final RewardPointPriceApi _api;
  final AuthRepository _auth;

  /// Ціни нагороди [rewardId] (фільтр `?reward=`).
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
