import '../../domain/models/user_exercise.dart';
import '../services/user_exercise_api.dart';
import 'auth_repository.dart';

/// Джерело вправ користувача.
///
/// Сам не зберігає токен — бере його з [AuthRepository] перед кожним запитом.
/// Так токен завжди актуальний, і не треба дублювати логіку зберігання.
class UserExerciseRepository {
  UserExerciseRepository({
    required UserExerciseApi api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final UserExerciseApi _api;
  final AuthRepository _auth;

  Future<List<UserExercise>> fetchExercises() {
    final token = _auth.current.access;
    if (token == null || token.isEmpty) {
      throw StateError('Немає токена доступу — спершу потрібен вхід');
    }
    return _api.fetchExercises(accessToken: token);
  }
}
