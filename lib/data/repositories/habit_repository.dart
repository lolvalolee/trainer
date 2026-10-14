import '../../domain/models/condition.dart';
import '../../domain/models/habit.dart';
import '../../domain/models/handler.dart';
import '../services/condition_api.dart';
import '../services/habit_api.dart';
import '../services/handler_api.dart';
import 'auth_repository.dart';

/// Джерело привычок користувача.
///
/// Сам не зберігає токен — бере його з [AuthRepository] перед кожним запитом.
class HabitRepository {
  HabitRepository({
    required HabitApi api,
    required ConditionApi conditionApi,
    required HandlerApi handlerApi,
    required AuthRepository auth,
  })  : _api = api,
        _conditionApi = conditionApi,
        _handlerApi = handlerApi,
        _auth = auth;

  final HabitApi _api;
  final ConditionApi _conditionApi;
  final HandlerApi _handlerApi;
  final AuthRepository _auth;

  Future<List<Habit>> fetchHabits() {
    return _api.fetchHabits(accessToken: _requireToken());
  }

  /// Одна привычка за id — для екрана деталей.
  Future<Habit> fetchHabit(int id) {
    return _api.fetchHabit(accessToken: _requireToken(), id: id);
  }

  /// Умови, привʼязані до обʼєкта [objectId] типу [contentType].
  Future<List<Condition>> fetchConditions({
    required int objectId,
    required int contentType,
  }) {
    return _conditionApi.fetchConditions(
      accessToken: _requireToken(),
      objectId: objectId,
      contentType: contentType,
    );
  }

  /// Список скриптів-обробників — для вибору у правилі `ACTION_RUN_SCRIPT`.
  ///
  /// [search] — рядок пошуку за назвою (серверна фільтрація).
  Future<List<Handler>> fetchHandlers({String? search}) {
    return _handlerApi.fetchHandlers(
      accessToken: _requireToken(),
      search: search,
    );
  }

  /// Створює умову для обʼєкта [objectId] типу [contentType].
  Future<void> createCondition({
    required String section,
    required int objectId,
    required int contentType,
    required String caseValue,
    required String action,
    Map<String, dynamic>? extraData,
  }) {
    return _conditionApi.createCondition(
      accessToken: _requireToken(),
      section: section,
      objectId: objectId,
      contentType: contentType,
      caseValue: caseValue,
      action: action,
      extraData: extraData,
    );
  }

  /// Створює привычку. `value` — уже зашифрована назва (або відкрита, якщо
  /// ключів не вибрано), `keys` — назви вибраних ключів у порядку шифрування.
  /// [countPerDay] — скільки разів на день; `null`, якщо не задано.
  Future<Habit> createHabit({
    required String value,
    required List<String> keys,
    int? countPerDay,
  }) {
    return _api.createHabit(
      accessToken: _requireToken(),
      value: value,
      keys: keys,
      countPerDay: countPerDay,
    );
  }

  /// Надсилає звіт про виконання привычки за [id].
  ///
  /// [date] — ISO-рядок з офсетом зони користувача, [status] — один зі
  /// `completed` / `skipped` / `failed`.
  Future<void> report({
    required int id,
    required String date,
    required String status,
  }) {
    return _api.report(
      accessToken: _requireToken(),
      id: id,
      date: date,
      status: status,
    );
  }

  String _requireToken() {
    final token = _auth.current.access;
    if (token == null || token.isEmpty) {
      throw StateError('Немає токена доступу — спершу потрібен вхід');
    }
    return token;
  }
}
