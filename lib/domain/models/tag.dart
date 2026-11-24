import 'package:equatable/equatable.dart';

/// A tag from `GET /api/tag/`.
///
/// The server returns a paginated list of `{ "id": ..., "name": ... }`. The name
/// is a plain string, not encrypted.
class Tag extends Equatable {
  const Tag({required this.id, required this.name});

  factory Tag.fromJson(Map<String, dynamic> json) => Tag(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String? ?? '',
      );

  final int id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}
