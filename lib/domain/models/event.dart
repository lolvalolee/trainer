import 'package:equatable/equatable.dart';

import '../../utils/json.dart';
import 'localized_value.dart';

/// An event from the events endpoint (`GET /api/event/current/`, for example).
///
/// The server returns a paginated list of such objects. `title` is a
/// `{value, keys}` object (it can be encrypted), so the text is read through
/// [LocalizedValue]. `regular_event` is the id of the parent regular event (or
/// `null`), `canceled` whether it was cancelled, `end` the finish time (or
/// `null` when it is still going). `extraData` is the arbitrary data from
/// `extra_data` (a plain map; its structure is not interpreted).
class Event extends Equatable {
  /// The technical type name for the `content_type` directory (`Event`).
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

  /// The sub-task list as it is: its structure is not interpreted.
  final List<Map<String, dynamic>> subTasks;

  /// The `extra_data` as it is; `null` when the server sent none.
  final Map<String, dynamic>? extraData;

  /// The event is still going: there is a start and no finish.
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
