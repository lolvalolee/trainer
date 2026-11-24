import '../../domain/models/event.dart';
import '../services/current_event_api.dart';
import 'auth_repository.dart';

/// The source of the current events.
///
/// It does not store the token itself — it takes it from [AuthRepository]
/// before every request, so the token is always current.
class CurrentEventRepository {
  CurrentEventRepository({
    required CurrentEventApi api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final CurrentEventApi _api;
  final AuthRepository _auth;

  Future<List<Event>> fetchEvents() {
    final token = _auth.tokenOrThrow;
    return _api.fetchEvents(accessToken: token);
  }

  /// The events linked to the regular event [regularEventId].
  Future<List<Event>> fetchEventsByRegularEvent(int regularEventId) {
    final token = _auth.tokenOrThrow;
    return _api.fetchEventsByRegularEvent(
      accessToken: token,
      regularEventId: regularEventId,
    );
  }

  /// The events starting between [startFrom] inclusive and [startBefore]
  /// exclusive.
  ///
  /// Both bounds are ready ISO strings with the profile zone offset.
  Future<List<Event>> fetchEventsBetween({
    required String startFrom,
    required String startBefore,
  }) {
    final token = _auth.tokenOrThrow;
    return _api.fetchEventsBetween(
      accessToken: token,
      startFrom: startFrom,
      startBefore: startBefore,
    );
  }

  Future<void> endEvent({required int id, required String end}) {
    final token = _auth.tokenOrThrow;
    return _api.endEvent(accessToken: token, id: id, end: end);
  }

  Future<void> deleteEvent(int id) {
    final token = _auth.tokenOrThrow;
    return _api.deleteEvent(accessToken: token, id: id);
  }

  /// One event by id (`GET /api/event/<id>/`) — for the edit form.
  Future<Event> fetchEvent(int id) {
    final token = _auth.tokenOrThrow;
    return _api.fetchEvent(accessToken: token, id: id);
  }

  /// Creates an event (`POST /api/event/`).
  Future<Event> createEvent({
    /// `null` — the title is cleared (`"title": null` in the body).
    required Map<String, dynamic>? title,
    String? start,
    String? end,
    int? regularEvent,
    Map<String, dynamic>? extraData,
  }) {
    final token = _auth.tokenOrThrow;
    return _api.createEvent(
      accessToken: token,
      title: title,
      start: start,
      end: end,
      regularEvent: regularEvent,
      extraData: extraData,
    );
  }

  /// Updates the event [id] (`PATCH /api/event/<id>/`).
  Future<Event> updateEvent({
    required int id,
    Map<String, dynamic>? title,
    bool clearTitle = false,
    String? start,
    String? end,
    int? regularEvent,
    Map<String, dynamic>? extraData,
  }) {
    final token = _auth.tokenOrThrow;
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
