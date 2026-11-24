import '../../domain/models/condition.dart';
import '../../domain/models/habit.dart';
import '../../domain/models/handler.dart';
import '../services/condition_api.dart';
import '../services/habit_api.dart';
import '../services/handler_api.dart';
import 'auth_repository.dart';

/// The source of the user's habits.
///
/// It does not store the token itself — it takes it from [AuthRepository]
/// before every request, so the token is always current.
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

  /// One habit by id — for the details screen.
  Future<Habit> fetchHabit(int id) {
    return _api.fetchHabit(accessToken: _requireToken(), id: id);
  }

  /// The conditions linked to the [objectId] of type [contentType].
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

  /// The list of handler scripts — to pick one in an `ACTION_RUN_SCRIPT`
  /// rule.
  ///
  /// [search] is a search string by name (server-side filtering).
  Future<List<Handler>> fetchHandlers({String? search}) {
    return _handlerApi.fetchHandlers(
      accessToken: _requireToken(),
      search: search,
    );
  }

  /// Creates a condition for the [objectId] of type [contentType].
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

  /// Creates a habit. `value` is the already encrypted name (or open when no
  /// key was chosen), `keys` the names of the chosen keys in encryption order.
  /// [countPerDay] is how many times a day; `null` when not set.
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

  /// Sends a habit completion report for [id].
  ///
  /// [date] is an ISO string with the user's zone offset, [status] one of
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
    final token = _auth.tokenOrThrow;
    return token;
  }
}
