import 'package:equatable/equatable.dart';

import 'localized_value.dart';

/// A regular (repeating) event from `GET /api/regular-event/`.
///
/// The server returns a paginated list. `name` is a `{value, keys}` object (it
/// can be encrypted, like [LocalizedValue]). When a training is created, the
/// chosen event goes into `event.regular_event` by its `id`.
///
/// `weekdays` are the repetition weekdays (0 — Sunday … 6 — Saturday). `tags`
/// are tag names (plain strings, not encrypted).
class RegularEvent extends Equatable {
  const RegularEvent({
    required this.id,
    this.name = const LocalizedValue(),
    this.weekdays = const [],
    this.public = false,
    this.delayedStartAt,
    this.startedAt,
    this.maxDuration = 0,
    this.durationRequired,
    this.archived = false,
    this.tags = const [],
  });

  /// The model's technical name — the same `verbose_name` as on the server
  /// (`RegularEvent`). The server puts it into the socket message as
  /// `object_type`, so it tells which cubit has to refresh its list.
  static const String verboseName = 'RegularEvent';

  factory RegularEvent.fromJson(Map<String, dynamic> json) => RegularEvent(
        id: (json['id'] as num).toInt(),
        name: LocalizedValue.fromJson(json['name']),
        weekdays: (json['weekdays'] as List?)
                ?.whereType<num>()
                .map((e) => e.toInt())
                .toList() ??
            const [],
        public: json['public'] as bool? ?? false,
        delayedStartAt: json['delayed_start_at'] as String?,
        startedAt: json['started_at'] as String?,
        maxDuration: (json['max_duration'] as num?)?.toInt() ?? 0,
        durationRequired: json['duration_required'] as bool?,
        archived: json['archived'] as bool? ?? false,
        tags: (json['tags'] as List?)
                ?.whereType<Map>()
                .map((t) => t['name'] as String? ?? '')
                .where((name) => name.isNotEmpty)
                .toList() ??
            const [],
      );

  final int id;
  final LocalizedValue name;

  /// The repetition weekdays (0 — Sunday … 6 — Saturday).
  final List<int> weekdays;

  final bool public;

  /// The delayed start time (an ISO string), when set.
  final String? delayedStartAt;

  /// The actual start time (an ISO string), when the event has begun.
  final String? startedAt;

  final int maxDuration;

  /// Whether the duration is required. `null` when the server sent none.
  final bool? durationRequired;

  final bool archived;

  /// The tag names.
  final List<String> tags;

  @override
  List<Object?> get props => [
        id,
        name,
        weekdays,
        public,
        delayedStartAt,
        startedAt,
        maxDuration,
        durationRequired,
        archived,
        tags,
      ];
}

/// The weekdays for the regular event form.
///
/// `value` is the number the server expects in `weekdays`, `label` the
/// translation key to render.
enum Weekday {
  sunday(0, 'weekdays.sunday'),
  monday(1, 'weekdays.monday'),
  tuesday(2, 'weekdays.tuesday'),
  wednesday(3, 'weekdays.wednesday'),
  thursday(4, 'weekdays.thursday'),
  friday(5, 'weekdays.friday'),
  saturday(6, 'weekdays.saturday');

  const Weekday(this.value, this.label);

  final int value;
  final String label;
}
