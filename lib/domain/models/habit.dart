import 'package:equatable/equatable.dart';

import 'localized_value.dart';

/// The user's habit from `GET /api/user-habit/`.
///
/// The server returns a paginated list. `name` is a `{value, keys}` object, as
/// with exercise and form names (it can be encrypted). `countPerDay` is how many
/// times a day the habit has to be done.
class Habit extends Equatable {
  const Habit({
    required this.id,
    this.name = const LocalizedValue(),
    this.countPerDay,
  });

  /// The model's technical name — the same `verbose_name` as on the server
  /// (`UserHabit`). Used wherever a stable machine identifier of the content
  /// type is needed rather than a localised label.
  static const String verboseName = 'UserHabit';

  factory Habit.fromJson(Map<String, dynamic> json) => Habit(
        id: (json['id'] as num).toInt(),
        name: LocalizedValue.fromJson(json['name']),
        countPerDay: (json['count_daily'] as num?)?.toInt(),
      );

  final int id;
  final LocalizedValue name;

  /// The number of completions per day. `null` when the server sent none.
  final int? countPerDay;

  @override
  List<Object?> get props => [id, name, countPerDay];
}

/// The status of a habit report.
///
/// `wireValue` is exactly the value the server expects in the `status` field.
enum HabitReportStatus {
  completed('completed'),
  skipped('skipped'),
  failed('failed');

  const HabitReportStatus(this.wireValue);

  /// The value to send to the server.
  final String wireValue;
}
