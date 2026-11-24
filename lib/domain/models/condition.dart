import 'package:equatable/equatable.dart';

import '../../utils/json.dart';
import 'localized_value.dart';

/// A "value + label" pair for condition dropdowns.
///
/// Matches `{value, label}` from the API contract. [label] is a translation key
/// (the text itself comes later), [value] is the technical value for the
/// server.
class ConditionOption extends Equatable {
  const ConditionOption(this.value, this.label);

  final String value;
  final String label;

  @override
  List<Object?> get props => [value, label];
}

/// Condition sections (`section`). The values are what the server expects.
abstract final class ConditionSection {
  static const String eventRegular = 'SECTION_EVENT_REGULAR';
  static const String calendar = 'SECTION_CALENDAR';
  static const String common = 'SECTION_COMMON';
  static const String habit = 'SECTION_HABIT';
  static const String meal = 'SECTION_MEAL';
  static const String param = 'SECTION_PARAM';
  static const String training = 'SECTION_TRAINING';
  static const String stock = 'SECTION_STOCK';

  /// All sections for the dropdown, in the server's order.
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

/// Events (`case`) that trigger a condition.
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

  /// Events for regular events.
  static const List<ConditionOption> eventRegular = [
    ConditionOption(notStarted, 'Not started'),
    ConditionOption(regularEventStarted, 'Started'),
    ConditionOption(regularEventFinished, 'Finished'),
    ConditionOption(regularEventPostFinished, 'Post finished'),
    ConditionOption(regularCanceled, 'Canceled'),
    ConditionOption(ongoingDurationGreater, 'Ongoing duration greater then'),
    ConditionOption(regularIncoming, 'Event incoming'),
  ];

  /// Common events (exact time, inaction).
  static const List<ConditionOption> common = [
    ConditionOption(exactTime, 'Case exact time'),
    ConditionOption(exactTimeCron, 'Case exact time(cron)'),
    ConditionOption(inaction, 'Inactive'),
  ];

  /// Events for habits.
  static const List<ConditionOption> habit = [
    ConditionOption(reported, 'Reported'),
    ConditionOption(notReportedTill, 'Not reported till'),
  ];

  /// Events for meals.
  static const List<ConditionOption> meal = [
    ConditionOption(mealCompleted, 'Completed'),
    ConditionOption(mealCompletedWithDebt, 'Completed with debt'),
  ];

  /// Events for parameters.
  static const List<ConditionOption> param = [
    ConditionOption(reported, 'Reported'),
  ];

  /// Events for trainings.
  static const List<ConditionOption> training = [
    ConditionOption(trainingFinished, 'Finished'),
  ];

  /// Events for stock.
  static const List<ConditionOption> stock = [
    ConditionOption(userStockRoomItemAdded, 'Stock room item added'),
  ];
}

/// Actions (`action`) a condition performs.
abstract final class ConditionAction {
  static const String sendNotify = 'ACTION_SEND_NOTIFY';
  static const String runScript = 'ACTION_RUN_SCRIPT';
  static const String applyPoints = 'ACTION_APPLY_POINTS';
  static const String askAccomplish = 'ACTION_ASK_ACCOMPLISH';

  /// All actions for the dropdown.
  static const List<ConditionOption> all = [
    ConditionOption(sendNotify, 'Send notify'),
    ConditionOption(runScript, 'Run script'),
    ConditionOption(applyPoints, 'Apply points'),
  ];

  /// Actions available only for the `CASE_NOT_REPORTED_TILL` event.
  static const List<ConditionOption> notReportedTill = [
    ConditionOption(askAccomplish, 'Ask accomplish'),
  ];
}

/// Field names in `extra_data` (and related places).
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

/// A condition from `GET /api/condition/`.
///
/// The server returns a paginated list. A condition describes a rule: which
/// object it is bound to (`section`/`object`/`content_type`), which event
/// triggers it (`case`) and what it does (`action`). Extra action parameters
/// live in `extra_data`.
///
/// `object` is polymorphic: it has `id` and `name` (a `{value, keys}` object,
/// so it may be encrypted). `name` is shown as the condition's label.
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

  /// The rule's section name (e.g. `SECTION_HABIT`).
  final String section;

  /// The event that triggers the rule (e.g. `CASE_REPORTED`).
  final String caseValue;

  /// The rule's action (e.g. `ACTION_RUN_SCRIPT`).
  final String action;

  /// `id` of the object the condition is bound to (a habit, in our case).
  final int? objectId;

  /// Object type (`content_type_id`), e.g. `UserHabit`.
  final int? contentType;

  /// Name of the bound object (a `{value, keys}` object, may be encrypted).
  final LocalizedValue objectName;

  /// Free-form action parameters. The server may return `null` or an object.
  final Map<String, dynamic>? extraData;

  /// A readable description of the condition — the frontend logic.
  ///
  /// Built from the action description ([_actionDescription]) and the
  /// event/object description depending on [section]. The phrases are in
  /// English for now (translation keys come later); [passwordFor] is needed to
  /// decrypt the object name.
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

  /// Description of the action. Each `action` has its own phrase.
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

  /// `SECTION_COMMON`: exact time, cron or inaction.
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

  /// `SECTION_HABIT`: action + habit name + event condition.
  String _describeHabit(String? Function(String name) passwordFor) {
    final habit = objectName.deciphered(passwordFor);
    final caseDescription = caseValue == ConditionCase.notReportedTill
        ? '$phraseNotReportedTill '
            '${_extraString(ConditionField.notReportedTill)}'
        : phraseNoDescription;
    return '${_actionDescription()} $phraseIf ($phraseHabit) '
        '$habit $caseDescription';
  }

  /// `SECTION_PARAM`: a fixed phrase.
  String _describeParam() => '${_actionDescription()} if param reported';

  /// `SECTION_TRAINING`: a fixed phrase.
  String _describeTraining() =>
      '${_actionDescription()} if training finished';

  /// `SECTION_EVENT_REGULAR`: action + event name + event condition.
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

  /// String value from `extra_data` by [key]; `''` when absent.
  String _extraString(String key) {
    final value = extraData?[key];
    return value == null ? '' : '$value';
  }

  /// Seconds from `extra_data` by [key], turned into a human string (e.g.
  /// "5 minutes"). Empty when absent.
  String _extraDuration(String key) {
    final value = extraData?[key];
    if (value is! num) return '';
    return _humanizeSeconds(value.toInt());
  }

  /// Minutes from `extra_data` by [key] (seconds / 60) as a number.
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

/// Placeholder phrases describing a condition (translation keys come later).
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

/// Turns seconds into a human string, like moment.duration(...).humanize().
///
/// Supports the common units (seconds/minutes/hours/days). `moment`-level
/// precision is not needed here — the description only has to read well.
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

/// Simple pluralisation by English rules (`1 minute`, `2 minutes`).
String _plural(int value, String unit) => value == 1 ? unit : '${unit}s';
