import 'package:equatable/equatable.dart';

/// A content type from `GET /api/content-type/`.
///
/// The server returns a flat list of `{ "id": ..., "name": ... }` (no
/// pagination). The name here is a plain string, not a `{value, keys}` object,
/// so it needs no deciphering.
class ContentType extends Equatable {
  const ContentType({required this.id, required this.name});

  factory ContentType.fromJson(Map<String, dynamic> json) => ContentType(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String? ?? '',
      );

  final int id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}
