import 'package:equatable/equatable.dart';

/// Скрипт-обробник із `GET /api/handler/`.
///
/// Сервер віддає пагінований список. Для списку в застосунку показуємо лише
/// [name]; решта полів лишається для майбутнього (запуск, редагування тощо).
/// Усі поля, крім `id` і `name`, можуть бути `null`.
class Script extends Equatable {
  const Script({
    required this.id,
    required this.name,
    this.path,
    this.description,
    this.disabled = false,
  });

  factory Script.fromJson(Map<String, dynamic> json) => Script(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String? ?? '',
        path: json['path'] as String?,
        description: json['description'] as String?,
        disabled: json['disabled'] as bool? ?? false,
      );

  final int id;
  final String name;
  final String? path;
  final String? description;
  final bool disabled;

  @override
  List<Object?> get props => [id, name, path, description, disabled];
}
