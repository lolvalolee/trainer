import 'package:equatable/equatable.dart';

import '../../utils/json.dart';
import 'localized_value.dart';

/// A reward from `GET /api/reward/`.
///
/// [name] is an encrypted field (`{value, keys}`), like the names of other
/// objects.
class Reward extends Equatable {
  const Reward({required this.id, this.name = const LocalizedValue()});

  factory Reward.fromJson(Map<String, dynamic> json) => Reward(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: LocalizedValue.fromJson(json['name']),
      );

  /// The technical type name for the `content_type` directory (`Reward`).
  static const String verboseName = 'Reward';

  final int id;
  final LocalizedValue name;

  /// Safe parsing of a list item (`null` when it is not a map).
  static Reward? tryFromJson(Object? json) {
    final map = asMap(json);
    return map == null ? null : Reward.fromJson(map);
  }

  @override
  List<Object?> get props => [id, name];
}
