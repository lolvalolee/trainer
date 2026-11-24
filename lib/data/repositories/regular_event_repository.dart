import '../../domain/models/condition.dart';
import '../../domain/models/handler.dart';
import '../../domain/models/regular_event.dart';
import '../../domain/models/tag.dart';
import '../services/condition_api.dart';
import '../services/handler_api.dart';
import '../services/regular_event_api.dart';
import 'auth_repository.dart';

/// The source of the user's regular events.
///
/// The token is taken from [AuthRepository] before every request, so it is always
/// current. It also pulls the **conditions** of a regular event through the
/// shared [ConditionApi] (the same `/api/condition/` endpoint the habits use).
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

  /// Script handlers for the `ACTION_RUN_SCRIPT` action (`/api/handler/`).
  Future<List<Handler>> fetchHandlers({String? search}) {
    return _handlerApi.fetchHandlers(
      accessToken: _requireToken(),
      search: search,
    );
  }

  Future<List<RegularEvent>> fetchEvents() {
    return _api.fetchEvents(accessToken: _requireToken());
  }

  /// Conditions attached to the regular event [objectId] of the content type
  /// [contentType] (`GET /api/condition/?object_id=&content_type=`).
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

  /// Creates a condition for a regular event (`POST /api/condition/`).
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

  /// All the user's tags — for the multi-select in the event form.
  Future<List<Tag>> fetchTags() {
    return _api.fetchTags(accessToken: _requireToken());
  }

  /// Creates a regular event. `value` is the name (encrypted when needed),
  /// `keys` are the chosen key names, `tags` are the tag names.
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

  /// Starts the regular event [id]. `title`/`titleKeys` are a full copy of the
  /// event name (`{value, keys}`); `start` is the start time with the profile
  /// timezone offset.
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

  /// Ends the regular event [id]. `end` is the end time with the timezone
  /// offset.
  Future<void> endEvent({required int id, required String end}) {
    return _api.endEvent(accessToken: _requireToken(), id: id, end: end);
  }

  /// Updates the regular event [id] (`PATCH`).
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

  /// Deletes the regular event [id].
  Future<void> deleteEvent(int id) {
    return _api.deleteEvent(accessToken: _requireToken(), id: id);
  }

  String _requireToken() {
    final token = _auth.tokenOrThrow;
    return token;
  }
}

