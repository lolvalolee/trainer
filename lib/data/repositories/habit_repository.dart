import '../../domain/models/habit.dart';
import '../services/habit_api.dart';
import 'auth_repository.dart';

/// Джерело привычок користувача.
///
/// Сам не зберігає токен — бере його з [AuthRepository] перед кожним запитом.
class HabitRepository {
  HabitRepository({required HabitApi api, required AuthRepository auth})
      : _api = api,
        _auth = auth;

  final HabitApi _api;
  final AuthRepository _auth;

  Future<List<Habit>> fetchHabits() {
    return _api.fetchHabits(accessToken: _requireToken());
  }

  /// Створює привычку. `value` — уже зашифрована назва (або відкрита, якщо
  /// ключів не вибрано), `keys` — назви вибраних ключів у порядку шифрування.
  Future<Habit> createHabit({
    required String value,
    required List<String> keys,
    required int countPerDay,
  }) {
    return _api.createHabit(
      accessToken: _requireToken(),
      value: value,
      keys: keys,
      countPerDay: countPerDay,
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
