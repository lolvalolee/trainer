import 'package:equatable/equatable.dart';

import 'localized_value.dart';

/// A regular event's sub-task from `GET /api/subtask/?regular_event=<id>`.
///
/// `title` and `description` are encrypted fields (`{value, keys}`), so the text
/// is read through [LocalizedValue]. `description` may be `null` — then the
/// sub-task has no description.
///
/// `status` is one of the backend's words (`new`, `in_progress`, `done`,
/// `planned`, `complete`). It is kept as a string, exactly as the server sent
/// it: the set may change, and an unknown value must not break the list.
class SubTask extends Equatable {
  const SubTask({
    required this.id,
    this.title = const LocalizedValue(),
    this.description,
    this.status = statusNew,
    this.created,
  });

  factory SubTask.fromJson(Map<String, dynamic> json) => SubTask(
        id: (json['id'] as num?)?.toInt() ?? 0,
        title: LocalizedValue.fromJson(json['title']),
        description: json['description'] == null
            ? null
            : LocalizedValue.fromJson(json['description']),
        status: json['status'] as String? ?? statusNew,
        created: json['created'] as String?,
      );

  /// The technical type name for the `content_type` directory.
  static const String verboseName = 'SubTask';

  /// The new status — what the server sets by default.
  static const String statusNew = 'new';

  /// The possible statuses in display order: from "new" to "finished".
  static const List<String> statuses = [
    statusNew,
    'planned',
    'in_progress',
    'done',
    'complete',
  ];

  final int id;
  final LocalizedValue title;

  /// The description; `null` when the server sent none.
  final LocalizedValue? description;

  final String status;
  final String? created;

  @override
  List<Object?> get props => [id, title, description, status, created];
}
