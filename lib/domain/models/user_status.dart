import 'package:equatable/equatable.dart';

import '../../utils/json.dart';
import 'localized_value.dart';

/// Статус користувача з `GET /api/user-status/`.
///
/// [name] — шифроване поле (`{value, keys}`), як назви інших обʼєктів.
/// [on] — увімкнено статус чи ні; перемикається
/// `POST /api/user-status/<pk>/switch/`.
class UserStatus extends Equatable {
  /// Технічна назва типу для довідника `content_type` (`User status`).
  static const String verboseName = 'User status';

  const UserStatus({required this.id, this.name = const LocalizedValue(), this.on = false});

  factory UserStatus.fromJson(Map<String, dynamic> json) => UserStatus(
        id: (json['id'] as num).toInt(),
        name: LocalizedValue.fromJson(json['name']),
        on: json['on'] as bool? ?? false,
      );

  final int id;

  /// Назва статусу — шифроване поле.
  final LocalizedValue name;

  /// Чи статус увімкнений.
  final bool on;

  /// Копія з іншим значенням [on] — для оптимістичного оновлення списку.
  UserStatus copyWith({bool? on}) =>
      UserStatus(id: id, name: name, on: on ?? this.on);

  /// Безпечний розбір елемента списку (`null`, якщо це не мапа).
  static UserStatus? tryFromJson(Object? json) {
    final map = asMap(json);
    return map == null ? null : UserStatus.fromJson(map);
  }

  @override
  List<Object?> get props => [id, name, on];
}
