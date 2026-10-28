import '../../domain/models/regular_event.dart';
import '../../domain/models/tag.dart';
import '../services/regular_event_api.dart';
import 'auth_repository.dart';

/// Джерело регулярних подій користувача.
///
/// Токен бере з [AuthRepository] перед запитом, тож він завжди актуальний.
class RegularEventRepository {
  RegularEventRepository({
    required RegularEventApi api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final RegularEventApi _api;
  final AuthRepository _auth;

  Future<List<RegularEvent>> fetchEvents() {
    return _api.fetchEvents(accessToken: _requireToken());
  }

  /// Усі теги користувача — для мультиселекта у формі події.
  Future<List<Tag>> fetchTags() {
    return _api.fetchTags(accessToken: _requireToken());
  }

  /// Створює регулярну подію. `value` — назва (за потреби зашифрована),
  /// `keys` — назви вибраних ключів, `tags` — назви тегів.
  Future<RegularEvent> createEvent({
    required String value,
    required List<String> keys,
    required List<String> tags,
    bool? public,
    int? maxDuration,
    bool? durationRequired,
  }) {
    return _api.createEvent(
      accessToken: _requireToken(),
      value: value,
      keys: keys,
      tags: tags,
      public: public,
      maxDuration: maxDuration,
      durationRequired: durationRequired,
    );
  }

  /// Запускає регулярну подію [id]. `title`/`titleKeys` — повна копія назви
  /// події (`{value, keys}`), `start` — час старту з офсетом зони профілю.
  Future<void> startEvent({
    required int id,
    required String title,
    required List<String> titleKeys,
    required String start,
  }) {
    return _api.startEvent(
      accessToken: _requireToken(),
      id: id,
      title: title,
      titleKeys: titleKeys,
      start: start,
    );
  }

  /// Завершує регулярну подію [id]. `end` — час завершення з офсетом зони.
  Future<void> endEvent({required int id, required String end}) {
    return _api.endEvent(accessToken: _requireToken(), id: id, end: end);
  }

  /// Оновлює регулярну подію [id] (`PATCH`).
  Future<RegularEvent> updateEvent({
    required int id,
    required String value,
    required List<String> keys,
    required List<String> tags,
    bool? public,
  }) {
    return _api.updateEvent(
      accessToken: _requireToken(),
      id: id,
      value: value,
      keys: keys,
      tags: tags,
      public: public,
    );
  }

  /// Видаляє регулярну подію [id].
  Future<void> deleteEvent(int id) {
    return _api.deleteEvent(accessToken: _requireToken(), id: id);
  }

  String _requireToken() {
    final token = _auth.current.access;
    if (token == null || token.isEmpty) {
      throw StateError('Немає токена доступу — спершу потрібен вхід');
    }
    return token;
  }
}
