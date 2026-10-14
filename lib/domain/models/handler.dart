import 'package:equatable/equatable.dart';

/// Скрипт-обробник із `GET /api/handler/`.
///
/// Використовується у правилах (`ACTION_RUN_SCRIPT`): у `extra_data.script`
/// надсилаємо [id], а у списку показуємо [name] (за потреби — з [path]).
class Handler extends Equatable {
  const Handler({
    required this.id,
    this.name = '',
    this.path = '',
  });

  factory Handler.fromJson(Map<String, dynamic> json) => Handler(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String? ?? '',
        path: json['path'] as String? ?? '',
      );

  final int id;

  /// Людиночитна назва скрипта.
  final String name;

  /// Шлях скрипта (напр. `dev/test.py`).
  final String path;

  @override
  List<Object?> get props => [id, name, path];
}
