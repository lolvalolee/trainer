import 'package:equatable/equatable.dart';

import 'reward_point_price.dart';

/// A points movement record (`POST /api/point-record/`).
///
/// [pointTypeId] is the reward type the movement belongs to, [record] the amount
/// written off. The amount goes to the server in that very field (`record`),
/// not `price`: those are the names the server and the reward price use.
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

  /// `point_type` — the reward type (see `PointType`).
  final int? pointTypeId;

  /// The amount: how many points were written off (fractional).
  final double? record;

  /// When the record was created (an ISO string from the server).
  final String? created;

  @override
  List<Object?> get props => [id, pointTypeId, record, created];
}
