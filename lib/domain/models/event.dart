import 'package:equatable/equatable.dart';

import '../../utils/json.dart';
import 'localized_value.dart';

/// Событие с эндпоинта событий (например, `GET /api/event/current/`).
///
/// Сервер отдаёт пагинированный список таких объектов. `title` — обʼєкт
/// `{value, keys}` (может быть зашифрованным), поэтому текст берём через
/// [LocalizedValue]. `regular_event` — id родительского регулярного события
/// (или `null`), `canceled` — отменено ли, `end` — время завершения (или
/// `null`, если ещё идёт). `extraData` — произвольные данные из `extra_data`
/// (обычный словарь, структуру не интерпретируем).
class Event extends Equatable {
  /// Технічна назва типу для довідника `content_type` (`Event`).
  static const String verboseName = 'Event';

  const Event({
    required this.id,
    this.title = const LocalizedValue(),
    this.start,
    this.end,
    this.regularEvent,
    this.canceled = false,
    this.eventType,
    this.subTasks = const [],
    this.extraData,
  });

  factory Event.fromJson(Map<String, dynamic> json) => Event(
        id: (json['id'] as num).toInt(),
        title: LocalizedValue.fromJson(json['title']),
        start: json['start'] as String?,
        end: json['end'] as String?,
        regularEvent: (json['regular_event'] as num?)?.toInt(),
        canceled: json['canceled'] as bool? ?? false,
        eventType: json['event_type'] as String?,
        subTasks: asMapList(json['sub_tasks']),
        extraData: asMap(json['extra_data']),
      );

  final int id;
  final LocalizedValue title;
  final String? start;
  final String? end;
  final int? regularEvent;
  final bool canceled;
  final String? eventType;

  /// Список подзадач как есть: структуру не интерпретируем.
  final List<Map<String, dynamic>> subTasks;

  /// Довільні дані `extra_data` як є; `null`, якщо сервер їх не надіслав.
  final Map<String, dynamic>? extraData;

  /// Событие ещё идёт: есть старт и нет завершения.
  bool get isRunning => start != null && end == null;

  @override
  List<Object?> get props => [
        id,
        title,
        start,
        end,
        regularEvent,
        canceled,
        eventType,
        subTasks,
        extraData,
      ];
}
