import 'package:equatable/equatable.dart';

/// The user's API key (`GET /api/key/`).
///
/// The server returns a paginated list of `{ id, name, key }`. The key is shown
/// read-only — this screen does not create or edit, it only deletes.
class ApiKey extends Equatable {
  const ApiKey({
    required this.id,
    this.name = '',
    this.key = '',
  });

  factory ApiKey.fromJson(Map<String, dynamic> json) => ApiKey(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String? ?? '',
        key: json['key'] as String? ?? '',
      );

  final int id;
  final String name;
  final String key;

  @override
  List<Object?> get props => [id, name, key];
}
