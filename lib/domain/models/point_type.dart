import 'package:equatable/equatable.dart';

import '../../utils/json.dart';
import 'localized_value.dart';

/// A reward type from `GET /api/point-type/`.
///
/// [name] is an encrypted field (`{value, keys}`), like the names of other
/// objects. [totalAmount] is **computed on the server**: how many points are
/// left. It is not in the form and is not sent back — the server keeps the
/// books. [extraData] is an arbitrary flat map, kept as a raw `Map`.
class PointType extends Equatable {
  const PointType({
    required this.id,
    this.name = const LocalizedValue(),
    this.totalAmount,
    this.extraData,
  });

  factory PointType.fromJson(Map<String, dynamic> json) => PointType(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: LocalizedValue.fromJson(json['name']),
        // Through [asMap]: on web a map arrives as an ImmutableMap.
        extraData: asMap(json['extra_data']),
        totalAmount: (json['total_amount'] as num?)?.toInt(),
      );

  /// The technical type name for the `content_type` directory (`PointType`).
  static const String verboseName = 'PointType';

  final int id;
  final LocalizedValue name;

  /// Computed by the server, read-only. `null` — the server has not counted
  /// yet.
  final int? totalAmount;

  final Map<String, dynamic>? extraData;

  @override
  List<Object?> get props => [id, name, totalAmount, extraData];
}
