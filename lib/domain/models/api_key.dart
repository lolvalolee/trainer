import 'package:equatable/equatable.dart';

/// API-ключ користувача (`GET /api/key/`).
///
/// Сервер віддає пагінований список записів `{ id, name, key }`. Ключ
/// показуємо лише для читання — створення й редагування на цьому екрані не
/// передбачені, доступне лише видалення.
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
