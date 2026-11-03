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

  /// Події, привʼязані до регулярної події [regularEventId].
  Future<List<Event>> fetchEventsByRegularEvent(int regularEventId) {
    final token = _auth.current.access;
    if (token == null || token.isEmpty) {
      throw StateError('Немає токена доступу — спершу потрібен вхід');
    }
    return _api.fetchEventsByRegularEvent(
      accessToken: token,
      regularEventId: regularEventId,
    );
  }

  /// Події, що починаються між [from] включно та [to] (не включно).
  ///
  /// Обидві межі — готові ISO-рядки з офсетом зони профілю.
  Future<List<Event>> fetchEventsBetween({
    required String startFrom,
    required String startBefore,
  }) {
    final token = _auth.current.access;
    if (token == null || token.isEmpty) {
      throw StateError('Немає токена доступу — спершу потрібен вхід');
    }
    return _api.fetchEventsBetween(
      accessToken: token,
      startFrom: startFrom,
      startBefore: startBefore,
    );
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

  /// Одне событие за id (`GET /api/event/<id>/`) — для форми редагування.
  Future<Event> fetchEvent(int id) {
    final token = _auth.current.access;
    if (token == null || token.isEmpty) {
      throw StateError('Немає токена доступу — спершу потрібен вхід');
    }
    return _api.fetchEvent(accessToken: token, id: id);
  }

  /// Створює событие (`POST /api/event/`).
  Future<Event> createEvent({
    /// `null` — назву очищено (`"title": null` у тілі).
    required Map<String, dynamic>? title,
    String? start,
    String? end,
    int? regularEvent,
    Map<String, dynamic>? extraData,
  }) {
    final token = _auth.current.access;
    if (token == null || token.isEmpty) {
      throw StateError('Немає токена доступу — спершу потрібен вхід');
    }
    return _api.createEvent(
      accessToken: token,
      title: title,
      start: start,
      end: end,
      regularEvent: regularEvent,
      extraData: extraData,
    );
  }

  /// Оновлює событие [id] (`PATCH /api/event/<id>/`).
  Future<Event> updateEvent({
    required int id,
    Map<String, dynamic>? title,
    bool clearTitle = false,
    String? start,
    String? end,
    int? regularEvent,
    Map<String, dynamic>? extraData,
  }) {
    final token = _auth.current.access;
    if (token == null || token.isEmpty) {
      throw StateError('Немає токена доступу — спершу потрібен вхід');
    }
    return _api.updateEvent(
      accessToken: token,
      id: id,
      title: title,
      clearTitle: clearTitle,
      start: start,
      end: end,
      regularEvent: regularEvent,
      extraData: extraData,
    );
  }
}
