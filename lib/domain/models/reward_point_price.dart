import 'package:equatable/equatable.dart';

import '../../utils/json.dart';

/// Ціна нагороди в балах певного типу (`GET /api/reward-point-price/`).
///
/// Звʼязка «нагорода — тип нагороди — ціна»: скільки балів типу [pointTypeId]
/// коштує нагорода [rewardId]. Обидва — зовнішні ключі, а не вкладені обʼєкти.
/// [price] — скільки балів списується за нагороду (дробове).
/// [extraData] — довільний плоский словник, зберігаємо як сирий `Map`.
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
        // Поля-звʼязки приходять або числом, або розгорнутим обʼєктом
        // `{id: ..., ...}` — беремо `id`, решта полів тут не потрібна.
        pointTypeId: refId(json['point_type']),
        price: (json['price'] as num?)?.toDouble(),
        rewardId: refId(json['reward']),
        // Через [asMap]: на web мапа приходить як ImmutableMap.
        extraData: asMap(json['extra_data']),
      );

  final int id;

  /// `point_type` — тип нагороди (див. `PointType`).
  final int? pointTypeId;

  /// Скільки балів коштує нагорода. Дробове: сервер віддає `11.0`.
  final double? price;

  /// `reward` — нагорода (див. `Reward`).
  final int? rewardId;

  /// Довільні дані користувача — не шифруються (див. `AGENTS.md`).
  final Map<String, dynamic>? extraData;

  @override
  List<Object?> get props => [id, pointTypeId, price, rewardId, extraData];
}

/// `id` поля-звʼязки: сервер віддає або число, або обʼєкт `{id: ..., ...}`.
///
/// Обʼєкт — це розгорнута сутність (`{"id": 7, "name": {...}, ...}`), але
/// цій моделі з нього потрібен лише `id`: сама сутність живе у своєму
/// кубіті й звідти береться для показу.
int? refId(Object? json) => switch (json) {
      final num id => id.toInt(),
      final Map<dynamic, dynamic> map => (map['id'] as num?)?.toInt(),
      _ => null,
    };
