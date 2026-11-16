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
    final token = _requireToken();
    return _api.fetchExercises(accessToken: token);
  }

  Future<UserExercise> createExercise({
    required String value,
    required List<String> keys,
    required Map<String, dynamic> extraData,
  }) {
    final token = _requireToken();
    return _api.createExercise(
      accessToken: token,
      value: value,
      keys: keys,
      extraData: extraData,
    );
  }

  /// `PUT` — полная замена. Имя уходит всегда: новое ([value]),
  /// обнулённое ([clearName]) или прежнее ([keepName] — `{value, keys}` как
  /// есть с сервера).
  Future<void> updateExercise({
    required int id,
    String? value,
    List<String>? keys,
    bool clearName = false,
    Map<String, dynamic>? keepName,
    required Map<String, dynamic> extraData,
  }) {
    final token = _requireToken();
    return _api.updateExercise(
      accessToken: token,
      id: id,
      value: value,
      keys: keys,
      clearName: clearName,
      keepName: keepName,
      extraData: extraData,
    );
  }

  Future<void> deleteExercise({required int id}) {
    final token = _requireToken();
    return _api.deleteExercise(accessToken: token, id: id);
  }

  String _requireToken() {
    final token = _auth.tokenOrThrow;
    return token;
  }
}

