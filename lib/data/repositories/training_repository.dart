import '../../domain/models/training.dart';
import '../services/training_api.dart';
import 'auth_repository.dart';

/// Джерело тренувань користувача.
///
/// Не зберігає токен самостійно — бере його з [AuthRepository] перед запитом,
/// тож токен завжди актуальний.
class TrainingRepository {
  TrainingRepository({
    required TrainingApi api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final TrainingApi _api;
  final AuthRepository _auth;

  Future<List<Training>> fetchTrainings() {
    final token = _auth.current.access;
    if (token == null || token.isEmpty) {
      throw StateError('Немає токена доступу — спершу потрібен вхід');
    }
    return _api.fetchTrainings(accessToken: token);
  }

  /// Одне тренування за id — для екрана деталей.
  Future<Training> fetchTraining(int id) {
    final token = _auth.current.access;
    if (token == null || token.isEmpty) {
      throw StateError('Немає токена доступу — спершу потрібен вхід');
    }
    return _api.fetchTraining(accessToken: token, id: id);
  }
}

