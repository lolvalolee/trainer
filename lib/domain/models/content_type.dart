import 'package:equatable/equatable.dart';

/// Тип контенту з `GET /api/content-type/`.
///
/// Сервер віддає плаский список `{ "id": ..., "name": ... }` (без пагінації).
/// Назва тут — звичайний рядок, не обʼєкт `{value, keys}`, тож розшифровки не
/// потребує.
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
