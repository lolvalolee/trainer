import 'package:equatable/equatable.dart';

import 'reward_point_price.dart';

/// Запис руху балів (`POST /api/point-record/`).
///
/// [pointTypeId] — тип нагород, по якому йде рух, [record] — сума списання.
/// На сервер іде саме цим полем (`record`), а не `price`: так віддає
/// `/api/point-record/`.
class PointRecord extends Equatable {
  const PointRecord({
    required this.id,
    this.pointTypeId,
    this.record,
    this.created,
  });

  factory PointRecord.fromJson(Map<String, dynamic> json) => PointRecord(
        id: (json['id'] as num?)?.toInt() ?? 0,
        pointTypeId: refId(json['point_type']),
        record: (json['record'] as num?)?.toDouble(),
        created: json['created'] as String?,
      );

  final int id;

  /// `point_type` — тип нагород (див. `PointType`).
  final int? pointTypeId;

  /// Сума: скільки балів списано (дробова).
  final double? record;

  /// Коли запис створено (ISO-рядок від сервера).
  final String? created;

  @override
  List<Object?> get props => [id, pointTypeId, record, created];
}
