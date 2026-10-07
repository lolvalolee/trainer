import 'package:equatable/equatable.dart';

/// Тег із `GET /api/tag/`.
///
/// Сервер віддає пагінований список `{ "id": ..., "name": ... }`. Назва —
/// звичайний рядок, не шифрується.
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
