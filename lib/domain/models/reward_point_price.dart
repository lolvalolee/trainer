import 'package:equatable/equatable.dart';

import '../../utils/json.dart';

/// A reward's price in points of a type (`GET /api/reward-point-price/`).
///
/// The link "reward — reward type — price": how many points of [pointTypeId]
/// the reward [rewardId] costs. Both are foreign keys, not nested objects.
/// [price] is how many points are written off for the reward (fractional).
/// [extraData] is an arbitrary flat map, kept as a raw `Map`.
class RewardPointPrice extends Equatable {
  const RewardPointPrice({
    required this.id,
    this.pointTypeId,
    this.price,
    this.rewardId,
    this.extraData,
  });

  factory RewardPointPrice.fromJson(Map<String, dynamic> json) =>
      RewardPointPrice(
        id: (json['id'] as num?)?.toInt() ?? 0,
        // The link fields arrive either as a number or as an expanded object
        // `{id: ..., ...}` — the `id` is taken, the rest is not needed here.
        pointTypeId: refId(json['point_type']),
        price: (json['price'] as num?)?.toDouble(),
        rewardId: refId(json['reward']),
        // Through [asMap]: on web a map arrives as an ImmutableMap.
        extraData: asMap(json['extra_data']),
      );

  final int id;

  /// `point_type` — the reward type (see `PointType`).
  final int? pointTypeId;

  /// How many points the reward costs. Fractional: the server sends `11.0`.
  final double? price;

  /// `reward` — the reward (see `Reward`).
  final int? rewardId;

  /// The user's arbitrary data — not encrypted (see `AGENTS.md`).
  final Map<String, dynamic>? extraData;

  @override
  List<Object?> get props => [id, pointTypeId, price, rewardId, extraData];
}

/// The `id` of a link field: the server sends either a number or an object
/// `{id: ..., ...}`.
///
/// The object is an expanded entity (`{"id": 7, "name": {...}, ...}`), but this
/// model needs just its `id`: the entity itself lives in its own cubit and is
/// taken from there for display.
int? refId(Object? json) => switch (json) {
      final num id => id.toInt(),
      final Map<dynamic, dynamic> map => (map['id'] as num?)?.toInt(),
      _ => null,
    };
