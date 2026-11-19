import 'package:equatable/equatable.dart';

import 'localized_value.dart';

/// Подзадача регулярной події з `GET /api/subtask/?regular_event=<id>`.
///
/// `title` і `description` — шифровані поля (`{value, keys}`), тож текст
/// беремо через [LocalizedValue]. `description` может быть `null` — тогда
/// подзадачи без опису.
///
/// `status` — одне зі слів бэкенда (`new`, `in_progress`, `done`, `planned`,
/// `complete`). Тримаємо рядком, як сервер і надіслав: набір може змінитися,
/// а невідоме значення не повинно ламати список.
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

  /// Технічна назва типу для довідника `content_type`.
  static const String verboseName = 'SubTask';

  /// Новий статус — те, що сервер ставить за замовчуванням.
  static const String statusNew = 'new';

  /// Можливі статуси в порядку показу: від «нове» до «завершене».
  static const List<String> statuses = [
    statusNew,
    'planned',
    'in_progress',
    'done',
    'complete',
  ];

  final int id;
  final LocalizedValue title;

  /// Опис; `null`, якщо сервер його не надіслав.
  final LocalizedValue? description;

  final String status;
  final String? created;

  @override
  List<Object?> get props => [id, title, description, status, created];
}
