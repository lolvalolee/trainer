import '../../domain/models/event.dart';
import '../services/current_event_api.dart';
import 'auth_repository.dart';

/// Джерело поточних событий.
///
/// Токен бере з [AuthRepository] перед запитом, тож він завжди актуальний.
class CurrentEventRepository {
  CurrentEventRepository({
    required CurrentEventApi api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final CurrentEventApi _api;
  final AuthRepository _auth;

  Future<List<Event>> fetchEvents() {
    final token = _auth.current.access;
    if (token == null || token.isEmpty) {
      throw StateError('Немає токена доступу — спершу потрібен вхід');
    }
    return _api.fetchEvents(accessToken: token);
  }

  Future<void> endEvent({required int id, required String end}) {
    final token = _auth.current.access;
    if (token == null || token.isEmpty) {
      throw StateError('Немає токена доступу — спершу потрібен вхід');
    }
    return _api.endEvent(accessToken: token, id: id, end: end);
  }

  Future<void> deleteEvent(int id) {
    final token = _auth.current.access;
    if (token == null || token.isEmpty) {
      throw StateError('Немає токена доступу — спершу потрібен вхід');
    }
    return _api.deleteEvent(accessToken: token, id: id);
  }
}
