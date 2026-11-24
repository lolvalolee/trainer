import 'package:equatable/equatable.dart';

/// A handler script from `GET /api/handler/`.
///
/// Used in conditions (`ACTION_RUN_SCRIPT`): [id] is sent in
/// `extra_data.script`, while the list shows [name] (with [path] when needed).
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

  /// The human-readable name of the script.
  final String name;

  /// The script path (e.g. `dev/test.py`).
  final String path;

  @override
  List<Object?> get props => [id, name, path];
}
