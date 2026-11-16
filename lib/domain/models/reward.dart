import 'package:equatable/equatable.dart';

import '../../utils/json.dart';
import 'localized_value.dart';

/// Нагорода з `GET /api/reward/`.
///
/// [name] — шифроване поле (`{value, keys}`), як назви інших обʼєктів.
class Reward extends Equatable {
  const Reward({required this.id, this.name = const LocalizedValue()});

  factory Reward.fromJson(Map<String, dynamic> json) => Reward(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: LocalizedValue.fromJson(json['name']),
      );

  /// Технічна назва типу для довідника `content_type` (`Reward`).
  static const String verboseName = 'Reward';

  final int id;
  final LocalizedValue name;

  /// Безпечний розбір елемента списку (`null`, якщо це не мапа).
  static Reward? tryFromJson(Object? json) {
    final map = asMap(json);
    return map == null ? null : Reward.fromJson(map);
  }

  @override
  List<Object?> get props => [id, name];
}
