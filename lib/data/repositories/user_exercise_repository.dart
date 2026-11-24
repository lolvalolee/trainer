import '../../domain/models/user_exercise.dart';
import '../services/user_exercise_api.dart';
import 'auth_repository.dart';

/// The source of the user's exercises.
///
/// It does not store the token itself — it takes it from [AuthRepository]
/// before every request, so the token is always current.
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

  /// `PUT` is a full replacement. The name always goes: the new one ([value]),
  /// an emptied one ([clearName]) or the previous one ([keepName] — the
  /// `{value, keys}` exactly as it came from the server).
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
