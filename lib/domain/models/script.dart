import 'package:equatable/equatable.dart';

/// A handler script from `GET /api/handler/`.
///
/// The server returns a paginated list. The list in the app shows [name] only;
/// the other fields are left for the future (running, editing and so on). All
/// fields except `id` and `name` may be `null`.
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
