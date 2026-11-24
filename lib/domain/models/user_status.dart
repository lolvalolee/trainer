import 'package:equatable/equatable.dart';

import '../../utils/json.dart';
import 'localized_value.dart';

/// A user status from `GET /api/user-status/`.
///
/// [name] is an encrypted field (`{value, keys}`), like the names of other
/// objects. [on] says whether the status is enabled; it is toggled
/// `POST /api/user-status/<pk>/switch/`.
class UserStatus extends Equatable {
  /// The technical type name for the `content_type` directory (`User status`).
  static const String verboseName = 'User status';

  const UserStatus({required this.id, this.name = const LocalizedValue(), this.on = false});

  factory UserStatus.fromJson(Map<String, dynamic> json) => UserStatus(
        id: (json['id'] as num).toInt(),
        name: LocalizedValue.fromJson(json['name']),
        on: json['on'] as bool? ?? false,
      );

  final int id;

  /// The status name — an encrypted field.
  final LocalizedValue name;

  /// Whether the status is enabled.
  final bool on;

  /// A copy with another [on] value — for an optimistic list update.
  UserStatus copyWith({bool? on}) =>
      UserStatus(id: id, name: name, on: on ?? this.on);

  /// Safe parsing of a list item (`null` when it is not a map).
  static UserStatus? tryFromJson(Object? json) {
    final map = asMap(json);
    return map == null ? null : UserStatus.fromJson(map);
  }

  @override
  List<Object?> get props => [id, name, on];
}
