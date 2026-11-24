import 'package:equatable/equatable.dart';

import '../../utils/json.dart';
import 'localized_value.dart';

/// The user's exercise from `GET /api/user-exercise/`.
///
/// The server returns a paginated list. `name` arrives as an object (it can be
/// encrypted — see [LocalizedValue]), while `extra_data` is either empty or an
/// arbitrary object with unpredictable keys. So `extra_data` is kept as a raw
/// `Map`, with no structure forced on it.
class UserExercise extends Equatable {
  const UserExercise({
    required this.id,
    required this.name,
    this.extraData,
  });

  factory UserExercise.fromJson(Map<String, dynamic> json) => UserExercise(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: LocalizedValue.fromJson(json['name']),
        // Through [asMap]: on web a map arrives as an ImmutableMap and a direct
        // cast `as Map<String, dynamic>?` throws.
        extraData: asMap(json['extra_data']),
      );

  final int id;
  final LocalizedValue name;
  final Map<String, dynamic>? extraData;

  @override
  List<Object?> get props => [id, name, extraData];
}

