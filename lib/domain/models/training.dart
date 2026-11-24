import 'package:equatable/equatable.dart';

import '../../utils/json.dart';
import 'localized_value.dart';
import 'user_exercise.dart';

/// A user training from `GET /api/user-training/`.
///
/// The server returns a paginated list. What matters here is the title: it
/// comes from the linked event (`event`) or, when there is none, a "create a
/// name" placeholder is shown. `extra_data` is an optional free-form object: the
/// server may omit it entirely or return `null`.
///
/// Every exercise assignment arrives inside the training, so a details screen
/// does not need a separate request — yet it makes one to have fresh data for
/// this very training.
class Training extends Equatable {
  const Training({
    required this.id,
    this.exercises = const [],
    this.event,
    this.status = '',
    this.extraData,
  });

  /// The model's technical name — the same `verbose_name` as on the server
  /// (`UserTraining`). Used where a stable machine identifier of the content
  /// type is needed rather than a localised label.
  static const String verboseName = 'UserTraining';

  factory Training.fromJson(Map<String, dynamic> json) => Training(
        id: (json['id'] as num).toInt(),
        exercises: asMapList(json['user_training_exercises'])
            .map(TrainingExercise.fromJson)
            .toList(),
        event: switch (asMap(json['event'])) {
          final e? => TrainingEvent.fromJson(e),
          _ => null,
        },
        status: json['status'] as String? ?? '',
        extraData: asMap(json['extra_data']),
      );

  final int id;
  final List<TrainingExercise> exercises;
  final TrainingEvent? event;
  final String status;
  final Map<String, dynamic>? extraData;

  int get exercisesCount => exercises.length;

  /// The event exists and has a non-empty title — so it can be shown.
  bool get hasEventTitle {
    final t = event?.title.text.trim() ?? '';
    return event != null && t.isNotEmpty;
  }

  /// The title text: the event name, or a request to create one.
  String get title =>
      hasEventTitle ? event!.title.text : 'TODO: create name';

  @override
  List<Object?> get props => [id, exercises, event, status, extraData];
}

/// An exercise assignment within a training.
///
/// `position` is the order, `count`/`countDone` are how many are required and
/// how many are done, `done` says whether it is finished.
class TrainingExercise extends Equatable {
  const TrainingExercise({
    required this.id,
    required this.exercise,
    this.count = 0,
    this.position = 0,
    this.countDone = 0,
    this.done = false,
    this.extraData,
  });

  factory TrainingExercise.fromJson(Map<String, dynamic> json) =>
      TrainingExercise(
        id: (json['id'] as num?)?.toInt() ?? 0,
        exercise: UserExercise.fromJson(
          asMap(json['user_exercise']) ?? const {},
        ),
        count: (json['count'] as num?)?.toInt() ?? 0,
        position: (json['position'] as num?)?.toInt() ?? 0,
        countDone: (json['count_done'] as num?)?.toInt() ?? 0,
        done: json['done'] as bool? ?? false,
        // Via `asMap`: on web the map arrives as an ImmutableMap and a direct
        // type check wrongly yields `false`.
        extraData: asMap(json['extra_data']),
      );

  final int id;
  final UserExercise exercise;
  final int count;
  final int position;
  final int countDone;
  final bool done;

  /// Free-form assignment data. The server may return `null` or an object —
  /// `skipped` is written here when the exercise is skipped.
  final Map<String, dynamic>? extraData;

  /// `extra_data` with `skipped = 'on'` added, without dropping existing
  /// keys.
  Map<String, dynamic> get extraDataWithSkipped => {
        ...?extraData,
        'skipped': 'on',
      };

  /// Whether the exercise is marked as skipped. What matters is a non-empty
  /// `extra_data.skipped`: the server may write `'on'`, `true` and so on.
  bool get isSkipped {
    final value = extraData?['skipped'];
    if (value == null) return false;
    if (value is String) return value.trim().isNotEmpty;
    return true;
  }

  @override
  List<Object?> get props =>
      [id, exercise, count, position, countDone, done, extraData];
}

/// The event linked to a training. `title` is a `{value, keys}` object (possibly
/// encrypted), so the text is read through [LocalizedValue]. `start` is an ISO
/// datetime.
class TrainingEvent extends Equatable {
  const TrainingEvent({
    required this.id,
    this.title = const LocalizedValue(),
    this.start,
  });

  factory TrainingEvent.fromJson(Map<String, dynamic> json) => TrainingEvent(
        id: (json['id'] as num?)?.toInt() ?? 0,
        title: LocalizedValue.fromJson(json['title']),
        start: json['start'] as String?,
      );

  final int id;
  final LocalizedValue title;
  final String? start;

  @override
  List<Object?> get props => [id, title, start];
}

