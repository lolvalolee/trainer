import 'package:equatable/equatable.dart';

import 'localized_value.dart';

/// Привычка користувача з `GET /api/user-habit/`.
///
/// Сервер віддає пагінований список. `name` — обʼєкт `{value, keys}`, як і
/// назви вправ/форм (може бути зашифрованим). `countPerDay` — скільки разів
/// на день треба виконати привычку.
class Habit extends Equatable {
  const Habit({
    required this.id,
    this.name = const LocalizedValue(),
    this.countPerDay,
  });

  /// Технічна назва моделі — те саме `verbose_name`, що й на сервері
  /// (`UserHabit`). Використовується там, де потрібен стабільний машинний
  /// ідентифікатор типу контенту, а не локалізований підпис.
  static const String verboseName = 'UserHabit';

  factory Habit.fromJson(Map<String, dynamic> json) => Habit(
        id: (json['id'] as num).toInt(),
        name: LocalizedValue.fromJson(json['name']),
        countPerDay: (json['count_daily'] as num?)?.toInt(),
      );

  final int id;
  final LocalizedValue name;

  /// Кількість виконань на день. `null`, якщо сервер не надіслав значення.
  final int? countPerDay;

  @override
  List<Object?> get props => [id, name, countPerDay];
}

/// Статус звіту про виконання привычки.
///
/// `wireValue` — саме те значення, яке чекає сервер у полі `status`.
enum HabitReportStatus {
  completed('completed'),
  skipped('skipped'),
  failed('failed');

  const HabitReportStatus(this.wireValue);

  /// Значення для відправки на сервер.
  final String wireValue;
}
