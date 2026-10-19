import 'package:equatable/equatable.dart';

import 'localized_value.dart';

/// Регулярне (повторюване) событие з `GET /api/regular-event/`.
///
/// Сервер віддає пагінований список. `name` — обʼєкт `{value, keys}` (може бути
/// зашифрованим, як [LocalizedValue]). При створенні тренування вибране событие
/// шлемо в `event.regular_event` його `id`.
///
/// `weekdays` — дні тижня повторення (0 — неділя … 6 — субота). `tags` — назви
/// тегів (звичайні рядки, не шифруються).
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

  /// Технічна назва моделі — те саме `verbose_name`, що й на сервері
  /// (`RegularEvent`). Сервер кладе його у вебсокет-повідомлення як
  /// `object_type`, тож за ним знаходимо, який кубіт має оновити список.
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

  /// Дні тижня повторення (0 — неділя … 6 — субота).
  final List<int> weekdays;

  final bool public;

  /// Час відкладеного старту (ISO-рядок), якщо задано.
  final String? delayedStartAt;

  /// Час фактичного старту (ISO-рядок), якщо подія вже починалась.
  final String? startedAt;

  final int maxDuration;

  /// Чи обовʼязкова тривалість. `null`, якщо сервер не надіслав значення.
  final bool? durationRequired;

  final bool archived;

  /// Назви тегів.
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

/// Дні тижня для форми регулярної події.
///
/// `value` — те число, яке чекає сервер у полі `weekdays`, `label` — ключ
/// перекладу для відображення.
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
