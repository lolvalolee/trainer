import 'package:equatable/equatable.dart';

import '../../utils/json.dart';
import 'localized_value.dart';

/// Пара «значення + підпис» для випадаючих списків умов.
///
/// Відповідає `{value, label}` з API-контракту. [label] — ключ перекладу
/// (сам текст додамо пізніше), [value] — технічне значення для сервера.
class ConditionOption extends Equatable {
  const ConditionOption(this.value, this.label);

  final String value;
  final String label;

  @override
  List<Object?> get props => [value, label];
}

/// Секції умов (`section`). Значення — те, що чекає сервер.
abstract final class ConditionSection {
  static const String eventRegular = 'SECTION_EVENT_REGULAR';
  static const String calendar = 'SECTION_CALENDAR';
  static const String common = 'SECTION_COMMON';
  static const String habit = 'SECTION_HABIT';
  static const String meal = 'SECTION_MEAL';
  static const String param = 'SECTION_PARAM';
  static const String training = 'SECTION_TRAINING';
  static const String stock = 'SECTION_STOCK';

  /// Усі секції для випадаючого списку, у порядку як на сервері.
  static const List<ConditionOption> all = [
    ConditionOption(eventRegular, 'Regular event'),
    ConditionOption(calendar, 'Calendar'),
    ConditionOption(common, 'Common'),
    ConditionOption(habit, 'Habit'),
    ConditionOption(meal, 'Meal'),
    ConditionOption(param, 'Parameter'),
    ConditionOption(training, 'Training'),
    ConditionOption(stock, 'Stock'),
  ];
}

/// Події (`case`), за яких спрацьовує умова.
abstract final class ConditionCase {
  static const String notStarted = 'CASE_NOT_STARTED';
  static const String regularEventFinished = 'CASE_REGULAR_EVENT_FINISHED';
  static const String regularEventPostFinished =
      'CASE_REGULAR_EVENT_POST_FINISHED';
  static const String regularEventStarted = 'CASE_REGULAR_EVENT_STARTED';
  static const String regularIncoming = 'CASE_REGULAR_INCOMING';

  static const String exactTime = 'CASE_EXACT_TIME';
  static const String exactTimeCron = 'CASE_EXACT_TIME_CRON';
  static const String reported = 'CASE_REPORTED';
  static const String notReportedTill = 'CASE_NOT_REPORTED_TILL';
  static const String mealCompleted = 'meal_completed';
  static const String mealCompletedWithDebt = 'meal_completed_with_debt';
  static const String inaction = 'CASE_INACTION';
  static const String trainingFinished = 'CASE_TRAINING_FINISHED';
  static const String ongoingDurationGreater = 'CASE_ONGOING_DURATION_GREATER';
  static const String regularCanceled = 'CASE_REGULAR_CANCELED';
  static const String userStockRoomItemAdded = 'CASE_USER_STOCK_ROOM_ITEM_ADDED';

  /// Події для регулярних подій.
  static const List<ConditionOption> eventRegular = [
    ConditionOption(notStarted, 'Not started'),
    ConditionOption(regularEventStarted, 'Started'),
    ConditionOption(regularEventFinished, 'Finished'),
    ConditionOption(regularEventPostFinished, 'Post finished'),
    ConditionOption(regularCanceled, 'Canceled'),
    ConditionOption(ongoingDurationGreater, 'Ongoing duration greater then'),
    ConditionOption(regularIncoming, 'Event incoming'),
  ];

  /// Загальні події (точний час, бездіяльність).
  static const List<ConditionOption> common = [
    ConditionOption(exactTime, 'Case exact time'),
    ConditionOption(exactTimeCron, 'Case exact time(cron)'),
    ConditionOption(inaction, 'Inactive'),
  ];

  /// Події для привычок.
  static const List<ConditionOption> habit = [
    ConditionOption(reported, 'Reported'),
    ConditionOption(notReportedTill, 'Not reported till'),
  ];

  /// Події для харчування.
  static const List<ConditionOption> meal = [
    ConditionOption(mealCompleted, 'Completed'),
    ConditionOption(mealCompletedWithDebt, 'Completed with debt'),
  ];

  /// Події для параметрів.
  static const List<ConditionOption> param = [
    ConditionOption(reported, 'Reported'),
  ];

  /// Події для тренувань.
  static const List<ConditionOption> training = [
    ConditionOption(trainingFinished, 'Finished'),
  ];

  /// Події для складу (stock).
  static const List<ConditionOption> stock = [
    ConditionOption(userStockRoomItemAdded, 'Stock room item added'),
  ];
}

/// Дії (`action`), які виконує умова.
abstract final class ConditionAction {
  static const String sendNotify = 'ACTION_SEND_NOTIFY';
  static const String runScript = 'ACTION_RUN_SCRIPT';
  static const String applyPoints = 'ACTION_APPLY_POINTS';
  static const String askAccomplish = 'ACTION_ASK_ACCOMPLISH';

  /// Усі дії для випадаючого списку.
  static const List<ConditionOption> all = [
    ConditionOption(sendNotify, 'Send notify'),
    ConditionOption(runScript, 'Run script'),
    ConditionOption(applyPoints, 'Apply points'),
  ];

  /// Дії, доступні лише для події `CASE_NOT_REPORTED_TILL`.
  static const List<ConditionOption> notReportedTill = [
    ConditionOption(askAccomplish, 'Ask accomplish'),
  ];
}

/// Імена полів у `extra_data` (і споріднених місцях).
abstract final class ConditionField {
  static const String exactTime = 'exact_time';
  static const String inactionDuration = 'inaction_duration';
  static const String duration = 'duration';
  static const String cron = 'cron';
  static const String to = 'to';
  static const String record = 'record';
  static const String pointDuration = 'point_duration';
  static const String actionName = 'action_name';

  static const String message = 'message';
  static const String script = 'script';
  static const String path = 'path';
  static const String habitResult = 'habit_result';
  static const String notReportedTill = 'not_reported_till';
}

/// Умова (condition) з `GET /api/condition/`.
///
/// Сервер віддає пагінований список. Умова описує правило: до якого обʼєкта
/// привʼязана (`section`/`object`/`content_type`), за якої події спрацьовує
/// (`case`) і що робить (`action`). Додаткові параметри дії — у `extra_data`.
///
/// `object` — поліморофний: у нього є `id` і `name` (обʼєкт `{value, keys}`,
/// тож може бути зашифрованим). `name` показуємо як підпис умови.
class Condition extends Equatable {
  const Condition({
    required this.id,
    this.section = '',
    this.caseValue = '',
    this.action = '',
    this.objectId,
    this.contentType,
    this.objectName = const LocalizedValue(),
    this.extraData,
  });

  factory Condition.fromJson(Map<String, dynamic> json) {
    final object = asMap(json['object']);
    return Condition(
      id: (json['id'] as num).toInt(),
      section: json['section'] as String? ?? '',
      caseValue: json['case'] as String? ?? '',
      action: json['action'] as String? ?? '',
      objectId: (json['object_id'] as num?)?.toInt(),
      contentType: (json['content_type'] as num?)?.toInt(),
      objectName: LocalizedValue.fromJson(object?['name']),
      extraData: asMap(json['extra_data']),
    );
  }

  final int id;

  /// Назва розділу правила (напр. `SECTION_HABIT`).
  final String section;

  /// Подія, за якої спрацьовує правило (напр. `CASE_REPORTED`).
  final String caseValue;

  /// Дія правила (напр. `ACTION_RUN_SCRIPT`).
  final String action;

  /// `id` обʼєкта, до якого привʼязана умова (у нашому випадку — привычки).
  final int? objectId;

  /// Тип обʼєкта (`content_type_id`), напр. `UserHabit`.
  final int? contentType;

  /// Назва привʼязаного обʼєкта (обʼєкт `{value, keys}`, може бути зашифрована).
  final LocalizedValue objectName;

  /// Довільні параметри дії. Сервер може віддати `null` або обʼєкт.
  final Map<String, dynamic>? extraData;

  /// Читабельний опис умови — перенос логіки з фронтенду.
  ///
  /// Складається з опису дії ([_actionDescription]) і опису події/обʼєкта
  /// залежно від [section]. Фрази поки англійською (ключі для майбутнього
  /// перекладу); [passwordFor] потрібен, щоб розшифрувати назву обʼєкта.
  String description(String? Function(String name) passwordFor) {
    return switch (section) {
      ConditionSection.eventRegular =>
        _describeEventRegular(passwordFor),
      ConditionSection.common => _describeCommon(),
      ConditionSection.habit => _describeHabit(passwordFor),
      ConditionSection.param => _describeParam(),
      ConditionSection.training => _describeTraining(),
      _ => '',
    };
  }

  /// Опис дії. Для кожного `action` — своя фраза.
  String _actionDescription() {
    switch (action) {
      case ConditionAction.runScript:
        final name = _extraString(ConditionField.actionName);
        return '$phraseExecuteScript ($name)';
      case ConditionAction.sendNotify:
        return phraseSendNotify;
      case ConditionAction.applyPoints:
        final record = _extraString(ConditionField.record);
        final duration = _extraDuration(ConditionField.pointDuration);
        return 'apply $record points per $duration';
      case ConditionAction.askAccomplish:
        return phraseAskAccomplish;
      default:
        return '';
    }
  }

  /// `SECTION_COMMON`: точний час, cron або бездіяльність.
  String _describeCommon() {
    switch (caseValue) {
      case ConditionCase.exactTime:
        return '${_actionDescription()} $phraseAt '
            '${_extraString(ConditionField.exactTime)}';
      case ConditionCase.inaction:
        final minutes = _extraMinutes(ConditionField.inactionDuration);
        return '${_actionDescription()} $phraseIfInactionFor $minutes '
            '$phraseMinutes';
      case ConditionCase.exactTimeCron:
        return '${_actionDescription()} $phraseAt '
            '${_extraString(ConditionField.cron)}';
      default:
        return '';
    }
  }

  /// `SECTION_HABIT`: дія + назва привычки + умова події.
  String _describeHabit(String? Function(String name) passwordFor) {
    final habit = objectName.deciphered(passwordFor);
    final caseDescription = caseValue == ConditionCase.notReportedTill
        ? '$phraseNotReportedTill '
            '${_extraString(ConditionField.notReportedTill)}'
        : phraseNoDescription;
    return '${_actionDescription()} $phraseIf ($phraseHabit) '
        '$habit $caseDescription';
  }

  /// `SECTION_PARAM`: стала фраза.
  String _describeParam() => '${_actionDescription()} if param reported';

  /// `SECTION_TRAINING`: стала фраза.
  String _describeTraining() =>
      '${_actionDescription()} if training finished';

  /// `SECTION_EVENT_REGULAR`: дія + назва події + умова події.
  String _describeEventRegular(String? Function(String name) passwordFor) {
    final event = objectName.deciphered(passwordFor);
    final caseDescription = switch (caseValue) {
      ConditionCase.notStarted =>
        '$phraseNotStartedTill ${_extraString(ConditionField.to)}',
      ConditionCase.regularIncoming =>
        '$phraseGoingStartIn ${_extraDuration(ConditionField.duration)}',
      ConditionCase.ongoingDurationGreater =>
        '$phraseOngoingDurationGreaterThen '
            '${_extraDuration(ConditionField.duration)}',
      ConditionCase.regularEventFinished => phraseFinished,
      ConditionCase.regularEventStarted => phraseStarted,
      ConditionCase.regularCanceled => phraseCanceled,
      ConditionCase.regularEventPostFinished =>
        '$phraseFinishedAgo ${_extraDuration(ConditionField.duration)}',
      _ => phraseNoDescription,
    };
    return '${_actionDescription()} $phraseIf ($phraseRegularEvent) '
        '$event $caseDescription';
  }

  /// Рядкове значення з `extra_data` за [key]; `''`, якщо немає.
  String _extraString(String key) {
    final value = extraData?[key];
    return value == null ? '' : '$value';
  }

  /// Секунди з `extra_data` за [key], перетворені на людяний рядок
  /// (напр. «5 minutes»). Порожньо, якщо значення немає.
  String _extraDuration(String key) {
    final value = extraData?[key];
    if (value is! num) return '';
    return _humanizeSeconds(value.toInt());
  }

  /// Хвилини з `extra_data` за [key] (секунди / 60), як число.
  num _extraMinutes(String key) {
    final value = extraData?[key];
    if (value is! num) return 0;
    return value / 60;
  }

  @override
  List<Object?> get props => [
        id,
        section,
        caseValue,
        action,
        objectId,
        contentType,
        objectName,
        extraData,
      ];
}

/// Фрази-заглушки для опису умови (ключі для майбутнього перекладу).
const String phraseExecuteScript = 'execute script';
const String phraseSendNotify = 'send notify';
const String phraseAskAccomplish = 'ask accomplish';
const String phraseAt = 'at';
const String phraseIfInactionFor = 'if inaction for';
const String phraseMinutes = 'minutes';
const String phraseNotReportedTill = 'not reported till';
const String phraseNoDescription = 'not description';
const String phraseIf = 'if';
const String phraseHabit = 'Habit';
const String phraseRegularEvent = 'Regular event';
const String phraseNotStartedTill = 'not started till';
const String phraseGoingStartIn = 'going start in';
const String phraseOngoingDurationGreaterThen = 'ongoing duration greater then';
const String phraseFinished = 'finished';
const String phraseStarted = 'started';
const String phraseCanceled = 'canceled';
const String phraseFinishedAgo = 'finished %s ago';

/// Перетворює секунди на людяний рядок на кшталт moment.duration(...).humanize().
///
/// Підтримує найпоширеніші одиниці (секунди/хвилини/години/дні). Для точності
/// як у `moment` тут не потрібно — достатньо, щоб опис читався.
String _humanizeSeconds(int seconds) {
  final abs = seconds.abs();
  if (abs < 60) return '$abs ${_plural(abs, 'second')}';
  final minutes = abs ~/ 60;
  if (minutes < 60) return '$minutes ${_plural(minutes, 'minute')}';
  final hours = minutes ~/ 60;
  if (hours < 24) return '$hours ${_plural(hours, 'hour')}';
  final days = hours ~/ 24;
  return '$days ${_plural(days, 'day')}';
}

/// Просте множення слова за англійськими правилами (`1 minute`, `2 minutes`).
String _plural(int value, String unit) => value == 1 ? unit : '${unit}s';
