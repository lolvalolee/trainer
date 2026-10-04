import 'package:equatable/equatable.dart';

import '../../utils/json.dart';
import 'localized_value.dart';
import 'user_exercise.dart';

/// Тренування користувача з `GET /api/user-training/`.
///
/// Сервер віддає пагінований список. Нас тут цікавить заголовок: він береться
/// з привʼязаної події (`event`) або, якщо події немає, показується заглушка
/// «створи назву». `extra_data` — необовʼязковий довільний обʼєкт: сервер
/// може його не надіслати взагалі або повернути `null`.
///
/// Усі призначення вправ приходять усередині тренування, тож для екрана
/// деталей окремий запит не обовʼязковий — але екран деталей робить його,
/// щоб мати свіжі дані саме цієї тренировки.
class Training extends Equatable {
  const Training({
    required this.id,
    this.exercises = const [],
    this.event,
    this.status = '',
    this.extraData,
  });

  /// Технічна назва моделі — те саме `verbose_name`, що й на сервері
  /// (`UserTraining`). Використовується там, де потрібен стабільний
  /// машинний ідентифікатор типу контенту, а не локалізований підпис.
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

  /// Подія є, і в неї є непорожній заголовок — отже, можна показати його.
  bool get hasEventTitle {
    final t = event?.title.text.trim() ?? '';
    return event != null && t.isNotEmpty;
  }

  /// Текст заголовка: назва події або прохання створити її.
  String get title =>
      hasEventTitle ? event!.title.text : 'TODO: create name';

  @override
  List<Object?> get props => [id, exercises, event, status, extraData];
}

/// Призначення вправи в межах тренування.
///
/// `position` — порядок, `count`/`countDone` — скільки треба зробити й скільки
/// зроблено, `done` — чи завершено.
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
        // Через [asMap]: на web мапа приходить як ImmutableMap і пряма
        // перевірка типу хибно дає `false`.
        extraData: asMap(json['extra_data']),
      );

  final int id;
  final UserExercise exercise;
  final int count;
  final int position;
  final int countDone;
  final bool done;

  /// Довільні дані призначення. Сервер може віддати `null` або обʼєкт —
  /// саме сюди дописується `skipped`, коли вправу пропускають.
  final Map<String, dynamic>? extraData;

  /// `extra_data` з доданим `skipped = 'on'`, не затираючи наявні ключі.
  Map<String, dynamic> get extraDataWithSkipped => {
        ...?extraData,
        'skipped': 'on',
      };

  /// Чи позначена вправа пропущеною. Дивимось саме на наявність непорожнього
  /// `extra_data.skipped`: сервер може писати `'on'`, `true` тощо.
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

/// Подія, привʼязана до тренування. `title` — обʼєкт `{value, keys}` (може бути
/// зашифрованим), тому дістаємо текст через [LocalizedValue]. `start` — ISO-дата.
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

