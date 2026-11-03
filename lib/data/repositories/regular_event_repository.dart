import '../../domain/models/condition.dart';
import '../../domain/models/handler.dart';
import '../../domain/models/regular_event.dart';
import '../../domain/models/tag.dart';
import '../services/condition_api.dart';
import '../services/handler_api.dart';
import '../services/regular_event_api.dart';
import 'auth_repository.dart';

/// Джерело регулярних подій користувача.
///
/// Токен бере з [AuthRepository] перед запитом, тож він завжди актуальний.
/// Також уміє тягти **умови** регулярної події через спільний [ConditionApi]
/// (той самий ендпоінт `/api/condition/`, що й у привычок).
class RegularEventRepository {
  RegularEventRepository({
    required RegularEventApi api,
    required ConditionApi conditionApi,
    required HandlerApi handlerApi,
    required AuthRepository auth,
  })  : _api = api,
        _conditionApi = conditionApi,
        _handlerApi = handlerApi,
        _auth = auth;

  final RegularEventApi _api;
  final ConditionApi _conditionApi;
  final HandlerApi _handlerApi;
  final AuthRepository _auth;

  /// Скрипти-обробники для дії `ACTION_RUN_SCRIPT` (`/api/handler/`).
  Future<List<Handler>> fetchHandlers({String? search}) {
    return _handlerApi.fetchHandlers(
      accessToken: _requireToken(),
      search: search,
    );
  }

  Future<List<RegularEvent>> fetchEvents() {
    return _api.fetchEvents(accessToken: _requireToken());
  }

  /// Умови, привʼязані до регулярної події [objectId] типу [contentType]
  /// (`GET /api/condition/?object_id=&content_type=`).
  Future<List<Condition>> fetchConditions({
    required int objectId,
    required int contentType,
  }) {
    return _conditionApi.fetchConditions(
      accessToken: _requireToken(),
      objectId: objectId,
      contentType: contentType,
    );
  }

  /// Створює умову для регулярної події (`POST /api/condition/`).
  Future<void> createCondition({
    required int objectId,
    required int contentType,
    required String caseValue,
    required String action,
    Map<String, dynamic>? extraData,
  }) {
    return _conditionApi.createCondition(
      accessToken: _requireToken(),
      section: ConditionSection.eventRegular,
      objectId: objectId,
      contentType: contentType,
      caseValue: caseValue,
      action: action,
      extraData: extraData,
    );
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
    String? value,
    List<String>? keys,
    bool clearName = false,
    required List<String> tags,
    bool? public,
  }) {
    return _api.updateEvent(
      accessToken: _requireToken(),
      id: id,
      value: value,
      keys: keys,
      clearName: clearName,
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

