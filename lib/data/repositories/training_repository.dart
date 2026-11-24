import '../../domain/models/training.dart';
import '../services/training_api.dart';
import 'auth_repository.dart';

/// The source of the user's trainings.
///
/// It does not store the token itself — it takes it from [AuthRepository]
/// before every request, so the token is always current.
class TrainingRepository {
  TrainingRepository({
    required TrainingApi api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final TrainingApi _api;
  final AuthRepository _auth;

  Future<List<Training>> fetchTrainings() {
    final token = _auth.tokenOrThrow;
    return _api.fetchTrainings(accessToken: token);
  }

  /// One training by id — for the details screen.
  Future<Training> fetchTraining(int id) {
    final token = _auth.tokenOrThrow;
    return _api.fetchTraining(accessToken: token, id: id);
  }

  /// Creates a training on the server. `event` is the event object or `null`.
  Future<Training> createTraining({
    required List<Map<String, dynamic>> exercises,
    required Map<String, dynamic>? event,
    required Map<String, dynamic>? mainPageDisplay,
  }) {
    final token = _auth.tokenOrThrow;
    return _api.createTraining(
      accessToken: token,
      exercises: exercises,
      event: event,
      mainPageDisplay: mainPageDisplay,
    );
  }

  /// Marks an exercise as done: `done = true`, `count_done = count`.
  Future<void> markExerciseDone(TrainingExercise exercise) {
    final token = _auth.tokenOrThrow;
    return _api.markExerciseDone(
      accessToken: token,
      exerciseId: exercise.id,
      count: exercise.count,
    );
  }

  /// Marks an exercise as skipped: adds `skipped = 'on'` to `extra_data`.
  Future<void> markExerciseSkipped(TrainingExercise exercise) {
    final token = _auth.tokenOrThrow;
    return _api.markExerciseSkipped(
      accessToken: token,
      exerciseId: exercise.id,
      extraData: exercise.extraDataWithSkipped,
    );
  }
}
